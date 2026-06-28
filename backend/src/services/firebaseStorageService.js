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
    return {
      url: `https://placehold.co/800x600?text=Memory+${coupleId}`,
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
