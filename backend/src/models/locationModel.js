import { query } from '../config/database.js';

export async function recordLocation({
  coupleId,
  userId,
  latitude,
  longitude,
  accuracyM,
  placeType = 'live',
  safeModeUntil = null,
}) {
  await query(
    `INSERT INTO locations (couple_id, user_id, latitude, longitude, accuracy_m, place_type, safe_mode_until, recorded_at)
     VALUES (:cid, :uid, :lat, :lng, :acc, :pt, :sm, NOW())`,
    {
      cid: coupleId,
      uid: userId,
      lat: latitude,
      lng: longitude,
      acc: accuracyM ?? null,
      pt: placeType,
      sm: safeModeUntil,
    }
  );
}

export async function upsertLiveState({
  coupleId,
  userId,
  latitude,
  longitude,
  sharing,
  speedKmh,
  batteryPct,
  placeLabel,
  atPlaceSince,
}) {
  await query(
    `INSERT INTO live_location_state (
       couple_id, user_id, latitude, longitude, sharing, speed_kmh, battery_pct, place_label, at_place_since, updated_at
     ) VALUES (:cid, :uid, :lat, :lng, :sharing, :speed, :bat, :place, :since, NOW())
     ON CONFLICT (couple_id, user_id) DO UPDATE SET
       latitude = EXCLUDED.latitude,
       longitude = EXCLUDED.longitude,
       sharing = EXCLUDED.sharing,
       speed_kmh = EXCLUDED.speed_kmh,
       battery_pct = EXCLUDED.battery_pct,
       place_label = EXCLUDED.place_label,
       at_place_since = EXCLUDED.at_place_since,
       updated_at = NOW()`,
    {
      cid: coupleId,
      uid: userId,
      lat: latitude,
      lng: longitude,
      sharing: Boolean(sharing),
      speed: speedKmh ?? null,
      bat: batteryPct ?? null,
      place: placeLabel ?? null,
      since: atPlaceSince ?? null,
    }
  );
}

export async function getLiveState(coupleId, userId) {
  const rows = await query(
    `SELECT * FROM live_location_state WHERE couple_id = :cid AND user_id = :uid LIMIT 1`,
    { cid: coupleId, uid: userId }
  );
  return rows[0] ?? null;
}

export async function getLiveStatesForCouple(coupleId) {
  return query(
    `SELECT l.*, u.display_name, u.firebase_uid, u.photo_url
     FROM live_location_state l
     JOIN users u ON u.id = l.user_id
     WHERE l.couple_id = :cid`,
    { cid: coupleId }
  );
}
