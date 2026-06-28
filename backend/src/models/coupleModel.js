import { randomBytes } from 'crypto';
import { query, execute } from '../config/database.js';

function randomCode() {
  return randomBytes(4).toString('hex').toUpperCase().slice(0, 8);
}

export async function findCoupleForUser(userId) {
  const rows = await query(
    `SELECT c.* FROM couples c
     WHERE c.partner_one_user_id = :uid OR c.partner_two_user_id = :uid
     LIMIT 1`,
    { uid: userId }
  );
  return rows[0] || null;
}

export async function createCouple(partnerOneUserId) {
  let code = randomCode();
  for (let i = 0; i < 5; i++) {
    const exists = await query('SELECT id FROM couples WHERE link_code = :c LIMIT 1', { c: code });
    if (!exists.length) break;
    code = randomCode();
  }
  const ins = await execute(
    `INSERT INTO couples (link_code, partner_one_user_id) VALUES (:code, :p1)`,
    { code, p1: partnerOneUserId }
  );
  const rows = await query('SELECT * FROM couples WHERE id = :id LIMIT 1', { id: ins.insertId });
  return rows[0];
}

export async function joinByCode(code, userId) {
  const rows = await query(
    'SELECT * FROM couples WHERE link_code = :code AND partner_two_user_id IS NULL LIMIT 1',
    { code: code.toUpperCase() }
  );
  const c = rows[0];
  if (!c) return null;
  if (c.partner_one_user_id === userId) return c;
  await query(
    `UPDATE couples SET partner_two_user_id = :u, updated_at = NOW(3) WHERE id = :id`,
    { u: userId, id: c.id }
  );
  const updated = await query('SELECT * FROM couples WHERE id = :id', { id: c.id });
  return updated[0];
}
