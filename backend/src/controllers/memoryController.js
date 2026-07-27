import multer from 'multer';
import * as memoryModel from '../models/memoryModel.js';
import * as storageService from '../services/firebaseStorageService.js';
import { requireCoupleSpace } from '../utils/coupleContext.js';

const upload = multer({ storage: multer.memoryStorage(), limits: { fileSize: 8 * 1024 * 1024 } });

export const uploadMiddleware = upload.single('photo');

export async function list(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const memories = await memoryModel.listMemories(couple.id);
    res.json({ success: true, memories });
  } catch (e) {
    next(e);
  }
}

export async function create(req, res, next) {
  try {
    const { userId, couple } = await requireCoupleSpace(req);
    let photo_urls = [];
    if (req.file) {
      const up = await storageService.uploadMemoryPhoto(
        req.file.buffer,
        req.file.mimetype,
        couple.id
      );
      photo_urls = [up.url];
    }
    if (req.body.photo_urls) {
      try {
        const extra = JSON.parse(req.body.photo_urls);
        if (Array.isArray(extra)) photo_urls = photo_urls.concat(extra);
      } catch {
        /* ignore */
      }
    }
    const memory = await memoryModel.createMemory(couple.id, userId, {
      title: req.body.title,
      body: req.body.body,
      latitude: req.body.latitude ? Number(req.body.latitude) : null,
      longitude: req.body.longitude ? Number(req.body.longitude) : null,
      place_name: req.body.place_name,
      photo_urls: photo_urls.length ? photo_urls : null,
      memory_at: req.body.memory_at,
      story_meta: req.body.story_meta ? JSON.parse(req.body.story_meta) : null,
    });
    res.status(201).json({ success: true, memory });
  } catch (e) {
    next(e);
  }
}
