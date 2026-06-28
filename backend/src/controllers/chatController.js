import { query } from '../config/database.js';
import { requireCouple } from '../utils/coupleContext.js';

export async function list(req, res, next) {
  try {
    const { couple } = await requireCouple(req);
    const rows = await query(
      `SELECT * FROM chats WHERE couple_id = :cid ORDER BY created_at DESC LIMIT 200`,
      { cid: couple.id }
    );
    res.json({ success: true, chats: rows.reverse() });
  } catch (e) {
    next(e);
  }
}

export async function send(req, res, next) {
  try {
    const { userId, couple } = await requireCouple(req);
    const { message } = req.body;
    if (!message?.trim()) return res.status(400).json({ success: false, error: 'message required' });
    await query(
      `INSERT INTO chats (couple_id, sender_id, message) VALUES (:cid, :uid, :msg)`,
      { cid: couple.id, uid: userId, msg: message.trim() }
    );
    const rows = await query(
      `SELECT * FROM chats WHERE couple_id = :cid ORDER BY id DESC LIMIT 1`,
      { cid: couple.id }
    );
    res.status(201).json({ success: true, chat: rows[0] });
  } catch (e) {
    next(e);
  }
}
