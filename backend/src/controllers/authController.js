import * as userModel from '../models/userModel.js';
import { HttpError } from '../middleware/errorHandler.js';

export async function register(req, res, next) {
  try {
    const uid = req.user.firebaseUid;
    const existing = await userModel.findByFirebaseUid(uid);
    if (existing) {
      return res.json({ success: true, user: existing, message: 'Already registered' });
    }
    const user = await userModel.createUser({
      firebase_uid: uid,
      email: req.body.email || req.user.email,
      phone: req.body.phone || req.user.phone,
      display_name: req.body.display_name || 'Partner',
      photo_url: req.body.photo_url || null,
    });
    res.status(201).json({ success: true, user });
  } catch (e) {
    next(e);
  }
}

export async function me(req, res, next) {
  try {
    const user = await userModel.findByFirebaseUid(req.user.firebaseUid);
    if (!user) throw new HttpError(404, 'User not found');
    res.json({ success: true, user });
  } catch (e) {
    next(e);
  }
}

export async function updatePresence(req, res, next) {
  try {
    const { is_online } = req.body;
    await userModel.upsertPresence(req.user.firebaseUid, Boolean(is_online));
    const user = await userModel.findByFirebaseUid(req.user.firebaseUid);
    res.json({ success: true, user });
  } catch (e) {
    next(e);
  }
}

export async function updateSalary(req, res, next) {
  try {
    const user = await userModel.findByFirebaseUid(req.user.firebaseUid);
    if (!user) throw new HttpError(404, 'User not found');
    await userModel.updateSalary(user.id, req.body.salary_monthly);
    const updated = await userModel.findByFirebaseUid(req.user.firebaseUid);
    res.json({ success: true, user: updated });
  } catch (e) {
    next(e);
  }
}
