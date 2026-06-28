import { Router } from 'express';
import * as b from '../controllers/budgetController.js';
import { requireAuth } from '../middleware/authMiddleware.js';

const r = Router();
r.use(requireAuth);

r.get('/', b.getBudget);
r.put('/', b.putBudget);
r.get('/expenses', b.listExpenses);
r.post('/expenses', b.postExpense);
r.get('/ai-summary', b.aiSummary);

export default r;
