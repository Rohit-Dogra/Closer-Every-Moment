import { query } from '../config/database.js';

export async function listTrips(coupleId) {
  return query(`SELECT * FROM trips WHERE couple_id = :cid ORDER BY start_date DESC`, { cid: coupleId });
}

export async function createTrip(coupleId, data) {
  await query(
    `INSERT INTO trips (couple_id, city, country_code, start_date, end_date, budget_amount, itinerary_json, places_json, weather_json, amadeus_json)
     VALUES (:cid, :city, :cc, :sd, :ed, :bud, :it, :pl, :wx, :am)`,
    {
      cid: coupleId,
      city: data.city,
      cc: data.country_code || null,
      sd: data.start_date,
      ed: data.end_date,
      bud: data.budget_amount ?? null,
      it: data.itinerary_json ?? null,
      pl: data.places_json ?? null,
      wx: data.weather_json ?? null,
      am: data.amadeus_json ?? null,
    }
  );
  const rows = await query(
    'SELECT * FROM trips WHERE couple_id = :cid ORDER BY id DESC LIMIT 1',
    { cid: coupleId }
  );
  return rows[0];
}

export async function getTrip(id, coupleId) {
  const rows = await query(
    'SELECT * FROM trips WHERE id = :id AND couple_id = :cid LIMIT 1',
    { id, cid: coupleId }
  );
  return rows[0] || null;
}
