const traditions = ['common', 'hanafi', 'maliki', 'shafii', 'hanbali', 'jafari'];

function supportedTraditions() { return traditions; }

function restrictionsFor(day, tradition) {
  if (!day.extras || tradition === 'jafari') return [];
  const { sunrise, sunriseClear, noonStart, noonEnd, sunsetStart, sunset } = day.extras;
  const candidates = [
    { id: 'sunrisePause', start: sunrise, end: sunriseClear },
    { id: 'sunsetPause', start: sunsetStart, end: sunset },
  ];
  if (['hanafi', 'shafii', 'hanbali'].includes(tradition) && !(tradition === 'shafii' && day.extras.friday)) {
    candidates.splice(1, 0, {
      id: 'noonPause', start: noonStart, end: noonEnd,
    });
  }
  return candidates.filter(item => item.start && item.end && item.start.at < item.end.at);
}

function activeRestriction(schedule, now, tradition) {
  if (!schedule || tradition === 'jafari') return null;
  let active = null;
  for (const day of schedule.days) {
    for (const item of restrictionsFor(day, tradition)) {
      if (item.start.at <= now && now < item.end.at && (!active || item.end.at > active.end.at)) active = item;
    }
  }
  return active;
}

function extraEntries(day, tradition) {
  if (!day || !day.extras) return [];
  const { sunriseClear, duhaEnd, lastThird, midnight, imsak, ramadan, tarawih } = day.extras;
  const markers = [{ id: 'imsak', start: imsak }, { id: 'midnight', start: midnight }]
    .filter(item => item.start);

  let prayers;
  if (tradition === 'jafari') {
    prayers = [
      { id: 'maghribNafila' }, { id: 'ghufayla' }, { id: 'ishaNafila' },
      { id: 'layl', start: lastThird }, { id: 'jafariWitr' },
    ];
    if (ramadan?.jafari) prayers.push({ id: 'ramadanNafila' });
  } else {
    prayers = [
      { id: 'ishraq', start: sunriseClear },
      { id: 'duha', start: sunriseClear, end: duhaEnd },
      { id: 'awwabin' },
      { id: 'tahajjud', start: lastThird },
      { id: 'witr', hint: tradition === 'hanafi' ? 'witrHanafi' : 'witr' },
    ];
    if (ramadan?.sunni) {
      prayers.push(tarawih ? { id: 'tarawih', start: tarawih, mosque: true } : { id: 'tarawih' });
    }
  }
  return prayers.concat(markers);
}

const markerIds = ['imsak', 'midnight'];
const afterMaghrib = ['awwabin', 'maghribNafila', 'ghufayla', 'ramadanNafila'];
const afterIsha = ['ishaNafila', 'tarawih', 'witr'];

function timingLabel(id) {
  if (afterMaghrib.includes(id)) return 'afterMaghrib';
  if (afterIsha.includes(id)) return 'afterIsha';
  if (id === 'jafariWitr') return 'withLayl';
  return '';
}

function compareRows(a, b) {
  return (a.at ?? a.orderAt ?? Infinity) - (b.at ?? b.orderAt ?? Infinity) || a.order - b.order;
}

function pinnedRows(day, tradition, pinnedIds) {
  if (!day || !pinnedIds.length) return [];
  const maghrib = day.entries.find(entry => entry.id === 'maghrib')?.at;
  const isha = day.entries.find(entry => entry.id === 'isha')?.at;
  const { midnight, nextFajr, lastThird } = day.extras || {};
  const available = extraEntries(day, tradition);
  const nightEnd = nextFajr?.at;
  const rows = [];
  for (const item of available) {
    if (!pinnedIds.includes(item.id) || item.mosque) continue;
    const id = item.id;
    const relative = timingLabel(id);
    const anchor = { afterMaghrib: maghrib, afterIsha: isha, withLayl: lastThird?.at }[relative];
    const end = { awwabin: isha, maghribNafila: midnight?.at, ghufayla: midnight?.at, ishaNafila: midnight?.at,
      witr: nightEnd, tarawih: nightEnd, tahajjud: nightEnd, layl: nightEnd, jafariWitr: nightEnd,
      ramadanNafila: nightEnd }[id];
    const order = id === 'tarawih' ? 1 : id === 'witr' ? 3 : 2;
    rows.push({
      id, kind: markerIds.includes(id) ? 'marker' : 'extra', relative, detail: item, order,
      time: item.start?.time, at: item.start?.at ?? anchor, until: item.end?.at ?? end,
    });
  }
  return rows.sort(compareRows);
}

function mosqueRows(day, tradition) {
  if (!day?.extras) return [];
  const { friday, jummah, tarawih, ramadan } = day.extras;
  const rows = [];
  if (friday) {
    rows.push({
      id: 'jummah', kind: 'mosque', at: jummah?.at ?? null, time: jummah?.time ?? null, order: 1,
      orderAt: day.entries.find(entry => entry.id === 'dhuhr')?.at,
      passedAt: day.entries.find(entry => entry.id === 'asr')?.at,
      detail: { id: 'jummah', start: jummah, mosque: true },
    });
  }
  if (tradition !== 'jafari' && ramadan?.sunni && tarawih) {
    rows.push({
      id: 'tarawih', kind: 'mosque', at: tarawih.at, time: tarawih.time, order: 1,
      detail: { id: 'tarawih', start: tarawih, mosque: true },
    });
  }
  return rows;
}

function mosqueCountdownRows(day, tradition) {
  const rows = mosqueRows(day, tradition);
  if (tradition === 'jafari' || !day?.extras?.ramadan?.sunni || day.extras.tarawih !== undefined) return rows;
  const isha = day.entries.find(entry => entry.id === 'isha');
  if (Number.isFinite(isha?.at)) {
    rows.push({
      id: 'tarawih', kind: 'mosque', at: isha.at, time: isha.time, reference: 'isha', relative: 'afterIsha',
    });
  }
  return rows;
}

function timetableRows(day, tradition, pinnedIds) {
  if (!day) return [];
  const rows = day.entries.map(entry => Object.assign({}, entry, {
    kind: entry.id === 'sunrise' ? 'marker' : 'prayer',
    order: 0,
  }));
  for (const item of restrictionsFor(day, tradition)) {
    rows.push({ id: item.id, kind: 'caution', at: item.start.at, until: item.end.at, detail: item, order: 1 });
  }
  return rows.concat(pinnedRows(day, tradition, pinnedIds), mosqueRows(day, tradition)).sort(compareRows);
}

function displayTimetableRows(day, tradition, pinnedIds, showCautions = true) {
  const rows = timetableRows(day, tradition, pinnedIds);
  return showCautions ? rows : rows.filter(row => row.kind !== 'caution');
}

function rowPassed(row, now, current) {
  const end = row.until ?? row.at ?? row.passedAt;
  return Number.isFinite(end) && end <= now &&
    !(row.kind === 'prayer' && current?.id === row.id && current.at === row.at);
}

if (typeof module !== 'undefined') module.exports = {
  supportedTraditions, activeRestriction, extraEntries, restrictionsFor, timingLabel,
  pinnedRows, mosqueRows, mosqueCountdownRows, timetableRows, displayTimetableRows, rowPassed,
};
