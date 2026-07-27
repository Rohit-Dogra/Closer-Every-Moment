import { Router } from 'express';
import * as m from '../controllers/movieController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();

r.get('/upcoming', requireAuth, m.upcoming);
r.get('/availability', requireAuth, m.availability);
r.post('/ai-pick', requireAuth, m.aiPick);
r.get('/sync', requireAuth, m.getSyncSession);
r.post('/sync', requireAuth, m.syncSession);

export default r;
