import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { mkdir, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { delimiter, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';
import Reminders from '../ReminderLogic.js';

const { options, eventsDue, soundFor } = Reminders;
const script = fileURLToPath(new URL('../remind.mjs', import.meta.url));

test('reminders are opt-in and omit cautions and markers until enabled', () => {
  const events = [
    { kind: 'caution', at: 80000 }, { kind: 'marker', at: 100000 },
    { kind: 'extra', at: 110000 }, { kind: 'prayer', at: 120000 },
  ];
  assert.deepEqual(eventsDue(events, 60000, 120000, options({})), []);
  assert.deepEqual(eventsDue(events, 60000, 120000, options({ enabled: true })), events.slice(2));
  assert.deepEqual(eventsDue(events, 60000, 120000, options({ enabled: true, cautions: true, markers: true })), events);
});

test('clock jumps skip stale alerts and only cross each start once', () => {
  const events = [
    { kind: 'prayer', at: 60000 }, { kind: 'prayer', at: 180000 }, { kind: 'prayer', at: 240000 },
  ];
  const settings = options({ enabled: true });
  assert.deepEqual(eventsDue(events, NaN, 180000, settings), []);
  assert.deepEqual(eventsDue(events, 0, 180000, settings), [events[1]]);
  assert.deepEqual(eventsDue(events, 180000, 240000, settings), [events[2]]);
  assert.deepEqual(eventsDue(events, 240000, 200000, settings), []);
});

test('adhan can use a different local file for each prayer and follows the selected tradition', () => {
  const settings = options({ sound: 'adhan', adhanFiles: { fajr: 'file:///tmp/My%20Fajr.ogg', dhuhr: 'https://example.org/audio' } });
  assert.deepEqual(soundFor({ id: 'fajr', kind: 'prayer' }, settings, 'hanafi'), { type: 'file', file: 'file:///tmp/My%20Fajr.ogg' });
  assert.deepEqual(soundFor({ id: 'dhuhr', kind: 'prayer' }, settings, 'hanafi'), { type: 'adhan', prayer: 'dhuhr' });
  assert.deepEqual(soundFor({ id: 'dhuhr', kind: 'prayer' }, settings, 'jafari'), { type: 'system' });
  assert.deepEqual(soundFor({ id: 'sunrisePause', kind: 'caution' }, settings, 'hanafi'), { type: 'system' });
  assert.deepEqual(soundFor({ id: 'fajr', kind: 'prayer' }, options({ sound: 'custom', custom: '/tmp/My custom.wav' }), 'jafari'),
    { type: 'file', file: '/tmp/My custom.wav' });
});

test('uses Omarchy notification urgency correctly and deduplicates across widget instances', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'omasajda-reminders-test-'));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const bin = join(directory, 'bin');
  await mkdir(bin);
  const log = join(directory, 'notifications');
  const env = {
    ...process.env, PATH: bin + delimiter + process.env.PATH, XDG_RUNTIME_DIR: directory, OMASAJDA_TEST_LOG: log,
  };
  writeFileSync(join(bin, 'omarchy-shell'), '#!/bin/sh\nprintf "%s\\n" "$OMASAJDA_TEST_DND"\n', { mode: 0o700 });
  writeFileSync(join(bin, 'notify-send'), '#!/bin/sh\nprintf "%s\\n" "$@" >> "$OMASAJDA_TEST_LOG"\n', { mode: 0o700 });
  const event = { id: 'fajr', kind: 'prayer', at: Date.now(), title: '<b>Fajr</b>', body: 'Prayer reminder' };
  const settings = { enabled: true, sound: 'none' };
  const send = (location, quiet, throughDnd) => {
    execFileSync(process.execPath, [script, 'deliver', JSON.stringify({
      location, settings: { ...settings, throughDnd }, events: [event],
    })], { env: { ...env, OMASAJDA_TEST_DND: quiet } });
  };
  send('first', 'on', false);
  send('first', 'on', false);
  send('second', 'on', true);
  send('third', 'off', true);
  const delivered = readFileSync(log, 'utf8');
  assert.equal(delivered.match(/&lt;b&gt;Fajr&lt;\/b&gt;/g).length, 3);
  assert.equal(delivered.match(/--app-name=OmaSajda\n--urgency=normal/g).length, 2);
  assert.equal(delivered.match(/--app-name=notify-send\n--urgency=critical/g).length, 1);

  const preview = { title: 'OmaSajda test', body: 'Prayer reminders appear here.', sound: { type: 'none' } };
  execFileSync(process.execPath, [script, 'test', JSON.stringify(preview)], { env: { ...env, OMASAJDA_TEST_DND: 'on' } });
  assert.match(readFileSync(log, 'utf8').trimEnd(), /--app-name=notify-send\n--urgency=critical\n--print-id\n--transient[\s\S]*OmaSajda test\nPrayer reminders appear here\.$/);
});

