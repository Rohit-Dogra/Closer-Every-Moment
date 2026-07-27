import * as tmdbService from '../services/tmdbService.js';
import * as justwatchService from '../services/justwatchService.js';
import * as geminiService from '../services/geminiService.js';
import * as movieModel from '../models/movieModel.js';
import { requireCouple, requireCoupleSpace } from '../utils/coupleContext.js';

export async function upcoming(req, res, next) {
  try {
    const data = await tmdbService.upcomingMovies(Number(req.query.page || 1));
    res.json({ success: true, ...data });
  } catch (e) {
    next(e);
  }
}

export async function availability(req, res, next) {
  try {
    const title = req.query.title;
    const jw = await justwatchService.searchTitle(title);
    res.json({ success: true, justwatch: jw });
  } catch (e) {
    next(e);
  }
}

export async function aiPick(req, res, next) {
  try {
    await requireCoupleSpace(req);
    const { mood, time_of_day, prefs_a, prefs_b } = req.body;
    const disc = await tmdbService.upcomingMovies(1);
    const candidates = (disc.results || [])
      .slice(0, 12)
      .map((m) => `${m.title} (${m.release_date || 'TBA'})`)
      .join('; ');
    const text = await geminiService.movieMatchScore({
      mood,
      timeOfDay: time_of_day,
      prefsA: prefs_a || 'varied',
      prefsB: prefs_b || 'varied',
      candidates,
    });
    res.json({ success: true, suggestion: text, tmdb_sample: (disc.results || []).slice(0, 5) });
  } catch (e) {
    next(e);
  }
}

export async function syncSession(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const row = await movieModel.upsertSession(couple.id, req.body);
    res.json({ success: true, session: row });
  } catch (e) {
    next(e);
  }
}

export async function getSyncSession(req, res, next) {
  try {
    const { couple } = await requireCoupleSpace(req);
    const rows = await movieModel.listMovies(couple.id);
    const session = rows[0] || null;
    res.json({ success: true, session });
  } catch (e) {
    next(e);
  }
}
