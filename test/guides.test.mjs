import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { activeRestriction, extraEntries, supportedTraditions } from '../Extras.js';
import { dailyPrayerIds, guideFor, guideIndex } from '../Guides.js';

const instant = { at: 1, time: '06:00' };
const day = {
  extras: {
    sunrise: instant, sunriseClear: { at: 2, time: '06:05' },
    noonStart: { at: 3, time: '12:00' }, noonEnd: { at: 4, time: '12:05' },
    sunsetStart: { at: 5, time: '18:00' }, sunset: { at: 6, time: '18:05' },
    midnight: instant, imsak: instant, ramadan: true,
  },
};

test('the daily guide keeps the five obligatory prayers and their usual rak’ah counts', () => {
  assert.deepEqual(dailyPrayerIds(), ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']);
  for (const school of supportedTraditions()) {
    assert.deepEqual(dailyPrayerIds().map(id => guideFor(id, school).rakats), [2, 4, 4, 3, 4]);
  }
});

test('every prayer and marker offered by a school has an offline guide and sources', () => {
  for (const school of supportedTraditions()) {
    const extras = extraEntries(day, school).map(entry => entry.id);
    const cautions = [1, 3, 5].map(at => activeRestriction({ days: [day] }, at, school)?.id).filter(Boolean);
    for (const id of [...extras, ...cautions, 'sunrise']) {
      const guide = guideFor(id, school);
      assert.ok(guide?.meaning && guide.practice, school + ' ' + id);
      assert.ok(guide.references.length > 0, school + ' ' + id);
      assert.ok(guide.references.every(reference => reference.url.startsWith('https://')));
    }
  }
});

test('the Witr and caution guides keep distinct school rules', () => {
  assert.match(guideFor('witr', 'hanafi').practice, /one prayer.*before bowing/);
  assert.match(guideFor('witr', 'maliki').practice, /one rak'ah of Witr on its own/);
  assert.match(guideFor('witr', 'shafii').practice, /second half of Ramadan/);
  assert.match(guideFor('witr', 'hanbali').practice, /after rising from the bow/);
  assert.match(guideFor('jafariWitr', 'jafari').practice, /one rak'ah/);
  assert.match(guideFor('tarawih', 'hanafi').practice, /after Isha and before Witr/);
  assert.match(guideFor('ramadanNafila', 'jafari').practice, /on your own/);
  assert.equal(guideFor('tarawih', 'jafari'), null);
  assert.equal(guideFor('noonPause', 'maliki'), null);
  assert.equal(guideFor('layl', 'common'), null);
  assert.equal(guideFor('__proto__', 'common'), null);
  assert.equal(guideFor('duha', 'stored-unknown').tradition, 'common');
});

test('the daily guides cite separate before-and-after guidance for each school', () => {
  for (const school of supportedTraditions()) {
    for (const id of dailyPrayerIds()) {
      const guide = guideFor(id, school);
      assert.ok(guide.dailyCompanions.includes("rak'ah"), school + ' ' + id);
      assert.ok(guide.references.length >= 2, school + ' ' + id);
    }
  }
  assert.match(guideFor('dhuhr', 'hanafi').dailyCompanions, /four confirmed.*before Dhuhr.*two confirmed.*after Dhuhr/);
  assert.match(guideFor('fajr', 'maliki').dailyCompanions, /raghiba/);
  assert.match(guideFor('isha', 'maliki').dailyCompanions, /Shaf'.*Witr/);
  assert.match(guideFor('asr', 'shafii').dailyCompanions, /four.*unconfirmed Sunnah/);
  assert.match(guideFor('dhuhr', 'hanbali').dailyCompanions, /two confirmed.*before Dhuhr and two after/);
  assert.match(guideFor('dhuhr', 'jafari').dailyCompanions, /eight.*four pairs.*travel/);
  assert.match(guideFor('isha', 'jafari').dailyCompanions, /two seated.*raja'/);
  assert.equal(guideFor('witr', 'hanafi').dailyCompanions, undefined);
});

test('Jumu’ah is a separate two-rak’ah Friday guide with each school’s Dhuhr fallback', () => {
  assert.ok(!dailyPrayerIds().includes('jummah'));
  for (const school of supportedTraditions()) {
    const friday = guideFor('jummah', school);
    assert.equal(friday.rakats, 2);
    assert.equal(friday.daily, false);
    assert.match(friday.practice, /two rak'ahs behind the imam/);
    assert.match(friday.practice, /Dhuhr/);
  }
  assert.match(guideFor('jummah', 'hanafi').note, /Four rak'ahs before Jumu'ah and four after/);
  assert.match(guideFor('jummah', 'maliki').note, /sit and listen/);
  assert.match(guideFor('jummah', 'shafii').note, /greet the mosque/);
  assert.match(guideFor('jummah', 'hanbali').note, /greet the mosque/);
  assert.match(guideFor('jummah', 'jafari').meaning, /either a valid Jumu'ah or Dhuhr/);
  assert.match(guideFor('jummah', 'jafari').references[0].url, /sistani\.org/);
});

test('the guide index mirrors visible timetable order and moves hidden items to the library', () => {
  const ids = ['fajr', 'sunrise', 'sunrisePause', 'duha', 'dhuhr', 'jummah', 'asr', 'maghrib', 'isha', 'witr', 'midnight']
  const rows = ids.map(id => ({ id }));
  const index = guideIndex([...rows, { id: 'duha' }, { id: 'unknown' }], 'hanafi');
  assert.deepEqual(index[0], { key: 'indexTimetable', ids });
  assert.deepEqual(index.find(section => section.key === 'indexCautions').ids, ['noonPause', 'sunsetPause']);
  assert.deepEqual(index.find(section => section.key === 'indexMarkers').ids, ['imsak']);
  const all = index.flatMap(section => section.ids);
  assert.equal(new Set(all).size, all.length);
  assert.ok(index.find(section => section.key === 'indexOtherPrayers').ids.includes('tarawih'));

  const settingsChanged = guideIndex(rows.filter(row => !['duha', 'sunrisePause'].includes(row.id)), 'hanafi');
  assert.ok(!settingsChanged[0].ids.includes('sunrisePause'));
  assert.ok(settingsChanged.find(section => section.key === 'indexCautions').ids.includes('sunrisePause'));
  assert.ok(settingsChanged.find(section => section.key === 'indexOtherPrayers').ids.includes('duha'));
});

test('guide library has a no-location fallback and excludes inappropriate guides for the active school', () => {
  const withoutSchedule = guideIndex(null, 'jafari');
  assert.deepEqual(withoutSchedule[0], { key: 'indexDaily', ids: dailyPrayerIds() });
  assert.ok(!withoutSchedule.some(section => section.key === 'indexCautions'));
  const allJafari = withoutSchedule.flatMap(section => section.ids);
  assert.ok(allJafari.includes('ramadanNafila'));
  assert.ok(allJafari.includes('jafariWitr'));
  assert.ok(!allJafari.includes('tarawih') && !allJafari.includes('sunrisePause'));
  const maliciousOrStaleRows = [{ id: '__proto__' }, { id: 'tarawih' }, { id: 'sunsetPause' }, { id: 'layl' }];
  assert.deepEqual(guideIndex(maliciousOrStaleRows, 'jafari')[0].ids, ['layl']);
  assert.ok(!guideIndex([], 'maliki').flatMap(section => section.ids).includes('noonPause'));
});
