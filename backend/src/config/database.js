import mysql from 'mysql2/promise';
import pg from 'pg';
import { logger } from './logger.js';

const { Pool: PgPool } = pg;

let pool = null;
let driver = null;

/** Full Postgres URI: DATABASE_URL, or built from Supabase env vars. */
export function resolveDatabaseUrl() {
  const direct = process.env.DATABASE_URL?.trim();
  if (direct) return direct;

  const ref = process.env.SUPABASE_PROJECT_REF?.trim();
  const password = process.env.SUPABASE_DB_PASSWORD?.trim();
  if (!ref || !password) return null;

  const enc = encodeURIComponent(password);
  const region = process.env.SUPABASE_POOLER_REGION?.trim();
  const onRender = process.env.RENDER === 'true' || process.env.RENDER === '1';

  // Render (and many clouds) cannot reach Supabase direct host (IPv6). Use pooler.
  const usePooler = Boolean(region) || onRender || process.env.SUPABASE_USE_POOLER === '1';

  if (usePooler) {
    if (!region) {
      logger.error(
        'On Render set SUPABASE_POOLER_REGION (Supabase → Project Settings → Database → Connection string, e.g. ap-south-1) ' +
          'or paste the full Transaction pooler URI as DATABASE_URL'
      );
      return null;
    }
    return `postgresql://postgres.${ref}:${enc}@aws-0-${region}.pooler.supabase.com:6543/postgres`;
  }

  return `postgresql://postgres:${enc}@db.${ref}.supabase.co:5432/postgres`;
}

function usePostgres() {
  return Boolean(resolveDatabaseUrl());
}

function namedToPg(sql, params) {
  const order = [];
  const pgSql = sql.replace(/:(\w+)/g, (_, name) => {
    order.push(name);
    return `$${order.length}`;
  });
  const values = order.map((n) => params[n]);
  return { sql: pgSql, values };
}

export function getDriver() {
  if (!driver) {
    driver = usePostgres() ? 'postgres' : 'mysql';
  }
  return driver;
}

export function getPool() {
  if (!pool) {
    if (usePostgres()) {
      pool = new PgPool({
        connectionString: resolveDatabaseUrl(),
        ssl: process.env.DATABASE_SSL === '0' ? false : { rejectUnauthorized: false },
        max: 10,
      });
      logger.info('PostgreSQL pool initialized (Supabase / DATABASE_URL)');
    } else {
      pool = mysql.createPool({
        host: process.env.MYSQL_HOST || 'localhost',
        port: Number(process.env.MYSQL_PORT || 3306),
        user: process.env.MYSQL_USER || 'root',
        password: process.env.MYSQL_PASSWORD || '',
        database: process.env.MYSQL_DATABASE || 'couple_companion',
        waitForConnections: true,
        connectionLimit: 10,
        namedPlaceholders: true,
      });
      logger.info('MySQL pool initialized');
    }
  }
  return pool;
}

export async function query(sql, params = {}) {
  const p = getPool();
  if (getDriver() === 'postgres') {
    const { sql: pgSql, values } = namedToPg(sql, params);
    const result = await p.query(pgSql, values);
    return result.rows;
  }
  const [rows] = await p.execute(sql, params);
  return rows;
}

/** INSERT/UPDATE/DELETE – MySQL: ResultSetHeader; Postgres: { insertId, affectedRows } */
export async function execute(sql, params = {}) {
  const p = getPool();
  if (getDriver() === 'postgres') {
    let { sql: pgSql, values } = namedToPg(sql, params);
    const isInsert = /^\s*INSERT/i.test(pgSql) && !/RETURNING/i.test(pgSql);
    if (isInsert) {
      pgSql = `${pgSql.trim().replace(/;\s*$/, '')} RETURNING id`;
    }
    const result = await p.query(pgSql, values);
    return {
      insertId: isInsert ? result.rows[0]?.id : undefined,
      affectedRows: result.rowCount,
    };
  }
  const [result] = await p.execute(sql, params);
  return result;
}
