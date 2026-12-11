const dailyPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
const soundModes = ['system', 'birdsong', 'purr', 'adhan', 'custom', 'none'];
const kindPriority = { prayer: 0, extra: 1, caution: 2, marker: 3 };

function volumePercent(value) {
  return Number.isFinite(value) ? Math.max(0, Math.min(100, Math.round(value))) : 100;
}

function options(raw) {
  const saved = raw && typeof raw === 'object' ? raw : {};
  const adhanFiles = {};
  for (const id of dailyPrayers) {
    const file = saved.adhanFiles?.[id];
    if (validFile(file)) adhanFiles[id] = file;
  }
  return {
    enabled: saved.enabled === true,
    cautions: saved.cautions === true,
    markers: saved.markers === true,
    throughDnd: saved.throughDnd === true,
    sound: saved.sound === 'rain' ? 'birdsong' : soundModes.includes(saved.sound) ? saved.sound : 'system',
    volume: volumePercent(saved.volume),
    custom: validFile(saved.custom) ? saved.custom : '',
    adhanFiles,
  };
}

function validFile(value) {
  return typeof value === 'string' && value.length <= 4096 && !/[\u0000-\u001f]/.test(value) &&
    (value.startsWith('/') || /^file:\/\/\//.test(value));
}

function fileName(value) {
  if (!validFile(value)) return '';
  const name = value.slice(value.lastIndexOf('/') + 1);
  try { return value.startsWith('file:') ? decodeURIComponent(name) : name; } catch (error) { return name; }
}

function eventsDue(events, previous, now, settings) {
  if (!settings.enabled || !Number.isFinite(previous) || now <= previous) return [];
  const cutoff = Math.max(previous, now - 75000);
  return events.filter(event => Number.isFinite(event.at) && event.at > cutoff && event.at <= now &&
    (event.kind === 'prayer' || event.kind === 'extra' ||
      (event.kind === 'caution' && settings.cautions) || (event.kind === 'marker' && settings.markers)));
}

function soundFor(event, settings, tradition) {
  if (settings.sound === 'custom') return settings.custom ? { type: 'file', file: settings.custom } : { type: 'system' };
  if (settings.sound !== 'adhan') return { type: settings.sound };
  if (event.kind !== 'prayer' || !dailyPrayers.includes(event.id)) return { type: 'system' };
  const file = settings.adhanFiles[event.id];
  if (file) return { type: 'file', file };
  return tradition === 'jafari' ? { type: 'system' } : { type: 'adhan', prayer: event.id };
}

if (typeof module !== 'undefined') {
  module.exports = { volumePercent, dailyPrayers, soundModes, kindPriority, options, validFile, fileName, eventsDue, soundFor };
}
