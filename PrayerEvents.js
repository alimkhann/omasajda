function startsFrom(days, rowsForDay) {
  const events = [];
  for (const day of days) {
    for (const row of rowsForDay(day)) {
      if (Number.isFinite(row.at) && (!row.relative || row.kind === 'mosque')) {
        const kind = row.kind === 'mosque' ? 'extra' : row.kind;
        events.push({ id: row.id, at: row.at, kind, time: row.time || row.detail?.start?.time });
      }
    }
  }
  return events.sort((first, second) => first.at - second.at);
}

function recentStarts(events, previous, now) {
  if (!Number.isFinite(previous) || now <= previous) return [];
  const cutoff = Math.max(previous, now - 75_000);
  return events.filter(event => event.at > cutoff && event.at <= now);
}

function mosqueUrgency(milliseconds) {
  if (milliseconds <= 15 * 60_000) return 'urgent';
  if (milliseconds <= 30 * 60_000) return 'soon';
  return 'normal';
}

if (typeof module !== 'undefined') module.exports = { startsFrom, recentStarts, mosqueUrgency };
