/**
 * Run SQL migration file against MySQL (requires mysql client CLI).
 * Usage: npm run migrate
 * Or import 001_schema.sql manually.
 */
import { readFileSync } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';
import mysql from 'mysql2/promise';
import 'dotenv/config';

const __dirname = dirname(fileURLToPath(import.meta.url));
const sqlPath = join(__dirname, '../migrations/001_schema.sql');

async function main() {
  const conn = await mysql.createConnection({
    host: process.env.MYSQL_HOST || 'localhost',
    port: Number(process.env.MYSQL_PORT || 3306),
    user: process.env.MYSQL_USER || 'root',
    password: process.env.MYSQL_PASSWORD || '',
    multipleStatements: true,
  });
  const sql = readFileSync(sqlPath, 'utf8');
  await conn.query(sql);
  await conn.end();
  console.log('Migration applied:', sqlPath);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
