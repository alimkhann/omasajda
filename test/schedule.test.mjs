import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../schedule.mjs', import.meta.url));

function scheduleAt(now, profile = {}) {
  return JSON.parse(execFileSync(process.execPath, [script, JSON.stringify(profile), now], {
    env: { ...process.env, TZ: 'America/Los_Angeles' },
    encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
  }));
}

test('assigns a Hijri label to the daytime date in the selected city', () => {
  const { days } = scheduleAt('2026-12-10T01:00:00+05:00', {
    name: 'Ekibastuz', latitude: 51.729778, longitude: 75.326583,
    timeZone: 'Asia/Almaty', method: 'muftiyat',
  });
  assert.equal(days[1].date, '2026-12-10');
  assert.equal(days[1].hijriDate, '1 Rajab 1448 AH');
  assert.equal(days[2].hijriDate, '2 Rajab 1448 AH');
});

test('calculates the published Almaty timetable using the city date', () => {
  const schedule = scheduleAt('2026-12-04T04:00:00+05:00', {
    name: 'Almaty', latitude: 43.238293, longitude: 76.945465,
    timeZone: 'Asia/Almaty', method: 'muftiyat',
  });
  const today = schedule.days[1];

  assert.equal(today.date, '2026-12-04');
  assert.equal(today.startsAt, Date.parse('2026-12-04T00:00:00+05:00'));
  assert.deepEqual(Object.fromEntries(today.entries.map(({ id, time }) => [id, time])), {
    fajr: '05:42',
    sunrise: '07:04',
    dhuhr: '11:45',
    asr: '14:38',
    maghrib: '16:20',
    isha: '17:42',
  });
  assert.equal(today.entries[0].at, Date.parse('2026-12-04T05:42:00+05:00'));
});

test('calculates the published Ekibastuz timetable for its saved profile', () => {
  const schedule = scheduleAt('2026-12-04T04:00:00+05:00', {
    name: 'Ekibastuz', latitude: 51.729778, longitude: 75.326583,
    timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi',
  });

  assert.equal(schedule.profile.name, 'Ekibastuz');
  assert.equal(schedule.days[1].sunsetAt, Date.parse('2026-12-04T15:51:00+05:00'));
  assert.deepEqual(schedule.days[1].entries.map(entry => entry.time),
    ['06:04', '07:42', '11:54', '14:09', '15:56', '17:33']);
});

test('uses the prayer location’s daylight saving transition instead of the host zone', () => {
  const schedule = scheduleAt('2026-03-08T01:00:00-05:00', {
    name: 'New York', latitude: 40.7128, longitude: -74.006,
    timeZone: 'America/New_York', method: 'isna', asr: 'standard',
  });

  assert.equal(schedule.days[1].startsAt, Date.parse('2026-03-08T00:00:00-05:00'));
  assert.equal(schedule.days[2].startsAt - schedule.days[1].startsAt, 23 * 60 * 60 * 1000);
  assert.equal(schedule.days[1].entries[0].at, Date.parse(`2026-03-08T${schedule.days[1].entries[0].time}:00-04:00`));
});

test('rejects non-string calculation methods', () => {
  assert.throws(() => execFileSync(process.execPath, [script, '{"method":["muftiyat"]}'], {
    stdio: 'pipe',
  }), { status: 1 });
});

test('requires a location instead of calculating for a default city', () => {
  assert.throws(() => scheduleAt('2026-12-04T04:00:00+05:00'), { status: 1 });
});

test('changing the saved Asr convention changes its displayed start time', () => {
  const city = { name: 'London', latitude: 51.5072, longitude: -0.1276, timeZone: 'Europe/London' };
  const now = '2026-12-04T12:00:00Z';
  const asr = schedule => schedule.days[1].entries.find(entry => entry.id === 'asr');
  assert.ok(asr(scheduleAt(now, { ...city, asr: 'hanafi' })).at > asr(scheduleAt(now, city)).at);
});

test('validates the profile time zone before settings can save it', () => {
  const profile = { name: 'London', latitude: 51.5, longitude: -0.12, timeZone: 'Europe/London' };
  const validate = data => execFileSync(process.execPath, [script, JSON.stringify(data), '--validate'], {
    stdio: 'pipe',
  });
  assert.equal(validate(profile).length, 0);
  assert.throws(() => validate({ ...profile, timeZone: 'Europe/Not_A_Zone' }), { status: 1 });
});
