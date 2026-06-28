import axios from 'axios';
import { logger } from '../config/logger.js';

const base = 'https://api.themoviedb.org/3';

function key() {
  return process.env.TMDB_API_KEY || '';
}

export async function upcomingMovies(page = 1) {
  const k = key();
  if (!k) return { results: [], stub: true };
  try {
    const { data } = await axios.get(`${base}/movie/upcoming`, {
      params: { api_key: k, page, language: 'en-US' },
      timeout: 20000,
    });
    return data;
  } catch (e) {
    logger.warn('TMDB upcoming error', { message: e.message });
    return { results: [], error: e.message };
  }
}

export async function discoverByGenres(genreIds, page = 1) {
  const k = key();
  if (!k) return { results: [], stub: true };
  const { data } = await axios.get(`${base}/discover/movie`, {
    params: {
      api_key: k,
      with_genres: genreIds.join(','),
      sort_by: 'popularity.desc',
      page,
    },
    timeout: 20000,
  });
  return data;
}

export async function movieDetail(tmdbId) {
  const k = key();
  if (!k) return null;
  const { data } = await axios.get(`${base}/movie/${tmdbId}`, {
    params: { api_key: k },
    timeout: 15000,
  });
  return data;
}
