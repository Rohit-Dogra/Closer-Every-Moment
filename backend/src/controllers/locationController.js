import * as locationModel from '../models/locationModel.js';
import { requireCouple } from '../utils/coupleContext.js';

/** Persists a snapshot row; primary real-time path is Firestore from the mobile app. */
export async function snapshot(req, res, next) {
  try {
    const { userId, couple } = await requireCouple(req);
    const { latitude, longitude, accuracy_m, place_type, safe_mode_until } = req.body;
    await locationModel.recordLocation({
      coupleId: couple.id,
      userId,
      latitude,
      longitude,
      accuracyM: accuracy_m,
      placeType: place_type || 'live',
      safeModeUntil: safe_mode_until || null,
    });
    res.status(201).json({ success: true });
  } catch (e) {
    next(e);
  }
}
