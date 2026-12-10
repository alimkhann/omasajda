import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { cityResults, clockLabel, clockRange, networkProfile, savedCity, viewAt } from '../View.js';

test('formats noon, midnight and afternoon while keeping the default 24-hour time', () => {
  assert.equal(clockLabel('00:02', '12h', 'AM', 'PM'), '12:02 AM');
  assert.equal(clockLabel('12:07', '12h', 'AM', 'PM'), '12:07 PM');
  assert.equal(clockLabel('17:33', '12h', 'AM', 'PM'), '5:33 PM');
  assert.equal(clockLabel('06:10', '12h', 'AM', 'PM'), '6:10 AM');
  assert.equal(clockLabel('17:33', '24h', 'AM', 'PM'), '17:33');
  assert.equal(clockLabel(null, '12h', 'AM', 'PM'), '');
  assert.deepEqual(clockRange('07:54', '08:39', '12h', 'AM', 'PM'), ['7:54', '8:39 AM']);
  assert.deepEqual(clockRange('11:58', '12:03', '12h', 'AM', 'PM'), ['11:58 AM', '12:03 PM']);
});

const at = time => Date.parse(time);
const today = at('2026-12-04T00:00+05:00');
const tomorrow = at('2026-12-05T00:00+05:00');
const morning = { id: 'fajr', at: at('2026-12-04T06:04+05:00') };
const sunrise = { id: 'sunrise', at: at('2026-12-04T07:04+05:00') };
const dhuhr = { id: 'dhuhr', at: at('2026-12-04T11:45+05:00') };
const asr = { id: 'asr', at: at('2026-12-04T14:09+05:00') };
const sunsetAt = at('2026-12-04T15:51+05:00');
const maghrib = { id: 'maghrib', at: at('2026-12-04T15:56+05:00') };
const isha = { id: 'isha', at: at('2026-12-04T17:42+05:00') };
const fajr = { id: 'fajr', at: at('2026-12-05T05:43+05:00') };
const schedule = { days: [
  { date: '2026-12-04', startsAt: today, sunsetAt, entries: [morning, sunrise, dhuhr, asr, maghrib, isha] },
  { date: '2026-12-05', startsAt: tomorrow, entries: [fajr] },
  { date: '2026-12-06', startsAt: at('2026-12-06T00:00+05:00'), entries: [] },
] };

test('keeps sunrise in the timetable and skips it when selecting the next prayer', () => {
  const view = viewAt(schedule, sunrise.at - 60_000);
  assert.ok(view.today.entries.includes(sunrise));
  assert.equal(view.next.entry, dhuhr);
});

