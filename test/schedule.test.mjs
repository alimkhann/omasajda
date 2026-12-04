import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../schedule.mjs', import.meta.url));

function scheduleAt(now, profile = {}) {
  return JSON.parse(execFileSync(process.execPath, [script, JSON.stringify(profile), now], {
    env: { ...process.env, TZ: 'America/Los_Angeles' },
    encoding: 'utf8',
  }));
}

test('calculates the published Almaty timetable using the city date', () => {
  const schedule = scheduleAt('2026-12-04T04:00:00+05:00', {
    name: 'Almaty', latitude: 43.238293, longitude: 76.945465,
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

test('starts with the published Ekibastuz timetable', () => {
  const schedule = scheduleAt('2026-12-04T04:00:00+05:00');

  assert.equal(schedule.profile.name, 'Ekibastuz');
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
