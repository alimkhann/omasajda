import { spawn, spawnSync } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { closeSync, mkdirSync, openSync, readdirSync, readFileSync, writeFileSync, lstatSync, statSync, unlinkSync } from 'node:fs';
import { isAbsolute, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Reminders from './ReminderLogic.js';

const script = fileURLToPath(import.meta.url);
const sounds = fileURLToPath(new URL('./sounds/', import.meta.url));
const run = (command, args, timeout) => spawnSync(command, args, { timeout, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });

function dnd() {
  const result = run('omarchy-shell', ['notifications', 'isDnd'], 1500);
  const state = result.stdout?.trim();
  return result.status === 0 && ['on', 'off'].includes(state) ? state : '';
}

function runtimeDirectory() {
  const base = process.env.XDG_RUNTIME_DIR;
  if (!base || !isAbsolute(base)) return '';
  const path = join(base, 'omasajda-reminders');
  mkdirSync(path, { mode: 0o700, recursive: true });
  const dir = lstatSync(path);
  if (!dir.isDirectory() || dir.uid !== process.getuid() || (dir.mode & 0o077)) throw new Error('Unsafe runtime directory');
  return path;
}

function claim(path) {
  try {
    closeSync(openSync(path, 'wx', 0o600));
    return true;
  } catch (error) {
    if (error.code !== 'EEXIST') throw error;
    return false;
  }
}

function expireClaims(directory, now) {
  for (const name of readdirSync(directory)) {
    const stamp = /^(\d+)-[a-f0-9]{64}\.event$/.exec(name)?.[1];
    if (!stamp || Number(stamp) >= now - 172800000) continue;
    try { unlinkSync(join(directory, name)); } catch (error) { if (error.code !== 'ENOENT') throw error; }
  }
}

function text(value) {
  return String(value).replace(/[&<>]/g, character => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[character]);
}

function notify(event, bypass, transient = false) {
  const result = run('notify-send', [
    bypass ? '--app-name=notify-send' : '--app-name=OmaSajda',
    bypass ? '--urgency=critical' : '--urgency=normal',
    '--print-id',
    ...(transient ? ['--transient'] : []),
    '--icon=' + fileURLToPath(new URL('./assets/reminder.svg', import.meta.url)), '--hint=boolean:suppress-sound:true', '--expire-time=8000',
    '--', text(event.title), text(event.body),
  ], 2000);
  return result.status === 0 ? (/^\d+$/.test(result.stdout.trim()) ? Number(result.stdout.trim()) : 0) : null;
}

function eventAllowed(event, now) {
  return event && typeof event.id === 'string' && /^[a-z][A-Za-z]{0,40}$/.test(event.id) &&
    Object.hasOwn(Reminders.kindPriority, event.kind) && Number.isFinite(event.at) &&
    event.at <= now && event.at > now - 90000 && typeof event.title === 'string' &&
    event.title.length > 0 && event.title.length <= 256 && typeof event.body === 'string' && event.body.length <= 512;
}

function deliver(batch) {
  if (!batch || !Array.isArray(batch.events) || !batch.location || typeof batch.location !== 'string' ||
      batch.location.length > 1000 || batch.events.length > 24) return;
  const settings = Reminders.options(batch.settings);
  if (!settings.enabled) return;
  const directory = runtimeDirectory();
  if (!directory) return;
  const now = Date.now();
  expireClaims(directory, now);

  const quiet = dnd();
  const bypass = quiet === 'on' && settings.throughDnd;
  let firstDelivered = null, toastId = 0;
  for (const event of batch.events.filter(event => eventAllowed(event, now))) {
    const hash = createHash('sha256').update(JSON.stringify([batch.location, event.kind, event.id, event.at])).digest('hex');
    const key = join(directory, event.at + '-' + hash + '.event');
    if (!claim(key)) continue;
    const id = notify(event, bypass);
    if (id === null) {
      unlinkSync(key);
      continue;
    }
    if (!firstDelivered || Reminders.kindPriority[event.kind] < Reminders.kindPriority[firstDelivered.kind]) {
      firstDelivered = event;
      toastId = id;
    }
  }
  if (!firstDelivered || (quiet !== 'off' && !bypass)) return;

  const sound = Reminders.soundFor(firstDelivered, settings, batch.tradition);
  if (sound.type === 'none') return;
  control('start', {sound, volume: settings.volume, toastId, scope: 'reminder'});
}

function audioFile(sound) {
  if (sound.type === 'rain') return join(sounds, 'birdsong.ogg'); // old direct CLI clients
  if (['birdsong', 'purr'].includes(sound.type)) return join(sounds, sound.type + '.ogg');
  if (sound.type === 'adhan' && Reminders.dailyPrayers.includes(sound.prayer)) return join(sounds, 'adhan-' + sound.prayer + '.ogg');
  if (sound.type !== 'file' || !Reminders.validFile(sound.file)) return '';
  try {
    const file = sound.file.startsWith('file:') ? fileURLToPath(sound.file) : sound.file;
    return statSync(file).isFile() ? file : '';
  } catch (error) {
    return '';
  }
}

function playbackFile(sound) {
  return sound?.type === 'system'
    ? '/usr/share/sounds/freedesktop/stereo/message-new-instant.oga'
    : sound ? audioFile(sound) : '';
}

function systemPlaybackFile(original, dir) {
  // This is a local adaptation of the installed desktop sound. Nothing
  // is bundled or downloaded; the private cache has at most one chime.
  const cached = join(dir,'system-two-pulse.ogg');
  try {
    const source = statSync(original);
    try {
      if (statSync(cached).mtimeMs >= source.mtimeMs && statSync(cached).size > 32) return cached;
    } catch (error) { if (error.code !== 'ENOENT') throw error; }
    const result = spawnSync('ffmpeg',['-nostdin','-v','error','-i',original,'-vn','-sn','-dn',
      '-af','atrim=duration=1.04,aresample=44100,afade=t=in:d=0.12:curve=qsin,afade=t=out:st=0.66:d=0.36:curve=qsin,apad=whole_dur=1.30,aloop=loop=1:size=57330',
      '-t','2.6','-ac','2','-c:a','libvorbis','-f','ogg','pipe:1'],
      {timeout:900,maxBuffer:262144,stdio:['ignore','pipe','ignore']});
    if (result.status === 0 && result.stdout?.subarray(0,4).toString() === 'OggS') {
      writeFileSync(cached,result.stdout,{mode:0o600});
      return cached;
    }
  } catch { /* optional ffmpeg or desktop theme unavailable */ }
  return original;
}

function previewPlan(payload) {
  const sound = payload?.sound;
  const file = playbackFile(sound);
  if (!file) return null;
  const fullAdhan = sound.type === 'adhan' || (sound.type === 'file' && payload.fullAdhan === true);
  return { command: ['pw-play', file], limit: fullAdhan ? 0 : 4500 };
}

// Serialize all clients, including different Waybar instances. --close keeps
// the lock out of the detached playback group. Never signal a PID alone.
function control(action, payload = {}) {
  const dir = runtimeDirectory();
  if (!dir) throw new Error('No runtime directory');
  const result = run('flock', ['--exclusive', '--close', '--timeout', '4', join(dir, 'audio.lock'),
    process.execPath, script, 'audio-locked', JSON.stringify({action, payload})], 6000);
  if (result.status !== 0) throw new Error('Audio controller unavailable');
  return JSON.parse(result.stdout);
}

function identity(pid) {
  if (!Number.isSafeInteger(pid) || pid <= 1) return null;
  try {
    const data = readFileSync('/proc/' + pid + '/stat', 'utf8');
    const fields = data.slice(data.lastIndexOf(')') + 2).split(' ');
    // Only the leader of a session we created; reject zombies and reused PIDs.
    return fields[0] !== 'Z' && Number(fields[3]) === pid && Number(fields[2]) === pid
      ? fields[19] : null;
  } catch { return null; }
}

async function audioLocked(action, payload) {
  const dir = runtimeDirectory();
  const path = join(dir, 'audio.json');
  let old;
  try { old = JSON.parse(readFileSync(path, 'utf8')); } catch (e) { if (e.code !== 'ENOENT') throw e; }
  const live = old && !!old.start && identity(old.pid) === old.start;
  const idle = {active: false, scope: ''};
  if (action === 'status' || (action === 'stop' && payload.scope && old?.scope !== payload.scope && !(payload.scope === 'manual' && ['preview','test'].includes(old?.scope))))
    return live ? {active: true, scope: old.scope} : idle;
  if (action === 'volume') {
    if (!live || !old.nodeName) return idle;
    const adjusted = setStreamVolume(old.nodeName,payload.volume);
    return {active:true,scope:old.scope,adjusted};
  }
  if (!['start', 'stop'].includes(action)) throw new Error('Unknown audio action');
  if (live) {
    // timeout and its PipeWire child are both in this private session.
    try { process.kill(-old.pid, 'SIGKILL'); } catch(e) { if (e.code !== 'ESRCH') throw e; }
  }
  if (old) unlinkSync(path);
  if (action === 'stop' || !payload.sound || payload.sound.type === 'none') return idle;
  const original = playbackFile(payload.sound);
  const file = payload.sound.type === 'system' && original ? systemPlaybackFile(original,dir) : original;
  if (!file) throw new Error('No playable audio');
  const scope = payload.scope;
  if (!['reminder','test','preview'].includes(scope)) throw new Error('Unknown audio scope');
  const nodeName = 'omasajda-' + randomUUID();
  const args = [
    '--properties=application.name=OmaSajda application.id=io.github.alimkhann.omasajda state.restore-props=false node.name=' + nodeName,
    '--volume=' + Reminders.volumePercent(payload.volume) / 100,
    ...(scope === 'reminder' ? ['--media-role=Notification'] : []), file,
  ];
  const limit = scope === 'test' || (scope === 'preview' && previewPlan(payload)?.limit) ? '4.5s' : '0';
  const child = spawn(process.execPath, [script,'audio-worker',JSON.stringify({args, limit, toastId:payload.toastId, nodeName, volume:payload.volume})],
    {detached:true, stdio:'ignore'});
  await new Promise((resolve,reject) => { child.once('error',reject); child.once('spawn',resolve); });
  const start = identity(child.pid);
  child.unref();
  if (!start) return idle;
  writeFileSync(path, JSON.stringify({pid:child.pid,start,scope,nodeName}), {mode:0o600});
  return {active:true,scope};
}

function setStreamVolume(nodeName, volume) {
  const dump = run('pw-dump', [], 1200);
  if (dump.status !== 0) return false;
  const nodes = JSON.parse(dump.stdout).filter(node => {
    const p = node.info?.props;
    return node.type === 'PipeWire:Interface:Node' && Number.isSafeInteger(node.id) &&
      p?.['media.class'] === 'Stream/Output/Audio' && p['node.name'] === nodeName &&
      p['application.id'] === 'io.github.alimkhann.omasajda';
  });
  return nodes.length === 1 && run('wpctl',['set-volume',String(nodes[0].id),
    Reminders.volumePercent(volume) + '%'], 1200).status === 0;
}

function audioWorker({args, limit, toastId, nodeName, volume}) {
  // Monitor only while this playback exists. The old watcher is killed with
  // its playback group, so it cannot stop a newer stream.
  const monitor = Number.isSafeInteger(toastId) && toastId > 0
    ? spawn('dbus-monitor', ['--session', "type='signal',sender='org.freedesktop.Notifications',path='/org/freedesktop/Notifications',interface='org.freedesktop.Notifications',member='NotificationClosed'"],
      {stdio:['ignore','pipe','ignore']}) : null;
  let player, dismissed = false, buffer = '', fields = null;
  monitor?.on('error', () => {});
  monitor?.stdout.on('data', chunk => {
    buffer += chunk;
    const lines = buffer.split('\n');
    buffer = lines.pop();
    for (const line of lines) {
      if (line.startsWith('signal ')) fields = line.includes('member=NotificationClosed') ? [] : null;
      const value = /^\s+uint32 (\d+)$/.exec(line)?.[1];
      if (!fields || !value) continue;
      fields.push(Number(value));
      if (fields.length === 2) {
        // Reason 1 is normal expiry; reason 2 is explicit user dismissal.
        if (fields[0] === toastId && fields[1] === 2) {
          dismissed = true;
          player?.kill('SIGTERM');
        }
        fields = null;
      }
    }
  });
  const play = () => {
    if (dismissed) { monitor?.kill(); return; }
    player = spawn('pw-play', args, {stdio:'ignore'});
    const timer = limit === '4.5s' ? setTimeout(() => player.kill('SIGTERM'), 4500) : null;
    let retries = 8, pending;
    const initialize = () => {
      if (setStreamVolume(nodeName,volume) || --retries <= 0) return;
      pending = setTimeout(initialize, 50);
    };
    pending = setTimeout(initialize,50);
    const finish = () => { clearTimeout(timer); clearTimeout(pending); monitor?.kill(); };
    player.on('error', finish);
    player.on('exit', finish);
  };
  // Give the session monitor a chance to add its match before playback starts.
  if (monitor) setTimeout(play, 75); else play();
}

function testNotification(payload) {
  if (!payload || typeof payload.title !== 'string' || typeof payload.body !== 'string') return 1;
  const toastId = notify(payload, dnd() === 'on', true);
  if (toastId === null) return 1;
  control('start', {...payload, toastId, scope:'test'});
  return 0;
}

try {
  const [mode, argument] = process.argv.slice(2);
  if (!argument || argument.length > 50000) process.exitCode = 1;
  else {
    const payload = JSON.parse(argument);
    if (mode === 'deliver') deliver(payload);
    else if (mode === 'audio-worker') audioWorker(payload);
    else if (mode === 'play') {
      const quiet = dnd();
      if (quiet === 'off' || (quiet === 'on' && payload.throughDnd)) control('start', {...payload,scope:'reminder'});
    } else if (mode === 'audio-locked') process.stdout.write(JSON.stringify(await audioLocked(payload.action,payload.payload)));
    else if (['stop','status','volume'].includes(mode)) process.stdout.write(JSON.stringify(control(mode,payload)));
    else if (mode === 'preview-plan') {
      const plan = previewPlan(payload);
      if (plan) process.stdout.write(JSON.stringify(plan));
      else process.exitCode = 1;
    } else if (mode === 'preview') process.stdout.write(JSON.stringify(control('start', {...(payload.sound ? payload : {sound:payload}), scope:'preview'})));
    else if (mode === 'test') process.exitCode = testNotification(payload);
    else process.exitCode = 1;
  }
} catch (error) {
  console.warn('OmaSajda reminder:', error.code || error.name);
  process.exitCode = 1;
}
