import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { activeRestriction, displayTimetableRows, extraEntries, mosqueCountdownRows, mosqueRows, restrictionsFor, rowPassed, timetableRows } from '../Extras.js';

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
  const hanafi = extraEntries(today, 'hanafi');
  const jafari = extraEntries(today, 'jafari');
  assert.equal(hanafi.find(item => item.id === 'witr').hint, 'witrHanafi');
  assert.ok(ids(jafari).includes('jafariWitr'));
  assert.ok(ids(jafari).includes('ghufayla'));
  assert.ok(!ids(jafari).includes('duha') && !ids(jafari).includes('tarawih'));
});

test('calculates overnight markers up to the following local Fajr', () => {
  assert.equal(today.extras.midnight.time, '23:00');
  assert.equal(today.extras.lastThird.time, '01:24');
  assert.ok(today.extras.lastThird.at < friday.entries[0].at);
  assert.ok(!ids(extraEntries(today, 'hanafi')).includes('tarawih'));
});

test('shows each school’s Ramadan prayers automatically and keeps Sunni Muftiyat dates out of the Ja’fari estimate', () => {
  for (const [date, sunni, jafari] of [
    ['2026-02-16', false, false], ['2026-02-17', false, true], ['2026-02-18', true, true],
    ['2026-03-19', false, false], ['2027-02-06', false, false], ['2027-02-07', true, true],
    ['2027-03-08', false, false],
  ]) {
    const day = on(date).days[1];
    assert.equal(ids(extraEntries(day, 'hanafi')).includes('tarawih'), sunni, date);
    assert.equal(ids(extraEntries(day, 'jafari')).includes('ramadanNafila'), jafari, date);
  }
});

test('confirmed local dates override the first and last Ramadan night for both timetables', () => {
  const override = { ...profile, ramadanStart: '2026-02-20', ramadanEid: '2026-03-22' };
  for (const [date, inRamadan] of [
    ['2026-02-18', false], ['2026-02-19', true], ['2026-03-20', true],
    ['2026-03-21', false], ['2027-02-07', true],
  ]) {
    assert.deepEqual(on(date, override).days[1].extras.ramadan,
      { sunni: inRamadan, jafari: inRamadan }, date);
  }
});

test('a confirmed Eid updates the last night even while the first fast field is empty', () => {
  const override = { ...profile, ramadanEid: '2026-03-21' };
  assert.equal(on('2026-03-19', override).days[1].extras.ramadan.sunni, true);
  assert.equal(on('2026-03-20', override).days[1].extras.ramadan.sunni, false);
});

test('places Jumu’ah next to Dhuhr on Friday without creating a countdown for an unset clock', () => {
  assert.deepEqual(mosqueRows(today, 'hanafi'), []);
  const blank = timetableRows(friday, 'hanafi', []);
  const noonIndex = blank.findIndex(row => row.id === 'dhuhr');
  assert.equal(blank[noonIndex + 1].id, 'jummah');
  assert.equal(blank[noonIndex + 1].kind, 'mosque');
  assert.equal(blank[noonIndex + 1].at, null);
  assert.equal(blank[noonIndex + 1].time, null);
  const asr = blank.find(row => row.id === 'asr').at;
  assert.equal(rowPassed(blank[noonIndex + 1], asr - 1), false);
  assert.equal(rowPassed(blank[noonIndex + 1], asr), true);

  const configured = on('2026-12-11', { ...profile, mosqueJummah: '13:10' }).days[1];
  const jummah = mosqueRows(configured, 'hanafi')[0];
  assert.equal(jummah.time, '13:10');
  assert.equal(jummah.at, Date.parse('2026-12-11T13:10:00+05:00'));
  assert.equal(rowPassed(jummah, jummah.at - 1), false);
  assert.equal(rowPassed(jummah, jummah.at), true);
  assert.ok(ids(timetableRows(configured, 'hanafi', [])).includes('dhuhr'));
});

test('shows an actual mosque Tarawih once and offers an Isha reference for unconfigured Sunni Tarawih', () => {
  const date = '2027-02-07';
  const configured = on(date, { ...profile, mosqueTarawih: '21:15' }).days[1];
  const tarawih = mosqueRows(configured, 'hanafi').find(row => row.id === 'tarawih');
  assert.equal(tarawih.time, '21:15');
  assert.equal(tarawih.kind, 'mosque');
  assert.equal(mosqueCountdownRows(configured, 'hanafi').find(row => row.id === 'tarawih').reference, undefined);
  assert.equal(timetableRows(configured, 'hanafi', ['tarawih']).filter(row => row.id === 'tarawih').length, 1);
  assert.equal(timetableRows(configured, 'hanafi', []).filter(row => row.id === 'tarawih').length, 1);
  assert.ok(extraEntries(configured, 'hanafi').find(item => item.id === 'tarawih').mosque);
  assert.ok(!ids(mosqueCountdownRows(configured, 'jafari')).includes('tarawih'));

  const unconfigured = on(date).days[1];
  const isha = unconfigured.entries.find(entry => entry.id === 'isha');
  assert.ok(!ids(mosqueRows(unconfigured, 'hanafi')).includes('tarawih'));
  const reference = mosqueCountdownRows(unconfigured, 'hanafi').find(row => row.id === 'tarawih');
  assert.equal(reference.at, isha.at);
  assert.equal(reference.relative, 'afterIsha');
  assert.equal(reference.reference, 'isha');
  assert.ok(!ids(mosqueCountdownRows(today, 'hanafi')).includes('tarawih'));
  const invalid = on(date, { ...profile, mosqueTarawih: '15:15' }).days[1];
  assert.ok(!ids(mosqueCountdownRows(invalid, 'hanafi')).includes('tarawih'));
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

test('hides only the timetable caution rows when the display preference is off', () => {
  const day = on('2026-12-11', { ...profile, mosqueJummah: '13:00' }).days[1];
  const pins = ['duha'];
  const original = timetableRows(day, 'hanafi', pins);
  assert.ok(original.some(row => row.kind === 'caution'));
  assert.ok(original.some(row => row.kind === 'extra' && row.id === 'duha'));
  assert.ok(original.some(row => row.kind === 'mosque'));
  assert.deepEqual(displayTimetableRows(day, 'hanafi', pins), original);
  assert.deepEqual(displayTimetableRows(day, 'hanafi', pins, false),
    original.filter(row => row.kind !== 'caution'));
  assert.deepEqual(timetableRows(day, 'hanafi', pins), original);
});
