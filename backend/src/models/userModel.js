import { query, execute } from '../config/database.js';

export async function findById(id) {
  const rows = await query('SELECT * FROM users WHERE id = :id LIMIT 1', { id });
  return rows[0] || null;
}

export async function findByFirebaseUid(firebaseUid) {
  const rows = await query(
    'SELECT * FROM users WHERE firebase_uid = :uid LIMIT 1',
    { uid: firebaseUid }
  );
  return rows[0] || null;
}

export async function createUser(data) {
  const sql = `
    INSERT INTO users (firebase_uid, email, phone, display_name, photo_url)
    VALUES (:firebase_uid, :email, :phone, :display_name, :photo_url)
  `;
  const res = await execute(sql, {
    firebase_uid: data.firebase_uid,
    email: data.email || null,
    phone: data.phone || null,
    display_name: data.display_name || 'Partner',
    photo_url: data.photo_url || null,
  });
  if (res.insertId) return findById(res.insertId);
  return findByFirebaseUid(data.firebase_uid);
}

export async function upsertPresence(firebaseUid, isOnline) {
  await query(
    `UPDATE users SET is_online = :on, last_seen_at = NOW(3) WHERE firebase_uid = :uid`,
    { on: isOnline ? 1 : 0, uid: firebaseUid }
  );
}

export async function updateSalary(userId, salary) {
  await query(`UPDATE users SET salary_monthly = :s WHERE id = :id`, {
    s: salary,
    id: userId,
  });
}
