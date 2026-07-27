import * as coupleModel from '../models/coupleModel.js';
import * as userModel from '../models/userModel.js';
import { HttpError } from '../middleware/errorHandler.js';

export async function requireCouple(req) {
  const base = await requireCoupleSpace(req);
  const couple = base.couple;
  if (!couple.partner_two_user_id) {
    throw new HttpError(400, 'Partner not connected yet');
  }
  return base;
}

/** User has a couple row (solo or linked) — enough for budget, memories, sync. */
export async function requireCoupleSpace(req) {
  const uid = req.user?.firebaseUid;
  if (!uid) throw new HttpError(401, 'Unauthorized');
  let dbId = req.user.dbUserId;
  if (!dbId) {
    const u = await userModel.findByFirebaseUid(uid);
    if (!u) throw new HttpError(400, 'Register user first via POST /api/auth/register');
    dbId = u.id;
    req.user.dbUserId = dbId;
  }
  let couple = await coupleModel.findCoupleForUser(dbId);
  if (!couple) {
    couple = await coupleModel.createCouple(dbId);
  }
  return { userId: dbId, couple };
}
