import { Router } from 'express';
import * as ai from '../controllers/aiController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.post('/mood', ai.mood);
r.post('/shayari', ai.shayari);
r.post('/sorry', ai.sorry);
r.post('/tips', ai.tips);

export default r;
