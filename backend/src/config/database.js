import mysql from 'mysql2/promise';
import { logger } from './logger.js';

let pool = null;

export function getPool() {
  if (!pool) {
    pool = mysql.createPool({
      host: process.env.MYSQL_HOST || 'localhost',
      port: Number(process.env.MYSQL_PORT || 3306),
      user: process.env.MYSQL_USER || 'root',
      password: process.env.MYSQL_PASSWORD || 'rohitdogra@23',
      database: process.env.MYSQL_DATABASE || 'couple_companion',
      waitForConnections: true,
      connectionLimit: 10,
      namedPlaceholders: true,
    });
    logger.info('MySQL pool initialized');
  }
  return pool;
}

export async function query(sql, params = []) {
  const p = getPool();
  const [rows] = await p.execute(sql, params);
  return rows;
}

/** INSERT/UPDATE/DELETE – returns ResultSetHeader */
export async function execute(sql, params = []) {
  const p = getPool();
  const [result] = await p.execute(sql, params);
  return result;
}
