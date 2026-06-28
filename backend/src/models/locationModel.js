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
     VALUES (:cid, :uid, :lat, :lng, :acc, :pt, :sm, NOW(3))`,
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
