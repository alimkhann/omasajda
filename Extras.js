const traditions = ['common', 'hanafi', 'maliki', 'shafii', 'hanbali', 'jafari'];

function supportedTraditions() { return traditions; }

const sunniVoluntary = 'https://www.dar-alifta.org/en/article/details/1892/voluntary-prayers';
const hanafiVoluntary = 'https://seekersguidance.org/answers/hanafi-fiqh/ishraq-chasht-awwabin-prayers/';
const malikiVoluntary = 'https://seekersguidance.org/answers/maliki-fiqh/a-summary-of-the-non-obligatory-prayers-in-the-maliki-school/';
const shafiiVoluntary = 'https://seekersguidance.org/answers/shafii-fiqh/order-of-sunnah-prayers-in-shafii-school/';
const shafiiNight = 'https://seekersguidance.org/answers/shafii-fiqh/what-are-the-rulings-on-witr-and-tahajjud-in-the-shafii-school/';
const jafariNafila = 'https://www.sistani.org/english/book/48/2216/';
const jafariNight = 'https://www.sistani.org/english/book/26890/8501/';

const sharedGuides = {
  ishraq: sunniVoluntary,
  duha: sunniVoluntary,
  awwabin: sunniVoluntary,
  tahajjud: 'https://www.aliftaa.jo/en-fatwas/3498/Difference-between-Qiyam-alLayl-Tahajjud-and-Taraweeh-Prayer',
  witr: 'https://www.dar-alifta.org/en/fatwa/details/7919/offering-the-witr-prayer-in-three-rakas-with-one-tashahud',
  tarawih: 'https://www.dar-alifta.org/en/fatwa/details/24389/the-time-for-performing-the-tarawih-prayer',
  imsak: 'https://www.dar-alifta.org/en/fatwa/details/8075/the-beginning-of-the-fasting-hours',
  midnight: 'https://islamqa.info/en/answers/10125',
  solar: 'https://www.dar-alifta.org/en/fatwa/details/6454/disliked-prayer-times',
};

const schoolGuides = {
  hanafi: {
    ishraq: hanafiVoluntary,
    duha: hanafiVoluntary,
    awwabin: hanafiVoluntary,
    witr: 'https://seekersguidance.org/answers/hanafi-fiqh/details-regarding-witr-confirmed-sunna-and-non-confirmed-sunna-prayers/',
    solar: 'https://seekersguidance.org/answers/hanafi-fiqh/when-do-the-prohibited-times-to-pray-enter/',
  },
  maliki: { duha: malikiVoluntary, awwabin: malikiVoluntary, witr: malikiVoluntary },
  shafii: {
    ishraq: 'https://seekersguidance.org/answers/prayer-shafii-fiqh/can-i-lead-my-wife-in-the-tahajjud-duha-and-awwabin-prayers/',
    duha: shafiiVoluntary,
    awwabin: shafiiVoluntary,
    tahajjud: shafiiNight,
    witr: shafiiNight,
    solar: 'https://seekersguidance.org/answers/guidance-answers/in-shafii-fiqh-are-there-any-forbidden-times-for-tahiyyat-al-masjid/',
  },
  hanbali: {
    ishraq: 'https://islamqa.info/en/answers/129956',
    duha: 'https://islamqa.info/en/answers/22389',
    witr: 'https://islamqa.info/en/answers/46544',
    solar: 'https://islamqa.info/en/answers/48998',
  },
  jafari: {
    maghribNafila: jafariNafila,
    ghufayla: 'https://www.sistani.org/english/book/48/2217/',
    ishaNafila: jafariNafila,
    layl: jafariNight,
    jafariWitr: jafariNight,
    ramadanNafila: 'https://academyofislam.com/wp-content/uploads/2017/05/fasting_rizvi.pdf#page=8',
    imsak: 'https://www.sistani.org/english/book/49/2408/',
    midnight: 'https://www.sistani.org/english/book/46/2033/',
  },
};

function guideFor(id, tradition) {
  return schoolGuides[tradition]?.[id] || sharedGuides[id];
}

