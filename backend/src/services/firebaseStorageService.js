import admin from 'firebase-admin';
import { randomUUID } from 'crypto';
import { logger } from '../config/logger.js';

function bucketName() {
  return process.env.FIREBASE_STORAGE_BUCKET || '';
}

/**
 * Upload buffer to Firebase Storage (requires initialized Admin SDK).
 * Returns public or signed URL depending on bucket rules.
 */
export async function uploadMemoryPhoto(buffer, mimeType, coupleId) {
  const b = bucketName();
  if (!b || !admin.apps.length) {
    const b64 = buffer.toString('base64');
    const mime = mimeType || 'image/jpeg';
    return {
      url: `data:${mime};base64,${b64}`,
      stub: true,
    };
  }
  try {
    const bucket = admin.storage().bucket(b);
    const path = `couples/${coupleId}/memories/${randomUUID()}`;
    const file = bucket.file(path);
    await file.save(buffer, {
      metadata: { contentType: mimeType || 'image/jpeg' },
    });
    await file.makePublic().catch(() => {});
    const publicUrl = `https://storage.googleapis.com/${b}/${path}`;
    return { url: publicUrl, path };
  } catch (e) {
    logger.error('Storage upload failed', { message: e.message });
    throw e;
  }
}
