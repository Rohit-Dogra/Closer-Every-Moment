import * as tripModel from '../models/tripModel.js';
import * as placesService from '../services/placesService.js';
import * as amadeusService from '../services/amadeusService.js';
import * as weatherService from '../services/weatherService.js';
import * as geminiService from '../services/geminiService.js';
import { requireCouple } from '../utils/coupleContext.js';

export async function plan(req, res, next) {
  try {
    const { couple } = await requireCouple(req);
    const { city, start_date, end_date, budget, origin_airport, dest_airport } = req.body;
    const places = await placesService.romanticPlacesNearCity(city);
    const weather = await weatherService.forecastByCity(city, 5);
    let amadeus = {};
    if (origin_airport && dest_airport) {
      amadeus.flights = await amadeusService.flightOffersSummary(
        origin_airport,
        dest_airport,
        start_date
      );
    }
    if (dest_airport) {
      amadeus.hotels = await amadeusService.hotelOffersSummary(dest_airport, start_date, end_date);
    }
    const placesSnippet = JSON.stringify((places.results || []).slice(0, 6));
    const weatherSnippet = JSON.stringify(weather.list?.slice(0, 4) || []);
    const itineraryText = await geminiService.tripItinerary({
      city,
      dates: `${start_date} – ${end_date}`,
      budget,
      placesSnippet,
      weatherSnippet,
    });
    const trip = await tripModel.createTrip(couple.id, {
      city,
      start_date,
      end_date,
      budget_amount: budget,
      itinerary_json: { markdown: itineraryText },
      places_json: places,
      weather_json: weather,
      amadeus_json: amadeus,
    });
    res.status(201).json({
      success: true,
      trip,
      places,
      weather,
      amadeus,
      itinerary_markdown: itineraryText,
    });
  } catch (e) {
    next(e);
  }
}

export async function listTrips(req, res, next) {
  try {
    const { couple } = await requireCouple(req);
    const trips = await tripModel.listTrips(couple.id);
    res.json({ success: true, trips });
  } catch (e) {
    next(e);
  }
}
