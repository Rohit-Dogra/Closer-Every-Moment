import 'dotenv/config';
import app from './app.js';
import { logger } from './config/logger.js';
import { getPool } from './config/database.js';

const port = Number(process.env.PORT || 4000);

getPool()
  .getConnection()
  .then((c) => {
    c.release();
    logger.info('MySQL connection OK');
  })
  .catch((e) => {
    logger.warn('MySQL ping failed – server still starting', { message: e.message });
  });

app.listen(port, () => {
  logger.info(`Couple Companion API listening on :${port}`);
});
