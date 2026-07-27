import { Router } from 'express';
import * as loc from '../controllers/locationController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.post('/snapshot', loc.snapshot);
r.put('/live', loc.updateLive);
r.get('/live', loc.getLive);

export default r;
