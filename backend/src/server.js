import 'dotenv/config';
import app from './app.js';
import { logger } from './config/logger.js';
import { getPool, getDriver } from './config/database.js';

const port = Number(process.env.PORT || 4000);

const pool = getPool();
const ping =
  getDriver() === 'postgres'
    ? pool.query('SELECT 1').then(() => logger.info('PostgreSQL connection OK'))
    : pool
        .getConnection()
        .then((c) => {
          c.release();
          logger.info('MySQL connection OK');
        });

ping.catch((e) => {
  logger.warn('Database ping failed – server still starting', { message: e.message });
});

app.listen(port, '0.0.0.0', () => {
  logger.info(`Couple Companion API listening on :${port}`);
});
