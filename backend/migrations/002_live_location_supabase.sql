-- Real-time location row per partner (API sync when Firestore is off)
CREATE TABLE IF NOT EXISTS live_location_state (
  couple_id       BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  user_id         BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  latitude        DECIMAL(10,7) NOT NULL DEFAULT 0,
  longitude       DECIMAL(10,7) NOT NULL DEFAULT 0,
  sharing         BOOLEAN NOT NULL DEFAULT FALSE,
  speed_kmh       REAL,
  battery_pct     SMALLINT CHECK (battery_pct IS NULL OR (battery_pct >= 0 AND battery_pct <= 100)),
  place_label     VARCHAR(64),
  at_place_since  TIMESTAMPTZ,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (couple_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_live_location_couple ON live_location_state (couple_id);
