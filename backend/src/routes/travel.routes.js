import { Router } from 'express';
import * as t from '../controllers/travelController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.post('/plan', t.plan);
r.get('/trips', t.listTrips);

export default r;
