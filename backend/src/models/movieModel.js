import { query } from '../config/database.js';

export async function listMovies(coupleId) {
  return query(`SELECT * FROM movies WHERE couple_id = :cid ORDER BY id DESC`, { cid: coupleId });
}

export async function upsertSession(coupleId, data) {
  const rows = await query(`SELECT * FROM movies WHERE couple_id = :cid ORDER BY id DESC LIMIT 1`, {
    cid: coupleId,
  });
  if (rows.length) {
    await query(
      `UPDATE movies SET
        tmdb_id = :tid, title = :title, poster_path = :pp, mood_tag = :mood,
        synced_state = :st, sync_position_sec = :pos, last_event_at = NOW(3)
       WHERE id = :id`,
      {
        id: rows[0].id,
        tid: data.tmdb_id,
        title: data.title,
        pp: data.poster_path || null,
        mood: data.mood_tag || null,
        st: data.synced_state || 'idle',
        pos: data.sync_position_sec ?? 0,
      }
    );
    const u = await query('SELECT * FROM movies WHERE id = :id', { id: rows[0].id });
    return u[0];
  }
  await query(
    `INSERT INTO movies (couple_id, tmdb_id, title, poster_path, mood_tag, synced_state, sync_position_sec, last_event_at)
     VALUES (:cid, :tid, :title, :pp, :mood, :st, :pos, NOW(3))`,
    {
      cid: coupleId,
      tid: data.tmdb_id,
      title: data.title,
      pp: data.poster_path || null,
      mood: data.mood_tag || null,
      st: data.synced_state || 'idle',
      pos: data.sync_position_sec ?? 0,
    }
  );
  const ins = await query(
    'SELECT * FROM movies WHERE couple_id = :cid ORDER BY id DESC LIMIT 1',
    { cid: coupleId }
  );
  return ins[0];
}
