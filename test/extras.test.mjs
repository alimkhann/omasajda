import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { activeRestriction, extraEntries, restrictionsFor, rowPassed, timetableRows } from '../Extras.js';

const script = fileURLToPath(new URL('../schedule.mjs', import.meta.url));
const profile = {
  name: 'Ekibastuz', latitude: 51.729778, longitude: 75.326583,
  timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi',
};
function on(date, location = profile) {
  return JSON.parse(execFileSync(process.execPath, [script, JSON.stringify(location), date + 'T12:00:00+05:00']));
}

const schedule = on('2026-12-10');
const today = schedule.days[1];
const friday = schedule.days[2];
const ids = entries => entries.map(entry => entry.id);

test('uses the local solar estimates and ends the red state at the published cutoff', () => {
  const [sunrise, noon, sunset] = restrictionsFor(today, 'hanafi');
  assert.deepEqual([sunrise.start.time, sunrise.end.time], ['07:54', '08:39']);
  assert.deepEqual([noon.start.time, noon.end.time], ['11:50', '11:56']);
  assert.deepEqual([sunset.start.time, sunset.end.time], ['15:04', '15:49']);
  assert.equal(activeRestriction(schedule, sunset.start.at - 1, 'hanafi'), null);
  assert.equal(activeRestriction(schedule, sunset.start.at, 'hanafi').id, 'sunsetPause');
  assert.equal(activeRestriction(schedule, sunset.end.at, 'hanafi'), null);
});

test('applies the school and Friday rules to solar cautions', () => {
  assert.equal(restrictionsFor(today, 'shafii').length, 3);
  assert.equal(restrictionsFor(friday, 'shafii').length, 2);
  assert.equal(restrictionsFor(friday, 'hanbali').length, 3);
  assert.deepEqual(ids(restrictionsFor(today, 'maliki')), ['sunrisePause', 'sunsetPause']);
  assert.deepEqual(restrictionsFor(today, 'jafari'), []);
});

test('shows the Hanafi Witr wording and only school-appropriate supplemental prayers', () => {
  const hanafi = extraEntries(today, 'hanafi', false);
  const jafari = extraEntries(today, 'jafari', true);
  assert.equal(hanafi.find(item => item.id === 'witr').hint, 'witrHanafi');
  assert.ok(ids(jafari).includes('jafariWitr'));
  assert.ok(ids(jafari).includes('ghufayla'));
  assert.ok(!ids(jafari).includes('duha') && !ids(jafari).includes('tarawih'));
});

test('calculates overnight markers up to the following local Fajr', () => {
  assert.equal(today.extras.midnight.time, '23:00');
  assert.equal(today.extras.lastThird.time, '01:24');
  assert.ok(today.extras.lastThird.at < friday.entries[0].at);
  assert.equal(extraEntries(today, 'hanafi', true).find(item => item.id === 'tarawih').hint, 'tarawihOffSeason');
  assert.ok(!ids(extraEntries(today, 'hanafi', false)).includes('tarawih'));
});

test('shows Tarawih automatically on the nights in Muftiyat’s published Ramadan', () => {
  for (const [date, expected] of [
    ['2026-02-17', false], ['2026-02-18', true], ['2026-03-19', false],
    ['2027-02-06', false], ['2027-02-07', true], ['2027-03-08', false],
  ]) {
    const day = on(date).days[1];
    assert.equal(ids(extraEntries(day, 'hanafi', false)).includes('tarawih'), expected, date);
    assert.equal(ids(extraEntries(day, 'jafari', false)).includes('ramadanNafila'), expected, date);
  }
});

