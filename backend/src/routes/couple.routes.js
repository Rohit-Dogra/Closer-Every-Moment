import { Router } from 'express';
import * as c from '../controllers/coupleController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.post('/create', c.createOrGet);
r.get('/me', c.createOrGet);
r.post('/join', c.join);
r.get('/status', c.status);

export default r;
