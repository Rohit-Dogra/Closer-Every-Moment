import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import { errorHandler } from './middleware/errorHandler.js';

import authRoutes from './routes/auth.routes.js';
import coupleRoutes from './routes/couple.routes.js';
import budgetRoutes from './routes/budget.routes.js';
import travelRoutes from './routes/travel.routes.js';
import movieRoutes from './routes/movie.routes.js';
import memoryRoutes from './routes/memory.routes.js';
import aiRoutes from './routes/ai.routes.js';
import locationRoutes from './routes/location.routes.js';
import chatRoutes from './routes/chat.routes.js';

const app = express();

app.use(helmet());
app.use(cors({ origin: true, credentials: true }));
app.use(morgan('dev'));
app.use(express.json({ limit: '2mb' }));

app.get('/', (req, res) => {
  res.json({
    ok: true,
    service: 'couple-companion-api',
    message: 'CoupleSync API is running. Use /health and /api/* from the mobile app.',
    health: '/health',
  });
});

app.get('/health', (req, res) => res.json({ ok: true, service: 'couple-companion-api' }));

app.use('/api/auth', authRoutes);
app.use('/api/couple', coupleRoutes);
app.use('/api/budget', budgetRoutes);
app.use('/api/travel', travelRoutes);
app.use('/api/movies', movieRoutes);
app.use('/api/memories', memoryRoutes);
app.use('/api/ai', aiRoutes);
app.use('/api/location', locationRoutes);
app.use('/api/chat', chatRoutes);

app.use(errorHandler);

export default app;
