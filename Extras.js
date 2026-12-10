const traditions = ['common', 'hanafi', 'maliki', 'shafii', 'hanbali', 'jafari'];

function supportedTraditions() { return traditions; }

const guides = {
  ishraq: 'https://ramazan.muftyat.kz/ar/ramazan-minberi/ramazan-krim/',
  duha: 'https://dar-alifta.org/ar/fatwa/details/19998',
  muftiyatDuha: 'https://www.muftyat.kz/ar/articles/islam-and-society/2017-10-24/18910-tayi-uayittyi-berekel-etetn-5-snnet/',
  awwabin: 'https://namaz.muftyat.kz/kk/kniga-namaza/?article=npil-namazdar',
  tahajjud: 'https://www.aliftaa.jo/en-fatwas/3498/Difference-between-Qiyam-alLayl-Tahajjud-and-Taraweeh-Prayer',
  witr: 'https://www.aliftaa.jo/en-fatwas/4311/DefaultEn.aspx',
  hanafiWitr: 'https://namaz.muftyat.kz/ar/kniga-namaza/?article=namaz-turleri',
  tarawih: 'https://ramazan.muftyat.kz/kk/tarauikh-namazy/tarauikh-namazdyn-uakyty/',
  ghufayla: 'https://www.sistani.org/english/book/48/2217/',
  layl: 'https://www.sistani.org/english/book/26890/8501/',
  jafariNafila: 'https://www.sistani.org/english/book/48/2216/',
  ramadanNafila: 'https://www.sistani.org/arabic/book/23/1930/',
  imsak: 'https://www.muftyat.kz/kk/qa/namaz/2024-03-13/44293-sresn-shuge-atyistyi-sratar/',
  midnight: 'https://www.sistani.org/english/book/46/2033/',
  solar: 'https://dar-alifta.org/en/fatwa/details/6454/disliked-prayer-times',
  muftiyatSolar: 'https://namaz.muftyat.kz/ru/kniga-namaza/?article=namaz-uakyty',
  friday: 'https://dorar.net/en/feqhia/109',
};

function restrictionsFor(day, tradition) {
  if (!day.extras || tradition === 'jafari') return [];
  const { sunrise, sunriseClear, noonStart, noonEnd, sunsetStart, sunset } = day.extras;
  const guide = day.extras.muftiyat && tradition === 'hanafi' ? guides.muftiyatSolar : guides.solar;
  const candidates = [
    { id: 'sunrisePause', start: sunrise, end: sunriseClear, guide },
    { id: 'sunsetPause', start: sunsetStart, end: sunset, guide },
  ];
  if (['hanafi', 'shafii', 'hanbali'].includes(tradition) && !(tradition === 'shafii' && day.extras.friday)) {
    candidates.splice(1, 0, {
      id: 'noonPause', start: noonStart, end: noonEnd,
      guide: tradition === 'shafii' ? guides.friday : guide,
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
  const markers = [
    { id: 'imsak', start: imsak, guide: guides.imsak },
    { id: 'midnight', start: midnight, guide: tradition === 'jafari' ? guides.midnight : guides.tahajjud },
  ].filter(item => item.start);

  if (tradition === 'jafari') {
    const prayers = [
      { id: 'maghribNafila', guide: guides.jafariNafila },
      { id: 'ghufayla', guide: guides.ghufayla },
      { id: 'ishaNafila', guide: guides.jafariNafila },
      { id: 'layl', start: lastThird, guide: guides.layl },
      { id: 'jafariWitr', guide: guides.layl },
    ];
    if (ramadan) prayers.push({ id: 'ramadanNafila', guide: guides.ramadanNafila });
    return [...prayers, ...markers];
  }

  const prayers = [
    { id: 'ishraq', start: sunriseClear, guide: guides.ishraq },
    { id: 'duha', start: sunriseClear, end: duhaEnd,
      guide: day.extras.muftiyat ? guides.muftiyatDuha : guides.duha },
    { id: 'awwabin', guide: guides.awwabin },
    { id: 'tahajjud', start: lastThird, guide: guides.tahajjud },
    { id: 'witr', guide: tradition === 'hanafi' ? guides.hanafiWitr : guides.witr,
      hint: tradition === 'hanafi' ? 'witrHanafi' : 'witr' },
  ];
  if (ramadan || yearRoundTarawih) {
    prayers.push({ id: 'tarawih', hint: ramadan ? 'tarawih' : 'tarawihOffSeason', guide: guides.tarawih });
  }
  return [...prayers, ...markers];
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

function timetableRows(day, tradition, pinnedIds) {
  if (!day) return [];
  const cautions = restrictionsFor(day, tradition);
  const sunriseCaution = cautions.find(item => item.id === 'sunrisePause');
  const rows = day.entries.map(entry => Object.assign({}, entry, {
    kind: entry.id === 'sunrise' ? 'marker' : 'prayer',
    detail: entry.id === 'sunrise' ? sunriseCaution : undefined,
    order: 0,
  }));
  for (const item of cautions) {
    if (item === sunriseCaution) continue;
    rows.push({ id: item.id, kind: 'caution', at: item.start.at, until: item.end.at, detail: item, order: 0 });
  }

  const maghrib = day.entries.find(entry => entry.id === 'maghrib')?.at;
  const isha = day.entries.find(entry => entry.id === 'isha')?.at;
  const { midnight, nextFajr, lastThird } = day.extras || {};
  const available = extraEntries(day, tradition, false);
  const nightEnd = nextFajr?.at;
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

function rowPassed(row, now, current) {
  const end = row.until ?? row.at;
  return Number.isFinite(end) && end <= now &&
    !(row.kind === 'prayer' && current?.id === row.id && current.at === row.at);
}

if (typeof module !== 'undefined') module.exports = {
  supportedTraditions, activeRestriction, extraEntries, restrictionsFor, timingLabel, timetableRows, rowPassed,
};
