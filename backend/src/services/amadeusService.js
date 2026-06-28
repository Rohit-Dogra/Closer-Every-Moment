import axios from 'axios';
import { logger } from '../config/logger.js';

let cachedToken = null;
let tokenExpiry = 0;

async function getToken() {
  const id = process.env.AMADEUS_API_KEY;
  const secret = process.env.AMADEUS_API_SECRET;
  if (!id || !secret) return null;
  if (cachedToken && Date.now() < tokenExpiry - 5000) return cachedToken;
  const { data } = await axios.post(
    'https://test.api.amadeus.com/v1/security/oauth2/token',
    new URLSearchParams({
      grant_type: 'client_credentials',
      client_id: id,
      client_secret: secret,
    }),
    { headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, timeout: 15000 }
  );
  cachedToken = data.access_token;
  tokenExpiry = Date.now() + (data.expires_in || 1800) * 1000;
  return cachedToken;
}

export async function flightOffersSummary(origin, destination, departureDate) {
  const t = await getToken();
  if (!t) return { stub: true, message: 'Set AMADEUS_API_KEY and AMADEUS_API_SECRET' };
  try {
    const { data } = await axios.get('https://test.api.amadeus.com/v2/shopping/flight-offers', {
      headers: { Authorization: `Bearer ${t}` },
      params: {
        originLocationCode: origin,
        destinationLocationCode: destination,
        departureDate,
        adults: 2,
        max: 5,
      },
      timeout: 25000,
    });
    return data;
  } catch (e) {
    logger.warn('Amadeus flights error', { message: e.message });
    return { data: [], error: e.message };
  }
}

export async function hotelOffersSummary(cityCode, checkIn, checkOut) {
  const t = await getToken();
  if (!t) return { stub: true, message: 'Set AMADEUS credentials' };
  try {
    const { data } = await axios.get('https://test.api.amadeus.com/v3/shopping/hotel-offers', {
      headers: { Authorization: `Bearer ${t}` },
      params: { cityCode, checkInDate: checkIn, checkOutDate: checkOut, adults: 2 },
      timeout: 25000,
    });
    return data;
  } catch (e) {
    logger.warn('Amadeus hotels error', { message: e.message });
    return { data: [], error: e.message };
  }
}
