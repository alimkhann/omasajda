import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const minute = 60_000;
const hour = 60 * minute;
const day = 24 * hour;
const prayers = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const methods = { muftiyat: 'ISNA', isna: 'ISNA', mwl: 'MWL', karachi: 'Karachi', jafari: 'Jafari' };
const traditions = ['common', 'hanafi', 'maliki', 'shafii', 'hanbali', 'jafari'];
const muftiyatRamadan = {
  2026: ['2026-02-19', '2026-03-20',
    'https://www.muftyat.kz/kk/news/qmdb/2026-02-11/47784-biyilyi-ramazan-ajyi-19-apanda-bastaladyi/'],
  2027: ['2027-02-08', '2027-03-09',
    'https://www.muftyat.kz/kk/holiday/dini-kunder-kestesi/2026-10-16/48888-2027-zhyildyi-dni-knder-kestes-bektld/'],
};

function isCivilDate(value) {
  if (value === '') return true;
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const instant = Date.parse(value);
  return Number.isFinite(instant) && new Date(instant).toISOString().slice(0, 10) === value;
}

function isWallTime(value) {
  return value === '' || (typeof value === 'string' && /^(?:[01]\d|2[0-3]):[0-5]\d$/.test(value));
}

function mosqueOffset(value) {
  if (typeof value !== 'string' || !/^\+(?:0|[1-9]\d{0,2})$/.test(value)) return null;
  const minutes = Number(value.slice(1));
  return minutes <= 180 ? minutes : null;
}

function isMosqueTime(value, allowZero) {
  if (isWallTime(value)) return true;
  const offset = mosqueOffset(value);
  return offset !== null && (allowZero || offset > 0);
}

function profileFrom(json) {
  const input = JSON.parse(json);
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new Error('The profile must be a JSON object.');
  }

  const { name, latitude, longitude, timeZone, method = 'mwl',
    asr = method === 'muftiyat' ? 'hanafi' : 'standard',
    tradition = method === 'jafari' ? 'jafari' : asr === 'hanafi' ? 'hanafi' : 'common',
    ramadanStart = '', ramadanEid = '', mosqueJummah = '', mosqueTarawih = '' } = input;
  if (typeof name !== 'string' || !name.trim() || name.length > 64 ||
      !Number.isFinite(latitude) || Math.abs(latitude) > 90 ||
      !Number.isFinite(longitude) || Math.abs(longitude) > 180 ||
      typeof timeZone !== 'string' || timeZone.length > 64 ||
      typeof method !== 'string' || !Object.hasOwn(methods, method) || !['hanafi', 'standard'].includes(asr) ||
      (method === 'muftiyat' && asr !== 'hanafi') || (method === 'jafari' && asr !== 'standard') ||
      !traditions.includes(tradition)) {
    throw new Error('Invalid prayer profile. Check name, coordinates, time zone, method, and Asr convention.');
  }
  if (!isCivilDate(ramadanStart) || !isCivilDate(ramadanEid)) {
    throw new Error('Use YYYY-MM-DD for Ramadan dates.');
  }
  if (ramadanStart && ramadanEid) {
    const length = (Date.parse(ramadanEid) - Date.parse(ramadanStart)) / day;
    if (length !== 29 && length !== 30) throw new Error('Eid must follow the first fast by 29 or 30 days.');
  }
  if (!isMosqueTime(mosqueJummah, true) || !isMosqueTime(mosqueTarawih, false)) {
    throw new Error('Use HH:mm or +minutes for mosque times.');
  }
  return {
    name: name.trim(), latitude, longitude, timeZone, method, asr, tradition,
    ramadanStart, ramadanEid, mosqueJummah, mosqueTarawih,
  };
}

function dateKey(formatter, instant) {
  const fields = Object.fromEntries(formatter.formatToParts(instant).map(({ type, value }) => [type, value]));
  return [fields.year, fields.month, fields.day].join('-');
}

function startOfDate(formatter, key, utcMidnight) {
  let low = utcMidnight - day;
  let high = utcMidnight + day;
  while (low < high) {
    const mid = Math.floor((low + high) / 2);
    if (dateKey(formatter, mid) < key) low = mid + 1;
    else high = mid;
  }
  return low;
}

function localInstant(date, time, dateFormat, timeFormat) {
  if (!time) return null;
  const wallMinute = Date.parse(date + 'T' + time + ':00Z');
  const localMinute = at => Date.parse(dateKey(dateFormat, at) + 'T' + timeFormat.format(at) + ':00Z');
  // Check both sides of an offset change. Pick the first occurrence on a clock fold,
  // and leave a nonexistent clock time unset.
  const candidates = [wallMinute - day, wallMinute, wallMinute + day]
    .map(sample => wallMinute - (localMinute(sample) - sample))
    .filter(at => localMinute(at) === wallMinute);
  return candidates.length ? Math.min(...candidates) : null;
}

