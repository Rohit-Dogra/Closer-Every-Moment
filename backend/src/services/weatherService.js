import axios from 'axios';
import { logger } from '../config/logger.js';

const key = () => process.env.OPENWEATHER_API_KEY || '';

export async function forecastByCity(city, days = 5) {
  const k = key();
  if (!k) return { list: [], stub: true, message: 'Set OPENWEATHER_API_KEY' };
  try {
    const geo = await axios.get('https://api.openweathermap.org/geo/1.0/direct', {
      params: { q: city, limit: 1, appid: k },
      timeout: 15000,
    });
    const loc = geo.data?.[0];
    if (!loc) return { list: [], error: 'City not found' };
    const { data } = await axios.get('https://api.openweathermap.org/data/2.5/forecast', {
      params: { lat: loc.lat, lon: loc.lon, appid: k, units: 'metric' },
      timeout: 20000,
    });
    return { ...data, city_name: loc.name, country: loc.country };
  } catch (e) {
    logger.warn('OpenWeather error', { message: e.message });
    return { list: [], error: e.message };
  }
}
