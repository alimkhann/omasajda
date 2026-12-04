import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { networkProfile, viewAt } from '../View.js';

const at = time => Date.parse(time);
const today = at('2026-12-04T00:00+05:00');
const tomorrow = at('2026-12-05T00:00+05:00');
const sunrise = { id: 'sunrise', at: at('2026-12-04T07:04+05:00') };
const dhuhr = { id: 'dhuhr', at: at('2026-12-04T11:45+05:00') };
const isha = { id: 'isha', at: at('2026-12-04T17:42+05:00') };
const fajr = { id: 'fajr', at: at('2026-12-05T05:43+05:00') };
const schedule = { days: [
  { date: '2026-12-04', startsAt: today, entries: [sunrise, dhuhr, { id: 'asr', at: null }, isha] },
  { date: '2026-12-05', startsAt: tomorrow, entries: [fajr] },
  { date: '2026-12-06', startsAt: at('2026-12-06T00:00+05:00'), entries: [] },
] };

test('keeps sunrise in the timetable and skips it when selecting the next prayer', () => {
  const view = viewAt(schedule, sunrise.at - 60_000);
  assert.equal(view.today.entries[0], sunrise);
  assert.equal(view.next.entry, dhuhr);
});

test('advances when the next prayer starts and skips unavailable times', () => {
  assert.equal(viewAt(schedule, dhuhr.at).next.entry, isha);
});

test('selects tomorrow’s Fajr after Isha, then changes the date at local midnight', () => {
  assert.deepEqual(viewAt(schedule, isha.at).next, { entry: fajr, tomorrow: true });
  assert.equal(viewAt(schedule, tomorrow).today.date, '2026-12-05');
  assert.deepEqual(viewAt(schedule, tomorrow).next, { entry: fajr, tomorrow: false });
});

test('an unavailable schedule has no next prayer', () => {
  assert.equal(viewAt(null, today).next, null);
});

test('accepts bounded network location data and rejects invalid profiles', () => {
  const payload = {
    name: ' Pavlodar ', latitude: 52.27601, longitude: 76.96881,
    timezone: 'Asia/Almaty', country: 'KZ',
  };

  assert.deepEqual(networkProfile(JSON.stringify(payload)), {
    name: 'Pavlodar', latitude: 52.27601, longitude: 76.96881,
    timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi',
  });
  assert.equal(networkProfile(JSON.stringify({ ...payload, longitude: 181 })), null);
  assert.equal(networkProfile(' '.repeat(4097)), null);
  assert.equal(networkProfile('<html>Unavailable</html>'), null);
});
