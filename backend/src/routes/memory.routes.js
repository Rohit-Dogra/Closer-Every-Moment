import { Router } from 'express';
import * as mem from '../controllers/memoryController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.get('/', mem.list);
r.post('/', mem.uploadMiddleware, mem.create);

export default r;
