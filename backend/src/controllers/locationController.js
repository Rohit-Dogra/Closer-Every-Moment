import * as locationModel from '../models/locationModel.js';
import * as userModel from '../models/userModel.js';
import { requireCoupleSpace } from '../utils/coupleContext.js';

function haversineKm(lat1, lon1, lat2, lon2) {
  const R = 6371;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLon = ((lon2 - lon1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((lat1 * Math.PI) / 180) * Math.cos((lat2 * Math.PI) / 180) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function mapLiveRow(row) {
  if (!row) return null;
  return {
    user_id: row.user_id,
    firebase_uid: row.firebase_uid,
    display_name: row.display_name,
    photo_url: row.photo_url,
    latitude: Number(row.latitude),
    longitude: Number(row.longitude),
    sharing: row.sharing === true || row.sharing === 1,
    speed_kmh: row.speed_kmh != null ? Number(row.speed_kmh) : null,
    battery_pct: row.battery_pct != null ? Number(row.battery_pct) : null,
    place_label: row.place_label,
    at_place_since: row.at_place_since,
    updated_at: row.updated_at,
  };
}

/** Persists a snapshot row; primary real-time path is Firestore from the mobile app. */
export async function snapshot(req, res, next) {
  try {
    const { userId, couple } = await requireCoupleSpace(req);
    const { latitude, longitude, accuracy_m, place_type, safe_mode_until } = req.body;
    await locationModel.recordLocation({
      coupleId: couple.id,
      userId,
      latitude,
      longitude,
      accuracyM: accuracy_m,
      placeType: place_type || 'live',
      safeModeUntil: safe_mode_until || null,
    });
    res.status(201).json({ success: true });
  } catch (e) {
    next(e);
  }
}

export async function updateLive(req, res, next) {
  try {
    const { userId, couple } = await requireCoupleSpace(req);
    const {
      latitude,
      longitude,
      sharing,
      speed_kmh,
      battery_pct,
      place_label,
      at_place_since,
    } = req.body;
    if (latitude == null || longitude == null) {
      return res.status(400).json({ error: 'latitude and longitude required' });
    }
    await locationModel.upsertLiveState({
      coupleId: couple.id,
      userId,
      latitude,
      longitude,
      sharing: sharing !== false,
      speedKmh: speed_kmh,
      batteryPct: battery_pct,
      placeLabel: place_label,
      atPlaceSince: at_place_since,
    });
    res.json({ success: true });
  } catch (e) {
    next(e);
  }
}

export async function getLive(req, res, next) {
  try {
    const { userId, couple } = await requireCoupleSpace(req);
    const rows = await locationModel.getLiveStatesForCouple(couple.id);
    const meRow = rows.find((r) => Number(r.user_id) === Number(userId));
    const partnerRow = rows.find((r) => Number(r.user_id) !== Number(userId));

    let partnerUser = null;
    if (couple.partner_two_user_id) {
      const partnerId =
        Number(couple.partner_one_user_id) === Number(userId)
          ? couple.partner_two_user_id
          : couple.partner_one_user_id;
      partnerUser = await userModel.findById(partnerId);
    }

    const me = mapLiveRow(meRow);
    let partner = mapLiveRow(partnerRow);
    if (!partner && partnerUser) {
      partner = {
        user_id: partnerUser.id,
        firebase_uid: partnerUser.firebase_uid,
        display_name: partnerUser.display_name,
        photo_url: partnerUser.photo_url,
        latitude: null,
        longitude: null,
        sharing: false,
        speed_kmh: null,
        battery_pct: null,
        place_label: null,
        at_place_since: null,
        updated_at: null,
      };
    }

    let distance_km = null;
    if (
      me?.sharing &&
      me.latitude != null &&
      partner?.sharing &&
      partner.latitude != null &&
      partner.longitude != null
    ) {
      distance_km = haversineKm(me.latitude, me.longitude, partner.latitude, partner.longitude);
    }

    res.json({
      success: true,
      me,
      partner,
      distance_km,
      couple_id: couple.id,
    });
  } catch (e) {
    next(e);
  }
}
