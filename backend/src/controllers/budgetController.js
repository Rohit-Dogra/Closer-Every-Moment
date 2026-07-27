import * as budgetModel from '../models/budgetModel.js';
import * as geminiService from '../services/geminiService.js';
import { requireCoupleSpace } from '../utils/coupleContext.js';

export async function getBudget(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const budget = await budgetModel.getBudget(couple.id);
    res.json({ success: true, budget });
  } catch (e) {
    next(e);
  }
}

export async function putBudget(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const budget = await budgetModel.upsertBudget(couple.id, req.body);
    res.json({ success: true, budget });
  } catch (e) {
    next(e);
  }
}

export async function listExpenses(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const expenses = await budgetModel.listExpenses(couple.id, {
      from: req.query.from,
      to: req.query.to,
      limit: Number(req.query.limit || 100),
    });
    res.json({ success: true, expenses });
  } catch (e) {
    next(e);
  }
}

export async function postExpense(req, res, next) {
  try {
    const { userId, couple } = await requireCoupleSpace(req);
    const exp = await budgetModel.addExpense(couple.id, userId, req.body);
    res.status(201).json({ success: true, expense: exp });
  } catch (e) {
    next(e);
  }
}

export async function aiSummary(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const budget = await budgetModel.getBudget(couple.id);
    const expenses = await budgetModel.listExpenses(couple.id, { limit: 40 });
    const text = await geminiService.coupleBudgetSummary(
      expenses,
      budget?.monthly_shared_budget,
      { name: budget?.savings_goal_name, target: budget?.savings_goal_target }
    );
    res.json({ success: true, summary: text, budget, sample_expenses: expenses.slice(0, 5) });
  } catch (e) {
    next(e);
  }
}
