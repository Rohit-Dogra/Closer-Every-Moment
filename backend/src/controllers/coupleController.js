import * as coupleModel from '../models/coupleModel.js';
import * as userModel from '../models/userModel.js';
import { HttpError } from '../middleware/errorHandler.js';

async function ensureDbUser(req) {
  let id = req.user.dbUserId;
  if (!id) {
    const u = await userModel.findByFirebaseUid(req.user.firebaseUid);
    if (!u) throw new HttpError(400, 'Register via POST /api/auth/register first');
    req.user.dbUserId = u.id;
    id = u.id;
  }
  return id;
}

export async function createOrGet(req, res, next) {
  try {
    const userId = await ensureDbUser(req);
    const existing = await coupleModel.findCoupleForUser(userId);
    if (existing) {
      const p1 = await userModel.findById(existing.partner_one_user_id);
      const p2 = existing.partner_two_user_id ? await userModel.findById(existing.partner_two_user_id) : null;
      return res.json({
        success: true,
        couple: existing,
        link_code: existing.link_code,
        qr_payload: JSON.stringify({ code: existing.link_code, v: 1 }),
        partners: { one: p1, two: p2 },
      });
    }
    const couple = await coupleModel.createCouple(userId);
    const p1new = await userModel.findById(userId);
    res.status(201).json({
      success: true,
      couple,
      link_code: couple.link_code,
      qr_payload: JSON.stringify({ code: couple.link_code, v: 1 }),
      partners: { one: p1new, two: null },
    });
  } catch (e) {
    next(e);
  }
}

export async function join(req, res, next) {
  try {
    const userId = await ensureDbUser(req);
    const code = (req.body.code || '').toString().trim().toUpperCase();
    if (!code) throw new HttpError(400, 'code required');
    const current = await coupleModel.findCoupleForUser(userId);
    if (current?.partner_two_user_id) {
      return res.json({ success: true, couple: current, message: 'Already in a couple' });
    }
    if (current?.partner_one_user_id === userId && !current?.partner_two_user_id) {
      throw new HttpError(400, 'You created the invite link—ask your partner to enter your code');
    }
    const joined = await coupleModel.joinByCode(code, userId);
    if (!joined) throw new HttpError(404, 'Invalid code or couple full');
    const p1 = await userModel.findById(joined.partner_one_user_id);
    const p2 = joined.partner_two_user_id ? await userModel.findById(joined.partner_two_user_id) : null;
    res.json({
      success: true,
      couple: joined,
      partners: { one: p1, two: p2 },
      message: 'Partner connected successfully',
    });
  } catch (e) {
    next(e);
  }
}

export async function status(req, res, next) {
  try {
    const userId = await ensureDbUser(req);
    const couple = await coupleModel.findCoupleForUser(userId);
    if (!couple) return res.json({ success: true, couple: null });
    const p1 = await userModel.findById(couple.partner_one_user_id);
    const p2 = couple.partner_two_user_id ? await userModel.findById(couple.partner_two_user_id) : null;
    res.json({
      success: true,
      couple,
      partners: { one: p1, two: p2 },
    });
  } catch (e) {
    next(e);
  }
}
