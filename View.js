const jafariPairs = { dhuhr: 'asr', asr: 'dhuhr', maghrib: 'isha', isha: 'maghrib' };

function windowEnd(prayer, day, tomorrow, jafari) {
  if (jafari) {
    if (prayer === 'fajr') return day.extras?.sunrise?.at ?? day.entries.find(entry => entry.id === 'sunrise')?.at;
    if (prayer === 'dhuhr' || prayer === 'asr') return day.sunsetAt;
    return day.extras?.midnight?.at;
  }
  const endId = { fajr: 'sunrise', dhuhr: 'asr', maghrib: 'isha' }[prayer];
  if (prayer === 'asr') return day.sunsetAt;
  if (prayer === 'isha') return tomorrow && tomorrow.entries.find(entry => entry.id === 'fajr')?.at;
  return day.entries.find(entry => entry.id === endId)?.at;
}

function viewAt(schedule, now, extrasByDay = [], mosqueByDay = []) {
  const result = {
    today: null, tomorrow: null, current: null, currentCompanions: [], next: null, nextCompanions: [], barNext: null,
    nextMosque: null,
  };
  if (!schedule || now < schedule.days[0].startsAt) return result;

  const index = schedule.days.findIndex(day => day.startsAt > now);
  if (index < 1) return result;
  result.today = schedule.days[index - 1];
  result.tomorrow = schedule.days[index];
  const jafari = schedule.profile?.tradition === 'jafari';

  function considerNext(entry) {
    if (!Number.isFinite(entry.at) || entry.at <= now) return;
    if (!result.next || entry.at < result.next.entry.at) {
      result.next = { entry, tomorrow: entry.at >= result.tomorrow.startsAt };
      result.nextCompanions = [];
    } else if (entry.kind === 'extra' && entry.at === result.next.entry.at) {
      result.nextCompanions.push(entry);
    }
  }

  for (let i = 0; i <= index; i++) {
    const day = schedule.days[i];
    for (const entry of day.entries) {
      if (entry.id === 'sunrise' || entry.at === null) continue;
      if (entry.at > now) {
        considerNext(entry);
      } else {
        const end = windowEnd(entry.id, day, schedule.days[i + 1], jafari);
        if (Number.isFinite(end) && now < end && (!result.current || entry.at > result.current.at)) {
          result.current = entry;
          const companion = jafari && day.entries.find(other => other.id === jafariPairs[entry.id] &&
            Number.isFinite(other.at));
          result.currentCompanions = companion ? [companion] : [];
        }
      }
    }
  }
  for (let i = 0; i <= index; i++) {
    for (const entry of extrasByDay[i] || []) {
      if (entry.kind === 'extra') considerNext(entry);
    }
    for (const entry of mosqueByDay[i] || []) {
      const remaining = entry.at - now;
      if (Number.isFinite(entry.at) && remaining > 0 && remaining <= 90 * 60_000 &&
          (!result.nextMosque || entry.at < result.nextMosque.entry.at)) {
        result.nextMosque = { entry, tomorrow: entry.at >= result.tomorrow.startsAt };
        if (entry.reference) result.nextMosque.reference = entry.reference;
      }
    }
  }
  if (result.next && (!result.current || result.next.entry.at - now < 30 * 60_000)) {
    result.barNext = result.next.entry;
  }
  return result;
}

function clockLabel(time, mode, am, pm) {
  if (!time || mode !== '12h') return time || '';
  const hour = Number(time.slice(0, 2));
  const period = hour < 12 ? am : pm;
  return (hour % 12 || 12) + time.slice(2) + (period ? ' ' + period : '');
}

function clockRange(start, end, mode, am, pm) {
  const samePeriod = (Number(start.slice(0, 2)) < 12) === (Number(end.slice(0, 2)) < 12);
  return [
    clockLabel(start, mode, samePeriod ? '' : am, samePeriod ? '' : pm),
    clockLabel(end, mode, am, pm),
  ];
}

function savedCity(raw) {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return {};
  if (!raw.name || typeof raw.autoLocation === 'boolean') return raw;
  return Object.assign({ timeZone: 'Asia/Almaty', method: 'muftiyat', asr: 'hanafi' }, raw);
}

function locationProfile(raw, countryCode) {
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
    method: countryCode === 'KZ' ? 'muftiyat' : 'mwl',
    asr: countryCode === 'KZ' ? 'hanafi' : 'standard',
  };
}

function parseResponse(text, maxSize) {
  if (!text || text.length > maxSize) return null;
  try {
    return JSON.parse(text);
  } catch (error) {
    return null;
  }
}

function networkProfile(text) {
  const raw = parseResponse(text, 4096);
  return raw ? locationProfile(raw, raw.country) : null;
}

function cityResults(text) {
  const raw = parseResponse(text, 24576);
  if (!raw || raw.error || (raw.results !== undefined && !Array.isArray(raw.results))) return null;
  const results = [];
  for (const city of (raw.results || []).slice(0, 6)) {
    const profile = locationProfile(city, city && city.country_code);
    if (!profile) continue;
    const region = [city.admin1, city.country]
      .filter(part => typeof part === 'string' && part.trim() && part !== profile.name)
      .map(part => part.trim().slice(0, 64));
    results.push({ profile, label: [profile.name, ...new Set(region)].join(', ') });
  }
  return results;
}

if (typeof module !== 'undefined') module.exports = { viewAt, clockLabel, clockRange, networkProfile, cityResults, savedCity };
