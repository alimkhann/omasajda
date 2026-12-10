import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const minute = 60_000;
const hour = 60 * minute;
const day = 24 * hour;
const prayers = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const methods = { muftiyat: 'ISNA', isna: 'ISNA', mwl: 'MWL', karachi: 'Karachi' };
const muftiyatRamadan = {
  2026: ['2026-02-19', '2026-03-20'],
  2027: ['2027-02-08', '2027-03-09'],
};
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
  const hijriMonth = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura', {
    timeZone: profile.timeZone, month: 'numeric',
  });
  const hijriDateFormat = new Intl.DateTimeFormat('en-GB-u-ca-islamic-umalqura', {
    timeZone: profile.timeZone, day: 'numeric', month: 'long', year: 'numeric', era: 'short',
  });
  const mark = at => Number.isFinite(at) ? { at, time: timeFormat.format(at) } : null;
  const muftiyat = profile.method === 'muftiyat';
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
      return { id, at, time: at === null ? null : timeFormat.format(at) };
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
    const extras = {
      muftiyat,
      friday: new Date(utcMidnight).getUTCDay() === 5,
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
    const published = muftiyat ? muftiyatRamadan[tomorrow.date.slice(0, 4)] : null;
    today.extras.ramadan = published ? published[0] <= tomorrow.date && tomorrow.date < published[1]
      : hijriMonth.format(tomorrow.startsAt + 12 * hour) === '9';
  }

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
