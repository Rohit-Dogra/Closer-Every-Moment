import { logger } from '../config/logger.js';

export function errorHandler(err, req, res, next) {
  logger.error(err.message, { stack: err.stack, path: req.path });
  const status = err.status || err.statusCode || 500;
  const message = err.expose ? err.message : 'Internal server error';
  res.status(status).json({
    success: false,
    error: message,
    ...(process.env.NODE_ENV === 'development' && { detail: err.message }),
  });
}

export class HttpError extends Error {
  constructor(status, message, expose = true) {
    super(message);
    this.status = status;
    this.expose = expose;
  }
}
