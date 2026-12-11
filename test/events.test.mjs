import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { startsFrom, recentStarts, mosqueUrgency } from '../PrayerEvents.js';

test('collects dated table events and skips prayers whose start depends on another prayer', () => {
  const noonCaution = { id: 'noonPause', at: 130_000, kind: 'caution' };
  const imsak = { id: 'imsak', at: 120_000, kind: 'marker' };
  const fajr = { id: 'fajr', at: 125_000, kind: 'prayer', time: '05:30' };
  const witr = { id: 'witr', at: 250_000, kind: 'extra', relative: 'afterIsha' };
  assert.deepEqual(startsFrom([[noonCaution, witr], [imsak, fajr]], day => day)
    .map(entry => entry.id), ['imsak', 'fajr', 'noonPause']);
});

test('cues fresh starts once per tick and drops the backlog after a long gap', () => {
  const starts = [100_000, 180_000, 210_000].map(at => ({ at }));
  assert.deepEqual(recentStarts(starts, 0, 200_000), [starts[1]]);
  assert.deepEqual(recentStarts(starts, 180_000, 210_000), [starts[2]]);
  assert.deepEqual(recentStarts(starts, NaN, 210_000), []);
  assert.deepEqual(recentStarts(starts, 220_000, 210_000), []);
});

test('only announced mosque times create start events', () => {
  const unscheduledFriday = { id: 'jummah', kind: 'mosque', at: null };
  const scheduledFriday = { id: 'jummah', kind: 'mosque', at: 100_000, time: '13:00' };
  assert.deepEqual(startsFrom([[unscheduledFriday], [scheduledFriday]], day => day),
    [{ id: 'jummah', at: 100_000, time: '13:00', kind: 'extra' }]);
});

test('mosque warnings change at exactly thirty and fifteen minutes', () => {
  assert.equal(mosqueUrgency(30 * 60_000 + 1), 'normal');
  assert.equal(mosqueUrgency(30 * 60_000), 'soon');
  assert.equal(mosqueUrgency(15 * 60_000 + 1), 'soon');
  assert.equal(mosqueUrgency(15 * 60_000), 'urgent');
});
