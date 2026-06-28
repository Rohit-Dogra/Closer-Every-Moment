import { Router } from 'express';
import * as auth from '../controllers/authController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();

r.post('/register', requireAuth, auth.register);
r.get('/me', requireAuth, auth.me);
r.patch('/presence', requireAuth, auth.updatePresence);
r.patch('/salary', requireAuth, auth.updateSalary);

export default r;