test('only a selected adhan recording bypasses the short preview limit', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'omasajda-adhan-plan-'));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const file = join(directory, 'custom adhan.ogg');
  writeFileSync(file, 'test fixture');
  const plan = (sound, fullAdhan = false) => JSON.parse(execFileSync(process.execPath,
    [script, 'preview-plan', JSON.stringify({ sound, fullAdhan })], { encoding: 'utf8' }));
  const builtIn = plan({ type: 'adhan', prayer: 'fajr' });
  assert.equal(builtIn.limit, 0);
  assert.equal(builtIn.command[0], 'pw-play');
  assert.match(builtIn.command[1], /adhan-fajr\.ogg$/);
  assert.deepEqual(plan({ type: 'file', file }, true), { command: ['pw-play', file], limit: 0 });
  assert.equal(plan({ type: 'file', file }).limit, 4500);
  assert.equal(plan({ type: 'system' }, true).limit, 4500);
  const maghrib = plan({ type: 'adhan', prayer: 'maghrib' });
  assert.equal(maghrib.limit, 0);
  assert.match(maghrib.command[1], /adhan-maghrib\.ogg$/);
  const birdsong = plan({ type: 'birdsong' });
  assert.equal(birdsong.limit, 4500);
  assert.match(birdsong.command[1], /birdsong\.ogg$/);
  assert.equal(options({ sound: 'rain' }).sound, 'birdsong');
  assert.deepEqual(plan({ type: 'rain' }), birdsong);
  for (const preset of [maghrib, birdsong])
    assert.equal(readFileSync(preset.command[1]).subarray(0, 4).toString('ascii'), 'OggS');
  assert.throws(() => plan({ type: 'none' }));
});

test('explicit sound previews play even when notification audio is muted', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'omasajda-preview-test-'));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const log = join(directory, 'playback');
  const env = { ...process.env, PATH: directory + delimiter + process.env.PATH, XDG_RUNTIME_DIR:directory, OMASAJDA_TEST_LOG: log };
  const stub = (name, body) => writeFileSync(join(directory, name), '#!/bin/sh\n' + body, { mode: 0o700 });
  stub('omarchy-shell', 'printf "off\\n"\n');
  stub('notify-send', 'exit 0\n');
  stub('ffmpeg', 'exit 1'); // Optional renderer missing or unusable.
  stub('canberra-gtk-play', 'printf "silent system event\\n" >> "$OMASAJDA_TEST_LOG"\n');
  stub('pw-play', 'for file do :; done\nprintf "%s\\n" "${file##*/}" >> "$OMASAJDA_TEST_LOG"\n');
  const run = (mode, payload) => execFileSync(process.execPath, [script, mode, JSON.stringify(payload)], { env });
  const settle = () => new Promise(resolve => setTimeout(resolve,200));
  run('preview', { type: 'system' });
  await settle();
  run('preview', { type: 'adhan', prayer: 'fajr' });
  await settle();
  run('test', { title: 'OmaSajda test', body: 'Prayer reminders appear here.', sound: { type: 'rain' } });
  await settle();
  assert.equal(readFileSync(log, 'utf8'), 'message-new-instant.oga\nadhan-fajr.ogg\nbirdsong.ogg\n');
});