test('advances when the next prayer starts and skips unavailable times', () => {
  const unavailable = { days: [{ ...schedule.days[0], entries: [dhuhr, { id: 'asr', at: null }, isha] },
    ...schedule.days.slice(1)] };
  assert.equal(viewAt(unavailable, dhuhr.at).next.entry, isha);
  assert.equal(viewAt(unavailable, dhuhr.at).current, null);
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

test('offers bounded geocoding results with region labels and local calculation defaults', () => {
  const data = { results: [
    { name: 'Ekibastuz', latitude: 51.72, longitude: 75.32, timezone: 'Asia/Almaty',
      admin1: 'Pavlodar Region', country: 'Kazakhstan', country_code: 'KZ' },
    { name: 'London', latitude: 51.50, longitude: -0.12, timezone: 'Europe/London',
      admin1: 'England', country: 'United Kingdom', country_code: 'GB' },
    { name: 'Missing timezone', latitude: 52, longitude: 71 },
  ] };
  const [ekibastuz, london] = cityResults(JSON.stringify(data));

  assert.equal(ekibastuz.label, 'Ekibastuz, Pavlodar Region, Kazakhstan');
  assert.equal(ekibastuz.profile.method, 'muftiyat');
  assert.equal(ekibastuz.profile.asr, 'hanafi');
  assert.equal(london.profile.method, 'mwl');
  assert.equal(london.profile.asr, 'standard');
  assert.equal(cityResults(JSON.stringify(data)).length, 2);
  assert.deepEqual(cityResults('{}'), []);
  assert.equal(cityResults('not JSON'), null);
  assert.equal(cityResults(JSON.stringify({ results: {} })), null);
  assert.equal(cityResults(' '.repeat(24577)), null);
});

test('keeps legacy saved city defaults without selecting a city for a new install', () => {
  assert.deepEqual(savedCity(null), {});
  assert.deepEqual(savedCity({}), {});
  assert.deepEqual(savedCity({ name: 'Almaty', latitude: 43.238293, longitude: 76.945465 }), {
    name: 'Almaty', latitude: 43.238293, longitude: 76.945465,
    timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi',
  });
  const recent = { name: 'London', autoLocation: false, timeZone: 'Europe/London' };
  assert.equal(savedCity(recent), recent);
});

test('shows the current prayer and the next one at their exact start times', () => {
  const before = viewAt(schedule, maghrib.at - 60_000);
  assert.equal(before.current, null);
  assert.equal(before.next.entry, maghrib);
  const after = viewAt(schedule, maghrib.at);
  assert.equal(after.current, maghrib);
  assert.equal(after.next.entry, isha);
});

test('ends Fajr at sunrise and Asr at sunset', () => {
  assert.equal(viewAt(schedule, sunrise.at - 60_000).current, morning);
  assert.equal(viewAt(schedule, sunrise.at).current, null);
  assert.equal(viewAt(schedule, sunsetAt - 60_000).current, asr);
  assert.equal(viewAt(schedule, sunsetAt).current, null);
});

test('keeps Isha active through midnight until the next Fajr', () => {
  const firstDay = { ...schedule.days[1], entries: [fajr, { id: 'sunrise', at: at('2026-12-05T07:05+05:00') }] };
  const overnight = { days: [schedule.days[0], firstDay, schedule.days[2]] };
  assert.equal(viewAt(overnight, tomorrow).current, isha);
  assert.equal(viewAt(overnight, tomorrow).next.entry, fajr);
  assert.equal(viewAt(overnight, fajr.at).current, fajr);
});

test('adds the next prayer to the bar only below 30 minutes during a prayer window', () => {
  const atThreshold = viewAt(schedule, isha.at - 30 * 60_000);
  assert.equal(atThreshold.current, maghrib);
  assert.equal(atThreshold.next.entry, isha);
  assert.equal(atThreshold.barNext, null);
  assert.equal(viewAt(schedule, isha.at - 30 * 60_000 + 1).barNext, isha);
});

test('shows the next prayer in the bar between prayer windows', () => {
  const afterSunrise = viewAt(schedule, sunrise.at);
  assert.equal(afterSunrise.current, null);
  assert.equal(afterSunrise.barNext, dhuhr);
});

test('includes a timed pin in the countdown without replacing the current daily prayer', () => {
  const tahajjud = { id: 'tahajjud', kind: 'extra', at: at('2026-12-05T04:00+05:00') };
  const midnight = { id: 'midnight', kind: 'marker', at: tomorrow };
  const cautions = { id: 'sunsetPause', kind: 'caution', at: isha.at + 1 };
  const extras = [[midnight, tahajjud, cautions]];
  const early = viewAt(schedule, isha.at, extras);
  assert.equal(early.next.entry, tahajjud);
  assert.equal(early.next.tomorrow, true);
  assert.equal(early.current, isha);
  assert.equal(early.barNext, null);
  assert.equal(viewAt(schedule, tahajjud.at - 60_000, extras).barNext, tahajjud);
  assert.equal(viewAt(schedule, tahajjud.at, extras).next.entry, fajr);
});

test('shows a relative pin alongside the daily prayer whose time anchors it', () => {
  const witr = { id: 'witr', kind: 'extra', at: isha.at, relative: 'afterIsha' };
  const nearIsha = viewAt(schedule, isha.at - 60_000, [[witr]]);
  assert.equal(nearIsha.next.entry, isha);
  assert.equal(nearIsha.barNext, isha);
  assert.deepEqual(nearIsha.nextCompanions, [witr]);
  assert.deepEqual(viewAt(schedule, isha.at, [[witr]]).nextCompanions, []);
});
