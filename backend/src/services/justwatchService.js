import axios from 'axios';
import { logger } from '../config/logger.js';

/**
 * Unofficial JustWatch GraphQL (public web API pattern).
 * Region can be set via JUSTWATCH_COUNTRY (e.g. US, IN).
 */
const JW_URL = 'https://apis.justwatch.com/content/graphql';

const OFFERS_QUERY = `
query GetUrlTitle($country: Country!, $id: ID!, $language: Language!) {
  urlTitle(country: $country, id: $id, language: $language) {
    id
    offers(country: $country, platform: WEB) {
      monetizationType
      presentationType
      standardWebURL
      package {
        id
        shortName
        clearName
      }
    }
  }
}
`;

export async function getOffersForTitle(jwId, country = process.env.JUSTWATCH_COUNTRY || 'US') {
  if (!jwId) return { offers: [], stub: true };
  try {
    const { data } = await axios.post(
      JW_URL,
      {
        operationName: 'GetUrlTitle',
        variables: { country, id: jwId, language: 'en' },
        query: OFFERS_QUERY,
      },
      {
        headers: { 'content-type': 'application/json' },
        timeout: 20000,
      }
    );
    return data?.data?.urlTitle || { offers: [] };
  } catch (e) {
    logger.warn('JustWatch offers error', { message: e.message });
    return { offers: [], error: e.message };
  }
}

/**
 * Search JustWatch by title (simplified – real integration may need locale-specific search).
 */
export async function searchTitle(title, country = process.env.JUSTWATCH_COUNTRY || 'US') {
  try {
    const { data } = await axios.get(
      `https://apis.justwatch.com/content/titles/${country}/popular`,
      {
        params: { body: JSON.stringify({ page_size: 5, query: title }) },
        timeout: 15000,
      }
    );
    return data;
  } catch (e) {
    logger.warn('JustWatch search error', { message: e.message });
    return { items: [], error: e.message };
  }
}
