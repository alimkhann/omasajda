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

test('uses the explicit Qom convention for dawn and twilight while preserving a separate school setting', () => {
  const city = { name: 'London', latitude: 51.5, longitude: -0.12, timeZone: 'Europe/London' };
  const now = '2026-12-04T12:00:00Z';
  const schedule = scheduleAt(now, { ...city, method: 'jafari' });
  const sunni = scheduleAt(now, { ...city, tradition: 'shafii' });
  const local = schedule.days[1];
  assert.equal(schedule.profile.tradition, 'jafari');
  assert.equal(local.entries.find(entry => entry.id === 'asr').timingNote, 'jafariAfterDhuhr');
  assert.equal(local.entries.find(entry => entry.id === 'isha').timingNote, 'jafariAfterMaghrib');
  assert.ok(local.entries.find(entry => entry.id === 'maghrib').at > local.sunsetAt);
  assert.ok(local.entries[0].at > sunni.days[1].entries[0].at);
  assert.equal(scheduleAt(now, { ...city, method: 'isna', tradition: 'jafari' }).profile.method, 'isna');
  assert.throws(() => scheduleAt(now, { ...city, method: 'jafari', asr: 'hanafi' }), { status: 1 });
});

test('validates confirmed Ramadan dates as civil dates for a 29- or 30-day month', () => {
  const profile = { name: 'London', latitude: 51.5, longitude: -0.12, timeZone: 'Europe/London' };
  const validate = data => execFileSync(process.execPath, [script, JSON.stringify(data), '--validate'], {
    stdio: 'pipe',
  });
  assert.equal(validate({ ...profile, ramadanStart: '2027-02-08', ramadanEid: '2027-03-09' }).length, 0);
  assert.throws(() => validate({ ...profile, ramadanStart: '2027-02-29' }), { status: 1 });
  assert.throws(() => validate({ ...profile, ramadanStart: '2027-02-08', ramadanEid: '2027-03-08' }), { status: 1 });
});

test('validates fixed mosque times and explicitly provided minute offsets', () => {
  const profile = { name: 'London', latitude: 51.5, longitude: -0.12, timeZone: 'Europe/London' };
  const validate = data => execFileSync(process.execPath, [script, JSON.stringify(data), '--validate'], {
    stdio: 'pipe',
  });
  assert.equal(validate({ ...profile, mosqueJummah: '13:30', mosqueTarawih: '' }).length, 0);
  assert.throws(() => validate({ ...profile, mosqueJummah: '24:00' }), { status: 1 });
  assert.throws(() => validate({ ...profile, mosqueTarawih: '9:15' }), { status: 1 });
  assert.equal(validate({ ...profile, mosqueJummah: '+0', mosqueTarawih: '+180' }).length, 0);
  for (const invalid of ['+181', '-5', '+01', '+1.5', '+1 minute', '15']) {
    assert.throws(() => validate({ ...profile, mosqueJummah: invalid }), { status: 1 });
  }
  assert.throws(() => validate({ ...profile, mosqueTarawih: '+0' }), { status: 1 });
});

const newYork = {
  name: 'New York', latitude: 40.7128, longitude: -74.006,
  timeZone: 'America/New_York', method: 'isna', asr: 'standard',
};

test('reads Friday mosque times in the selected city and follows its daylight-saving offset', () => {
  const location = { ...newYork, mosqueJummah: '13:15' };
  for (const date of ['2026-03-06T13:15:00-05:00', '2026-03-13T13:15:00-04:00']) {
    const { days } = scheduleAt(date, location);
    assert.deepEqual(days[1].extras.jummah, { at: Date.parse(date), time: '13:15' });
    assert.equal(days[2].extras.jummah, null);
  }
});

test('accepts after-midnight mosque Tarawih, skips DST gaps, and uses the earlier fold', () => {
  const spring = { ...newYork, mosqueTarawih: '02:30' };
  const beforeGap = scheduleAt('2026-03-06T12:00:00-05:00', spring).days[1];
  assert.deepEqual(beforeGap.extras.tarawih, { at: Date.parse('2026-03-07T02:30:00-05:00'), time: '02:30' });
  const gap = scheduleAt('2026-03-07T12:00:00-05:00', spring).days[1];
  assert.equal(gap.extras.tarawih, null);

  const fold = scheduleAt('2026-10-31T12:00:00-04:00', {
    ...newYork, mosqueTarawih: '01:30', ramadanStart: '2026-10-10', ramadanEid: '2026-11-08',
  }).days[1];
  assert.deepEqual(fold.extras.tarawih, { at: Date.parse('2026-11-01T01:30:00-04:00'), time: '01:30' });
});