function restrictionsFor(day, tradition) {
  if (!day.extras || tradition === 'jafari') return [];
  const { sunrise, sunriseClear, noonStart, noonEnd, sunsetStart, sunset } = day.extras;
  const guide = guideFor('solar', tradition);
  const candidates = [
    { id: 'sunrisePause', start: sunrise, end: sunriseClear, guide },
    { id: 'sunsetPause', start: sunsetStart, end: sunset, guide },
  ];
  if (['hanafi', 'shafii', 'hanbali'].includes(tradition) && !(tradition === 'shafii' && day.extras.friday)) {
    candidates.splice(1, 0, {
      id: 'noonPause', start: noonStart, end: noonEnd, guide,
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

function extraEntries(day, tradition, yearRoundTarawih) {
  if (!day || !day.extras) return [];
  const { sunriseClear, duhaEnd, lastThird, midnight, imsak, ramadan } = day.extras;
  const markers = [{ id: 'imsak', start: imsak }, { id: 'midnight', start: midnight }]
    .filter(item => item.start);

  let prayers;
  if (tradition === 'jafari') {
    prayers = [
      { id: 'maghribNafila' }, { id: 'ghufayla' }, { id: 'ishaNafila' },
      { id: 'layl', start: lastThird }, { id: 'jafariWitr' },
    ];
    if (ramadan) prayers.push({ id: 'ramadanNafila' });
  } else {
    prayers = [
      { id: 'ishraq', start: sunriseClear },
      { id: 'duha', start: sunriseClear, end: duhaEnd },
      { id: 'awwabin' },
      { id: 'tahajjud', start: lastThird },
      { id: 'witr', hint: tradition === 'hanafi' ? 'witrHanafi' : 'witr' },
    ];
    if (ramadan || yearRoundTarawih) {
      prayers.push({ id: 'tarawih', hint: ramadan ? 'tarawih' : 'tarawihOffSeason' });
    }
  }
  return prayers.concat(markers).map(item => Object.assign({ guide: guideFor(item.id, tradition) }, item));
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

function pinnedRows(day, tradition, pinnedIds) {
  if (!day || !pinnedIds.length) return [];
  const maghrib = day.entries.find(entry => entry.id === 'maghrib')?.at;
  const isha = day.entries.find(entry => entry.id === 'isha')?.at;
  const { midnight, nextFajr, lastThird } = day.extras || {};
  const available = extraEntries(day, tradition, false);
  const nightEnd = nextFajr?.at;
  const rows = [];
  for (const item of available) {
    if (!pinnedIds.includes(item.id)) continue;
    const id = item.id;
    const relative = timingLabel(id);
    const anchor = { afterMaghrib: maghrib, afterIsha: isha, withLayl: lastThird?.at }[relative];
    const end = { awwabin: isha, maghribNafila: isha, ghufayla: isha, ishaNafila: midnight?.at,
      witr: nightEnd, tarawih: nightEnd, tahajjud: nightEnd, layl: nightEnd, jafariWitr: nightEnd,
      ramadanNafila: nightEnd }[id];
    const order = id === 'tarawih' ? 1 : id === 'witr' ? 3 : 2;
    rows.push({
      id, kind: markerIds.includes(id) ? 'marker' : 'extra', relative, detail: item, order,
      time: item.start?.time, at: item.start?.at ?? anchor, until: item.end?.at ?? end,
    });
  }
  return rows.sort((a, b) => (a.at ?? Infinity) - (b.at ?? Infinity) || a.order - b.order);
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
  return rows.concat(pinnedRows(day, tradition, pinnedIds))
    .sort((a, b) => (a.at ?? Infinity) - (b.at ?? Infinity) || a.order - b.order);
}

function rowPassed(row, now, current) {
  const end = row.until ?? row.at;
  return Number.isFinite(end) && end <= now &&
    !(row.kind === 'prayer' && current?.id === row.id && current.at === row.at);
}

if (typeof module !== 'undefined') module.exports = {
  supportedTraditions, activeRestriction, extraEntries, restrictionsFor, timingLabel, pinnedRows, timetableRows, rowPassed,
};
