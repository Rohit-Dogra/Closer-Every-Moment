import { Router } from 'express';
import * as ch from '../controllers/chatController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.get('/', ch.list);
r.post('/', ch.send);

export default r;
