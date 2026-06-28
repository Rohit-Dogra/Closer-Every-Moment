import * as coupleModel from '../models/coupleModel.js';
import * as userModel from '../models/userModel.js';
import { HttpError } from '../middleware/errorHandler.js';

export async function requireCouple(req) {
  const uid = req.user?.firebaseUid;
  if (!uid) throw new HttpError(401, 'Unauthorized');
  let dbId = req.user.dbUserId;
  if (!dbId) {
    const u = await userModel.findByFirebaseUid(uid);
    if (!u) throw new HttpError(400, 'Register user first via POST /api/auth/register');
    dbId = u.id;
    req.user.dbUserId = dbId;
  }
  const couple = await coupleModel.findCoupleForUser(dbId);
  if (!couple) throw new HttpError(400, 'No couple linked');
  if (!couple.partner_two_user_id) throw new HttpError(400, 'Partner not connected yet');
  return { userId: dbId, couple };
}