function ramadanNight(date, firstFast, eid, estimated) {
  const instant = Date.parse(date);
  const anchor = Date.parse(firstFast || eid);
  // One confirmed boundary only replaces the estimate for its own Ramadan.
  if (!Number.isFinite(anchor) || Math.abs(instant - anchor) > 45 * day) {
    return estimated(instant);
  }

  const monthLengths = [29 * day, 30 * day];
  const start = firstFast ? Date.parse(firstFast)
    : monthLengths.map(length => anchor - length).find(candidate =>
      estimated(candidate) && !estimated(candidate - day)) ?? anchor - 30 * day;
  const end = eid ? Date.parse(eid)
    : monthLengths.map(length => anchor + length).find(candidate =>
      !estimated(candidate) && estimated(candidate - day)) ?? anchor + 30 * day;
  return start <= instant && instant < end;
}

// Use the same civil-date predicate for Settings and the night timetable.
function currentOrNextRamadan(utcToday, includes) {
  const limit = utcToday + 400 * day;
  let start = utcToday;
  while (start <= limit && !includes(start)) start += day;
  if (start > limit) return null;
  while (start > utcToday - 31 * day && includes(start - day)) start -= day;
  let end = start + day;
  while (end <= start + 32 * day && includes(end)) end += day;
  const iso = instant => new Date(instant).toISOString().slice(0, 10);
  return { firstFast: iso(start), eid: iso(end) };
}

function ramadanObservance(utcToday, profile, estimate, useMuftiyatCalendar) {
  const range = currentOrNextRamadan(utcToday, estimate);
  if (!range) return null;
  const published = useMuftiyatCalendar ? muftiyatRamadan[range.firstFast.slice(0, 4)] : null;
  const sourceUrl = published?.[0] === range.firstFast && published?.[1] === range.eid ? published[2] : '';
  const automatic = { ...range, source: sourceUrl ? 'muftiyat' : 'estimate', sourceUrl };

  const { ramadanStart, ramadanEid } = profile;
  if (!ramadanStart && !ramadanEid) return { automatic, observed: null };
  const observed = currentOrNextRamadan(utcToday, instant =>
    ramadanNight(new Date(instant).toISOString().slice(0, 10), ramadanStart, ramadanEid, estimate));
  const manualBoundaries = Number(!!ramadanStart && observed?.firstFast === ramadanStart) +
    Number(!!ramadanEid && observed?.eid === ramadanEid);
  return { automatic, observed: manualBoundaries ? { ...observed, manualBoundaries } : null };
}

