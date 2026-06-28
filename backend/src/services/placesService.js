import axios from 'axios';
import { logger } from '../config/logger.js';

const key = () => process.env.GOOGLE_PLACES_API_KEY || '';

export async function romanticPlacesNearCity(city, { type = 'tourist_attraction' } = {}) {
  const k = key();
  if (!k) {
    return {
      results: [
        { name: 'Configure GOOGLE_PLACES_API_KEY', formatted_address: city, rating: null },
      ],
      stub: true,
    };
  }
  try {
    const find = await axios.get('https://maps.googleapis.com/maps/api/place/textsearch/json', {
      params: {
        query: `romantic ${type} in ${city}`,
        key: k,
      },
      timeout: 20000,
    });
    return find.data;
  } catch (e) {
    logger.warn('Places textsearch error', { message: e.message });
    return { results: [], error: e.message };
  }
}

export async function nearbyRomantic(lat, lng, radiusM = 5000) {
  const k = key();
  if (!k) return { results: [], stub: true };
  try {
    const { data } = await axios.get('https://maps.googleapis.com/maps/api/place/nearbysearch/json', {
      params: {
        location: `${lat},${lng}`,
        radius: radiusM,
        type: 'park',
        keyword: 'romantic sunset view',
        key: k,
      },
      timeout: 20000,
    });
    return data;
  } catch (e) {
    logger.warn('Places nearby error', { message: e.message });
    return { results: [], error: e.message };
  }
}
