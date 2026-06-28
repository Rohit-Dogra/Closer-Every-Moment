import admin from 'firebase-admin';
import { logger } from '../config/logger.js';
import { HttpError } from './errorHandler.js';
import * as userModel from '../models/userModel.js';

let firebaseReady = false;

function initFirebase() {
  if (firebaseReady) return;
  const json = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (json) {
    try {
      const cred = JSON.parse(json);
      admin.initializeApp({ credential: admin.credential.cert(cred) });
      firebaseReady = true;
      logger.info('Firebase Admin initialized');
    } catch (e) {
      logger.warn('Firebase Admin not initialized: invalid FIREBASE_SERVICE_ACCOUNT_JSON');
    }
  } else {
    logger.warn('FIREBASE_SERVICE_ACCOUNT_JSON missing – using dev bypass when DEV_AUTH_BYPASS=1');
  }
}

/**
 * Verifies Firebase ID token unless DEV_AUTH_BYPASS=1 (local only).
 * Attaches req.user = { firebaseUid, dbUserId?, email? }
 */
export async function requireAuth(req, res, next) {
  initFirebase();
  const bypass = process.env.DEV_AUTH_BYPASS === '1';
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;

  if (bypass && !token) {
    const uid = req.headers['x-dev-firebase-uid'] || 'dev_firebase_user_1';
    req.user = { firebaseUid: uid, email: 'dev@example.com' };
    const row = await userModel.findByFirebaseUid(uid);
    if (row) req.user.dbUserId = row.id;
    return next();
  }

  if (!token) {
    return next(new HttpError(401, 'Missing bearer token'));
  }

  if (!firebaseReady) {
    return next(new HttpError(503, 'Auth service unavailable'));
  }

  try {
    const decoded = await admin.auth().verifyIdToken(token);
    req.user = {
      firebaseUid: decoded.uid,
      email: decoded.email || null,
      phone: decoded.phone_number || null,
    };
    const row = await userModel.findByFirebaseUid(decoded.uid);
    if (row) req.user.dbUserId = row.id;
    return next();
  } catch (e) {
    logger.warn('Token verify failed', { message: e.message });
    return next(new HttpError(401, 'Invalid token'));
  }
}

export async function optionalAuth(req, res, next) {
  if (!req.headers.authorization) {
    req.user = null;
    return next();
  }
  return requireAuth(req, res, next);
}
