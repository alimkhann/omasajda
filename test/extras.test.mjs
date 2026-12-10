import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { activeRestriction, extraEntries, restrictionsFor } from '../Extras.js';

const script = fileURLToPath(new URL('../schedule.mjs', import.meta.url));
const profile = {
  name: 'Ekibastuz', latitude: 51.729778, longitude: 75.326583,
  timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi',
};
function on(date) {
  return JSON.parse(execFileSync(process.execPath, [script, JSON.stringify(profile), date + 'T12:00:00+05:00']));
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
