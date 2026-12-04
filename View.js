function viewAt(schedule, now) {
  const result = { today: null, tomorrow: null, next: null };
  if (!schedule || now < schedule.days[0].startsAt) return result;

  const index = schedule.days.findIndex(day => day.startsAt > now);
  if (index < 1) return result;
  result.today = schedule.days[index - 1];
  result.tomorrow = schedule.days[index];

  for (const day of schedule.days.slice(0, index + 1)) {
    for (const entry of day.entries) {
      if (entry.id !== 'sunrise' && entry.at !== null && entry.at > now &&
          (!result.next || entry.at < result.next.entry.at)) {
        result.next = { entry, tomorrow: day.startsAt > result.today.startsAt };
      }
    }
  }
  return result;
}

function networkProfile(text) {
  if (!text || text.length > 4096) return null;
  try {
    const raw = JSON.parse(text);
    if (!raw || typeof raw.name !== 'string' || !raw.name.trim() || raw.name.length > 64 ||
        !Number.isFinite(raw.latitude) || Math.abs(raw.latitude) > 90 ||
        !Number.isFinite(raw.longitude) || Math.abs(raw.longitude) > 180 ||
        typeof raw.timezone !== 'string' || !/^[A-Za-z0-9_+\/-]{1,64}$/.test(raw.timezone)) {
      return null;
    }

    return {
      name: raw.name.trim(),
      latitude: raw.latitude,
      longitude: raw.longitude,
      timeZone: raw.timezone,
      method: raw.country === 'KZ' ? 'muftiyat' : 'mwl',
      asr: 'hanafi',
    };
  } catch (error) {
    return null;
  }
}

if (typeof module !== 'undefined') module.exports = { viewAt, networkProfile };