test('shows the physical sunrise caution separately from the published cutoff without pins', () => {
  const rows = timetableRows(today, 'hanafi', []);
  assert.deepEqual(ids(rows), [
    'fajr', 'sunrise', 'sunrisePause', 'noonPause', 'dhuhr', 'asr', 'sunsetPause', 'maghrib', 'isha',
  ]);
  const sunrise = rows.find(row => row.id === 'sunrise');
  assert.equal(sunrise.kind, 'marker');
  assert.equal(sunrise.time, '07:49');
  const caution = rows.find(row => row.id === 'sunrisePause');
  assert.equal(caution.kind, 'caution');
  assert.deepEqual([caution.detail.start.time, caution.detail.end.time], ['07:54', '08:39']);
  assert.ok(!ids(timetableRows(today, 'jafari', [])).includes('sunrisePause'));
  assert.ok(!ids(timetableRows(friday, 'shafii', [])).includes('noonPause'));
});

test('puts Sunrise before the caution when both start in the same minute', () => {
  const rows = timetableRows(on('2026-12-10', { ...profile, method: 'mwl' }).days[1], 'hanafi', []);
  const sunriseIndex = rows.findIndex(row => row.id === 'sunrise');
  assert.equal(rows[sunriseIndex + 1].id, 'sunrisePause');
  assert.equal(rows[sunriseIndex + 1].at, rows[sunriseIndex].at);
  assert.ok(rows[sunriseIndex].order < rows[sunriseIndex + 1].order);
});

test('places pinned extras in time order and keeps unavailable and out-of-season items out of the table', () => {
  const pins = ['witr', 'tarawih', 'tahajjud', 'ghufayla', 'imsak', 'duha'];
  const rows = timetableRows(today, 'hanafi', pins);
  assert.deepEqual(ids(rows), [
    'imsak', 'fajr', 'sunrise', 'sunrisePause', 'duha', 'noonPause', 'dhuhr', 'asr', 'sunsetPause',
    'maghrib', 'isha', 'witr', 'tahajjud',
  ]);
  assert.equal(rows.find(row => row.id === 'imsak').kind, 'marker');
  const witr = rows.find(row => row.id === 'witr');
  assert.equal(witr.relative, 'afterIsha');
  assert.equal(witr.time, undefined);
  assert.equal(witr.until, friday.entries[0].at);
  const ramadan = timetableRows(on('2027-02-07').days[1], 'hanafi', pins);
  assert.deepEqual(ids(ramadan).slice(-4), ['isha', 'tarawih', 'witr', 'tahajjud']);
});

test('dims a passed row while keeping the current prayer and in-progress windows readable', () => {
  const rows = timetableRows(today, 'hanafi', ['duha']);
  const [fajr, sunrise, sunriseCaution, duha, noon] = rows;
  const asr = rows.find(row => row.id === 'asr');
  assert.equal(rowPassed(fajr, sunrise.at, null), true);
  assert.equal(rowPassed(sunriseCaution, sunriseCaution.at, null), false);
  assert.equal(rowPassed(sunriseCaution, sunriseCaution.until, null), true);
  assert.equal(rowPassed(asr, asr.at + 1, asr), false);
  assert.equal(rowPassed(asr, asr.at + 1, null), true);
  assert.equal(rowPassed(duha, duha.at, null), false);
  assert.equal(rowPassed(duha, duha.until, null), true);
  assert.equal(rowPassed(noon, noon.at, null), false);
  assert.equal(rowPassed(noon, noon.until, null), true);
});

test('offers English guides for the selected school and inherits shared references', () => {
  const guide = (id, tradition) => extraEntries(today, tradition, true).find(item => item.id === id).guide;
  assert.match(guide('witr', 'hanafi'), /hanafi-fiqh/);
  assert.match(guide('witr', 'shafii'), /shafii-fiqh/);
  assert.match(guide('witr', 'maliki'), /maliki-fiqh/);
  assert.match(guide('midnight', 'jafari'), /sistani\.org\/english\//);
  assert.equal(guide('tarawih', 'hanafi'), guide('tarawih', 'shafii'));
  assert.match(guide('tarawih', 'hanafi'), /dar-alifta\.org\/en\//);
  assert.match(restrictionsFor(today, 'hanbali')[0].guide, /islamqa\.info\/en\//);
  assert.match(restrictionsFor(today, 'hanafi')[0].guide, /hanafi-fiqh/);
});