function createSchedule(profile, now) {
  const dateFormat = new Intl.DateTimeFormat('en-CA', {
    timeZone: profile.timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
  });
  const timeFormat = new Intl.DateTimeFormat('en-GB', {
    timeZone: profile.timeZone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
  });
  const hijriMonth = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura', {
    timeZone: 'UTC', month: 'numeric',
  });
  const estimateRamadan = instant => hijriMonth.format(instant) === '9';
  const hijriDateFormat = new Intl.DateTimeFormat('en-GB-u-ca-islamic-umalqura', {
    timeZone: profile.timeZone, day: 'numeric', month: 'long', year: 'numeric', era: 'short',
  });
  const mark = at => Number.isFinite(at) ? { at, time: timeFormat.format(at) } : null;
  const mosqueTime = (date, time) => localInstant(date, time, dateFormat, timeFormat);
  // Apply only a user-provided mosque rule, never a default offset.
  const announcedOffset = (offset, start, end) => {
    if (offset === null || !Number.isFinite(start) || !Number.isFinite(end)) return null;
    const at = start + offset * minute;
    return at < end ? at : null;
  };
  const jummahOffset = mosqueOffset(profile.mosqueJummah);
  const tarawihOffset = mosqueOffset(profile.mosqueTarawih);
  const muftiyat = profile.method === 'muftiyat';
  const estimateSunniRamadan = instant => {
    const date = new Date(instant).toISOString().slice(0, 10);
    const published = muftiyat ? muftiyatRamadan[date.slice(0, 4)] : null;
    return published ? published[0] <= date && date < published[1] : estimateRamadan(instant);
  };
  const timingNotes = profile.tradition === 'jafari' ? { asr: 'jafariAfterDhuhr', isha: 'jafariAfterMaghrib' } : {};
  const adjustment = muftiyat ? (profile.latitude < 48 ? 3 : 5) : 0;
  const source = readFileSync(new URL('./vendor/PrayTimes.js', import.meta.url), 'utf8');
  const calculate = runInNewContext(source + '\nprayTimes');
  calculate.setMethod(methods[profile.method]);
  calculate.adjust({ asr: profile.asr === 'hanafi' ? 'Hanafi' : 'Standard', highLats: 'AngleBased' });
  if (muftiyat) {
    calculate.tune({ sunrise: -adjustment, dhuhr: adjustment, asr: adjustment, maghrib: adjustment });
  }

  const utcToday = Date.parse(dateKey(dateFormat, now));
  const days = [-1, 0, 1, 2, 3].map(offset => {
    const utcMidnight = utcToday + offset * day;
    const date = new Date(utcMidnight).toISOString().slice(0, 10);
    const startsAt = startOfDate(dateFormat, date, utcMidnight);
    const solarNoon = new Date(startsAt + 12 * hour + profile.longitude * hour / 15);
    const solarDate = solarNoon.toISOString().slice(0, 10);
    const values = calculate.getTimes(solarDate.split('-').map(Number),
      [profile.latitude, profile.longitude], 0, 0, 'Float');
    const solarMidnight = Date.parse(solarDate);
    const instant = value => Number.isFinite(value) ? solarMidnight + Math.round(value * 60) * minute : null;
    const entries = prayers.map(id => {
      const at = instant(values[id]);
      return { id, at, time: at === null ? null : timeFormat.format(at), timingNote: timingNotes[id] };
    });

    const sunriseAt = instant(values.sunrise + adjustment / 60);
    const sunsetAt = instant(values.sunset);
    const noonAt = instant(values.dhuhr - adjustment / 60);
    const solarElevation = (near, direction) => {
      const longitudeHours = profile.longitude / 15;
      return instant(calculate.sunAngleTime(-5, (near + longitudeHours) / 24, direction) - longitudeHours);
    };
    const sunriseClearAt = muftiyat && sunriseAt !== null ? sunriseAt + 45 * minute
      : solarElevation(values.sunrise, 'ccw');
    const sunsetStartAt = muftiyat && sunsetAt !== null ? sunsetAt - 45 * minute
      : solarElevation(values.sunset);
    const noonStart = noonAt === null ? null : noonAt - minute;
    const noonEnd = noonAt === null ? null : noonAt + Math.max(1, adjustment) * minute;
    const duhaEnd = noonAt === null ? null : muftiyat ? instant(values.dhuhr) - 45 * minute : noonStart;
    const friday = new Date(utcMidnight).getUTCDay() === 5;
    const extras = {
      muftiyat,
      friday,
      jummah: !friday ? null : mark(jummahOffset === null ? mosqueTime(date, profile.mosqueJummah)
        : announcedOffset(jummahOffset, instant(values.dhuhr), instant(values.asr))),
      sunrise: mark(sunriseAt),
      sunriseClear: mark(noonAt !== null && sunriseClearAt < noonAt ? sunriseClearAt : null),
      noonStart: mark(noonStart),
      noonEnd: mark(noonEnd),
      duhaEnd: mark(duhaEnd !== null && sunriseClearAt !== null && duhaEnd > sunriseClearAt ? duhaEnd : null),
      sunset: mark(sunsetAt),
      sunsetStart: mark(noonAt !== null && sunsetStartAt > noonAt ? sunsetStartAt : null),
      imsak: mark(instant(values.imsak)),
    };
    const hijriDate = hijriDateFormat.format(startsAt + 12 * hour);
    return { date, hijriDate, startsAt, sunsetAt, entries, extras };
  });

  for (let i = 0; i + 1 < days.length; i++) {
    const today = days[i];
    const tomorrow = days[i + 1];
    const nextFajr = tomorrow.entries[0].at;
    today.extras.nextFajr = mark(nextFajr);
    if (today.sunsetAt !== null && nextFajr !== null && nextFajr > today.sunsetAt) {
      const night = nextFajr - today.sunsetAt;
      today.extras.midnight = mark(today.sunsetAt + Math.round(night / (2 * minute)) * minute);
      today.extras.lastThird = mark(today.sunsetAt + Math.round(2 * night / (3 * minute)) * minute);
    }
    // The lunar date that follows this evening is the civil date of the next fast.
    today.extras.ramadan = {
      sunni: ramadanNight(tomorrow.date, profile.ramadanStart, profile.ramadanEid, estimateSunniRamadan),
      jafari: ramadanNight(tomorrow.date, profile.ramadanStart, profile.ramadanEid, estimateRamadan),
    };
    if (today.extras.ramadan.sunni && profile.tradition !== 'jafari' && profile.mosqueTarawih) {
      const isha = today.entries.find(entry => entry.id === 'isha')?.at;
      today.extras.tarawih = Number.isFinite(isha) && Number.isFinite(nextFajr) ? mark(
        tarawihOffset === null
          ? [today.date, tomorrow.date].map(date => mosqueTime(date, profile.mosqueTarawih))
              .find(at => Number.isFinite(at) && at > isha && at < nextFajr)
          : announcedOffset(tarawihOffset, isha, nextFajr),
      ) : null;
    }
  }

  const useMuftiyatCalendar = muftiyat && profile.tradition !== 'jafari';
  const observanceEstimate = profile.tradition === 'jafari' ? estimateRamadan : estimateSunniRamadan;
  return { profile, days, localObservance: {
    ramadan: ramadanObservance(utcToday, profile, observanceEstimate, useMuftiyatCalendar),
  } };
}

try {
  const profile = profileFrom(process.argv[2] ?? '{}');
  if (process.argv[3] === '--validate') {
    new Intl.DateTimeFormat('en', { timeZone: profile.timeZone });
  } else {
    const now = process.argv[3] ? Date.parse(process.argv[3]) : Date.now();
    process.stdout.write(JSON.stringify(createSchedule(profile, now)));
  }
} catch (error) {
  process.stderr.write(error.message + '\n');
  process.exitCode = 1;
}
