/**
 * Apply SQL migration (MySQL file or Supabase/Postgres when DATABASE_URL is set).
 * Usage: npm run migrate
 */
import { readFileSync } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';
import mysql from 'mysql2/promise';
import pg from 'pg';
import 'dotenv/config';
import { resolveDatabaseUrl } from '../src/config/database.js';

const __dirname = dirname(fileURLToPath(import.meta.url));

async function migratePostgres() {
  const url = resolveDatabaseUrl();
  if (!url) throw new Error('DATABASE_URL is required for Supabase/Postgres migrate');
  const client = new pg.Client({
    connectionString: url,
    ssl: process.env.DATABASE_SSL === '0' ? false : { rejectUnauthorized: false },
  });
  await client.connect();
  const schemaPath = join(__dirname, '../migrations/001_schema_supabase.sql');
  const seedPath = join(__dirname, '../seed/dummy_data_supabase.sql');
  await client.query(readFileSync(schemaPath, 'utf8'));
  console.log('Schema applied:', schemaPath);
  const livePath = join(__dirname, '../migrations/002_live_location_supabase.sql');
  await client.query(readFileSync(livePath, 'utf8'));
  console.log('Schema applied:', livePath);
  if (process.env.SEED_DUMMY_DATA !== '0') {
    await client.query(readFileSync(seedPath, 'utf8'));
    console.log('Seed applied:', seedPath);
  }
  await client.end();
}

async function migrateMysql() {
  const conn = await mysql.createConnection({
    host: process.env.MYSQL_HOST || 'localhost',
    port: Number(process.env.MYSQL_PORT || 3306),
    user: process.env.MYSQL_USER || 'root',
    password: process.env.MYSQL_PASSWORD || '',
    multipleStatements: true,
  });
  const sqlPath = join(__dirname, '../migrations/001_schema.sql');
  await conn.query(readFileSync(sqlPath, 'utf8'));
  await conn.end();
  console.log('Migration applied:', sqlPath);
}

async function main() {
  if (resolveDatabaseUrl()) {
    await migratePostgres();
  } else {
    await migrateMysql();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