const observanceProfile = {
  name: 'Ekibastuz', latitude: 51.729778, longitude: 75.326583,
  timeZone: 'Asia/Almaty', method: 'muftiyat', tradition: 'hanafi',
};
const observanceAt = (date, changes = {}) => scheduleAt(date, { ...observanceProfile, ...changes })
  .localObservance.ramadan;

test('applies an announced Friday offset to Dhuhr without extending into Asr', () => {
  const when = '2026-12-04T12:00:00+05:00';
  const { days } = scheduleAt(when, { ...observanceProfile, mosqueJummah: '+30' });
  const dhuhr = days[1].entries.find(entry => entry.id === 'dhuhr');
  assert.deepEqual(days[1].extras.jummah, { at: dhuhr.at + 30 * 60_000, time: '12:24' });
  assert.equal(days[2].extras.jummah, null);
  assert.equal(scheduleAt(when, { ...observanceProfile, mosqueJummah: '+180' }).days[1].extras.jummah, null);
  assert.equal(scheduleAt(when, { ...observanceProfile, mosqueJummah: '+0' }).days[1].extras.jummah.at, dhuhr.at);
});

test('applies an announced Tarawih offset to Isha only during Sunni Ramadan nights', () => {
  const location = { ...observanceProfile, mosqueTarawih: '+15' };
  for (const date of ['2027-02-07', '2027-03-07']) {
    const today = scheduleAt(date + 'T20:00:00+05:00', location).days[1];
    assert.equal(today.extras.tarawih.at, today.entries.find(entry => entry.id === 'isha').at + 15 * 60_000);
  }
  for (const date of ['2027-02-06', '2027-03-08']) {
    assert.equal(scheduleAt(date + 'T20:00:00+05:00', location).days[1].extras.tarawih, undefined);
  }
  const differentSchool = { ...location, tradition: 'jafari' };
  assert.equal(scheduleAt('2027-02-11T20:00:00+05:00', differentSchool).days[1].extras.tarawih, undefined);
});

test('exposes current or next verified Muftiyat dates without creating manual overrides', () => {
  const next = observanceAt('2026-12-11T20:00:00+05:00');
  assert.equal(next.automatic.firstFast, '2027-02-08');
  assert.equal(next.automatic.eid, '2027-03-09');
  assert.equal(next.automatic.source, 'muftiyat');
  assert.match(next.automatic.sourceUrl, /^https:\/\/www\.muftyat\.kz\/.*48888/);
  assert.equal(next.observed, null);
  assert.deepEqual(observanceAt('2027-02-15T20:00:00+05:00'), next);
});

test('uses a labeled offline estimate for Ja’fari and years without a published calendar', () => {
  const jafari = observanceAt('2026-12-11T20:00:00+05:00', { tradition: 'jafari' });
  assert.equal(jafari.automatic.source, 'estimate');
  assert.equal(jafari.automatic.sourceUrl, '');
  const future = observanceAt('2027-04-01T20:00:00+05:00');
  assert.equal(future.automatic.source, 'estimate');
  assert.equal(future.automatic.sourceUrl, '');
  assert.match(future.automatic.firstFast, /^2028-/);
});

test('metadata reflects actual manually overridden nights and ignores old overrides', () => {
  const overrides = { ramadanStart: '2027-02-09', ramadanEid: '2027-03-10' };
  const local = { ...observanceProfile, ...overrides };
  const starting = scheduleAt('2027-02-08T20:00:00+05:00', local);
  const ending = scheduleAt('2027-03-09T20:00:00+05:00', local);
  assert.equal(starting.days[1].extras.ramadan.sunni, true);
  assert.equal(ending.days[1].extras.ramadan.sunni, false);
  assert.deepEqual(starting.localObservance.ramadan.observed, {
    firstFast: overrides.ramadanStart,
    eid: overrides.ramadanEid,
    manualBoundaries: 2,
  });
  const partial = observanceAt('2026-12-11T20:00:00+05:00', { ramadanEid: overrides.ramadanEid });
  assert.equal(partial.observed.manualBoundaries, 1);
  assert.equal(partial.observed.eid, overrides.ramadanEid);
  assert.equal(observanceAt('2027-04-01T20:00:00+05:00', overrides).observed, null);
});

test('automatic observance never invents mosque congregation times', () => {
  const fri = scheduleAt('2027-02-12T11:00:00+05:00', observanceProfile).days[1];
  assert.equal(fri.extras.ramadan.sunni, true);
  assert.equal(fri.extras.jummah, null);
  assert.equal(fri.extras.tarawih, undefined);
});
