import { query } from '../config/database.js';

export async function listMemories(coupleId, limit = 50) {
  return query(
    `SELECT * FROM memories WHERE couple_id = :cid ORDER BY memory_at DESC LIMIT :lim`,
    { cid: coupleId, lim: limit }
  );
}

export async function createMemory(coupleId, userId, data) {
  await query(
    `INSERT INTO memories (couple_id, created_by, title, body, latitude, longitude, place_name, photo_urls, memory_at, story_meta)
     VALUES (:cid, :uid, :title, :body, :lat, :lng, :pn, :photos, :mat, :meta)`,
    {
      cid: coupleId,
      uid: userId,
      title: data.title,
      body: data.body || null,
      lat: data.latitude ?? null,
      lng: data.longitude ?? null,
      pn: data.place_name || null,
      photos: data.photo_urls ?? null,
      mat: data.memory_at || new Date(),
      meta: data.story_meta ?? null,
    }
  );
  const rows = await query(
    'SELECT * FROM memories WHERE couple_id = :cid ORDER BY id DESC LIMIT 1',
    { cid: coupleId }
  );
  return rows[0];
}
