import { Router } from 'express';
import * as loc from '../controllers/locationController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.post('/snapshot', loc.snapshot);

export default r;