test('one playback group across preview, scheduled and Test; only explicit Stop silences a real alert', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'omasajda-owner-'));
  const env = {...process.env, PATH:dir + delimiter + process.env.PATH, XDG_RUNTIME_DIR:dir};
  const cli = (mode, data = {}) => execFileSync(process.execPath,[script,mode,JSON.stringify(data)],{env, encoding:'utf8'});
  t.after(async () => { try { cli('stop'); } finally { await rm(dir, {recursive:true,force:true}); } });
  for (const [name,body] of Object.entries({'pw-play':'exec sleep 60','notify-send':'exit 0','omarchy-shell':'echo off'}))
    writeFileSync(join(dir,name),'#!/bin/sh\n' + body + '\n',{mode:0o700});
  const status = () => JSON.parse(cli('status'));
  const group = () => JSON.parse(readFileSync(join(dir,'omasajda-reminders','audio.json'))).pid;
  const exited = pid => {
    try { return readFileSync('/proc/'+pid+'/stat','utf8').split(') ')[1].startsWith('Z'); }
    catch(e) { if (e.code === 'ENOENT') return true; throw e; }
  };
  const sound = {type:'adhan',prayer:'fajr'};
  cli('preview',{sound});
  assert.deepEqual(status(), {active:true,scope:'preview'});
  const a = group(), at=Date.now();
  cli('deliver',{location:'local',settings:{enabled:true,sound:'adhan'},events:[{id:'fajr',kind:'prayer',at,title:'Fajr',body:'Test'}]});
  assert.deepEqual(status(), {active:true,scope:'reminder'});
  assert.ok(exited(a));
  cli('stop',{scope:'manual'});
  assert.equal(status().scope,'reminder');
  const b=group();
  cli('test',{title:'Test',body:'Notification',sound});
  assert.ok(exited(b));
  assert.equal(status().scope,'test');
  const c=group();
  assert.ok(readFileSync('/proc/'+c+'/cmdline','utf8').includes('"limit":"4.5s"'));
  cli('stop');
  assert.ok(exited(c));
  assert.deepEqual(status(), {active:false,scope:''});
});

test('Adhan mode never uses a recording for mosque extras, including Friday and Taraweeh', () => {
  for (const id of ['jummah','tarawih','duha','tahajjud'])
    assert.deepEqual(soundFor({id,kind:'extra'},options({sound:'adhan'}),'hanafi'), {type:'system'});
});

test('only manual dismissal of the owning toast stops playback; volume is per stream', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'omasajda-toast-'));
  const env = {...process.env, PATH:dir + delimiter + process.env.PATH, XDG_RUNTIME_DIR:dir};
  const cli = (mode, data = {}) => execFileSync(process.execPath,[script,mode,JSON.stringify(data)],{env, encoding:'utf8'});
  t.after(async () => { try { cli('stop'); } finally { await rm(dir, {recursive:true,force:true}); } });
  const volumeLog=join(dir,'volume');
  const monitorLog=join(dir,'signals');
  writeFileSync(monitorLog,'');
  for (const [name,body] of Object.entries({
    'pw-play':'printf "%s\\n" "$@" > "'+volumeLog+'"; exec sleep 60',
    'notify-send':'echo 92',
    'omarchy-shell':'echo off',
    'dbus-monitor':'exec tail -n +1 -s 0.05 -f "'+monitorLog+'"',
  })) writeFileSync(join(dir,name),'#!/bin/sh\n' + body + '\n',{mode:0o700});
  const status = () => JSON.parse(cli('status'));
  const wait = () => new Promise(resolve => setTimeout(resolve,220));
  const signal = (id,reason) => writeFileSync(monitorLog,
    'signal time=1 member=NotificationClosed\n   uint32 '+id+'\n   uint32 '+reason+'\n',{flag:'a'});
  const sound = {type:'adhan',prayer:'fajr'};
  assert.equal(options({}).volume,100);
  assert.equal(options({volume:-1}).volume,0);
  cli('test',{title:'Fajr',body:'Test',sound,volume:37});
  await wait();
  assert.match(readFileSync(volumeLog,'utf8'),/--volume=0\.37/);
  signal(91,2);
  signal(92,1);
  await wait();
  assert.equal(status().scope,'test');
  signal(92,2);
  await wait();
  assert.equal(status().active,false);
  cli('preview',{sound});
  await wait();
  assert.match(readFileSync(volumeLog,'utf8'),/--volume=1\n/);
});
