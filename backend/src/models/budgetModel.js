import { query } from '../config/database.js';

export async function getBudget(coupleId) {
  const rows = await query('SELECT * FROM budgets WHERE couple_id = :id LIMIT 1', { id: coupleId });
  return rows[0] || null;
}

export async function upsertBudget(coupleId, data) {
  const existing = await getBudget(coupleId);
  if (!existing) {
    await query(
      `INSERT INTO budgets (couple_id, monthly_shared_budget, savings_goal_name, savings_goal_target, savings_current, currency)
       VALUES (:cid, :mb, :gn, :gt, :sc, :cur)`,
      {
        cid: coupleId,
        mb: data.monthly_shared_budget ?? 0,
        gn: data.savings_goal_name ?? null,
        gt: data.savings_goal_target ?? null,
        sc: data.savings_current ?? 0,
        cur: data.currency || 'USD',
      }
    );
  } else {
    await query(
      `UPDATE budgets SET
        monthly_shared_budget = COALESCE(:mb, monthly_shared_budget),
        savings_goal_name = COALESCE(:gn, savings_goal_name),
        savings_goal_target = COALESCE(:gt, savings_goal_target),
        savings_current = COALESCE(:sc, savings_current),
        currency = COALESCE(:cur, currency),
        updated_at = NOW(3)
       WHERE couple_id = :cid`,
      {
        cid: coupleId,
        mb: data.monthly_shared_budget ?? null,
        gn: data.savings_goal_name ?? null,
        gt: data.savings_goal_target ?? null,
        sc: data.savings_current ?? null,
        cur: data.currency ?? null,
      }
    );
  }
  return getBudget(coupleId);
}

export async function listExpenses(coupleId, { from, to, limit = 100 } = {}) {
  let sql = 'SELECT * FROM expenses WHERE couple_id = :cid';
  const params = { cid: coupleId, limit };
  if (from) {
    sql += ' AND spent_at >= :from';
    params.from = from;
  }
  if (to) {
    sql += ' AND spent_at <= :to';
    params.to = to;
  }
  sql += ' ORDER BY spent_at DESC, id DESC LIMIT :limit';
  return query(sql, params);
}

export async function addExpense(coupleId, userId, { category, amount, note, spent_at }) {
  await query(
    `INSERT INTO expenses (couple_id, user_id, category, amount, note, spent_at)
     VALUES (:cid, :uid, :cat, :amt, :note, :sd)`,
    {
      cid: coupleId,
      uid: userId,
      cat: category,
      amt: amount,
      note: note || null,
      sd: spent_at || new Date().toISOString().slice(0, 10),
    }
  );
  const rows = await query(
    'SELECT * FROM expenses WHERE couple_id = :cid ORDER BY id DESC LIMIT 1',
    { cid: coupleId }
  );
  return rows[0];
}
