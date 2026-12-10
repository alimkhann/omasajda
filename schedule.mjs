import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const minute = 60_000;
const hour = 60 * minute;
const day = 24 * hour;
const prayers = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const methods = { muftiyat: 'ISNA', isna: 'ISNA', mwl: 'MWL', karachi: 'Karachi' };
function profileFrom(json) {
  const input = JSON.parse(json);
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new Error('The profile must be a JSON object.');
  }

  const { name, latitude, longitude, timeZone, method = 'mwl',
    asr = method === 'muftiyat' ? 'hanafi' : 'standard' } = input;
  if (typeof name !== 'string' || !name.trim() || name.length > 64 ||
      !Number.isFinite(latitude) || Math.abs(latitude) > 90 ||
      !Number.isFinite(longitude) || Math.abs(longitude) > 180 ||
      typeof timeZone !== 'string' || timeZone.length > 64 ||
      typeof method !== 'string' || !Object.hasOwn(methods, method) || !['hanafi', 'standard'].includes(asr) ||
      (method === 'muftiyat' && asr !== 'hanafi')) {
    throw new Error('Invalid prayer profile. Check name, coordinates, time zone, method, and Asr convention.');
  }

  return { name: name.trim(), latitude, longitude, timeZone, method, asr };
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

function createSchedule(profile, now) {
  const dateFormat = new Intl.DateTimeFormat('en-CA', {
    timeZone: profile.timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
  });
  const timeFormat = new Intl.DateTimeFormat('en-GB', {
    timeZone: profile.timeZone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
  });
  const source = readFileSync(new URL('./vendor/PrayTimes.js', import.meta.url), 'utf8');
  const calculate = runInNewContext(source + '\nprayTimes');
  calculate.setMethod(methods[profile.method]);
  calculate.adjust({ asr: profile.asr === 'hanafi' ? 'Hanafi' : 'Standard', highLats: 'AngleBased' });
  if (profile.method === 'muftiyat') {
    const adjustment = profile.latitude < 48 ? 3 : 5;
    calculate.tune({ sunrise: -adjustment, dhuhr: adjustment, asr: adjustment, maghrib: adjustment });
  }

  const utcToday = Date.parse(dateKey(dateFormat, now));
  const days = [-1, 0, 1, 2].map(offset => {
    const utcMidnight = utcToday + offset * day;
    const date = new Date(utcMidnight).toISOString().slice(0, 10);
    const startsAt = startOfDate(dateFormat, date, utcMidnight);
    const solarNoon = new Date(startsAt + 12 * hour + profile.longitude * hour / 15);
    const solarDate = solarNoon.toISOString().slice(0, 10);
    const values = calculate.getTimes(solarDate.split('-').map(Number),
      [profile.latitude, profile.longitude], 0, 0, 'Float');
    const solarMidnight = Date.parse(solarDate);
    const instant = id => Number.isFinite(values[id]) ? solarMidnight + Math.round(values[id] * 60) * minute : null;
    const entries = prayers.map(id => {
      const at = instant(id);
      return { id, at, time: at === null ? null : timeFormat.format(at) };
    });
    return { date, startsAt, sunsetAt: instant('sunset'), entries };
  });

  return { profile, days };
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
