-- Couple Companion – PostgreSQL / Supabase
-- Supabase Dashboard → SQL Editor → New query → paste & Run

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE IF NOT EXISTS users (
  id              BIGSERIAL PRIMARY KEY,
  firebase_uid    VARCHAR(128) NOT NULL UNIQUE,
  email           VARCHAR(255) UNIQUE,
  phone           VARCHAR(32),
  display_name    VARCHAR(120) NOT NULL DEFAULT '',
  photo_url       VARCHAR(512),
  salary_monthly  DECIMAL(12,2),
  is_online       BOOLEAN NOT NULL DEFAULT FALSE,
  last_seen_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_phone ON users (phone);

CREATE TABLE IF NOT EXISTS couples (
  id                    BIGSERIAL PRIMARY KEY,
  link_code             CHAR(8) NOT NULL UNIQUE,
  partner_one_user_id   BIGINT NOT NULL UNIQUE REFERENCES users (id) ON DELETE CASCADE,
  partner_two_user_id   BIGINT UNIQUE REFERENCES users (id) ON DELETE SET NULL,
  relationship_started  DATE,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS locations (
  id              BIGSERIAL PRIMARY KEY,
  couple_id       BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  user_id         BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  latitude        DECIMAL(10,7) NOT NULL,
  longitude       DECIMAL(10,7) NOT NULL,
  accuracy_m      REAL,
  place_type      VARCHAR(16) NOT NULL DEFAULT 'live'
    CHECK (place_type IN ('live','home','work','visit')),
  safe_mode_until TIMESTAMPTZ,
  recorded_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_locations_couple_time ON locations (couple_id, recorded_at);
CREATE INDEX IF NOT EXISTS idx_locations_user ON locations (user_id);

CREATE TABLE IF NOT EXISTS budgets (
  id                    BIGSERIAL PRIMARY KEY,
  couple_id             BIGINT NOT NULL UNIQUE REFERENCES couples (id) ON DELETE CASCADE,
  monthly_shared_budget DECIMAL(12,2) NOT NULL DEFAULT 0,
  savings_goal_name     VARCHAR(120),
  savings_goal_target   DECIMAL(12,2),
  savings_current       DECIMAL(12,2) NOT NULL DEFAULT 0,
  currency              CHAR(3) NOT NULL DEFAULT 'USD',
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS expenses (
  id          BIGSERIAL PRIMARY KEY,
  couple_id   BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  user_id     BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  category    VARCHAR(64) NOT NULL,
  amount      DECIMAL(12,2) NOT NULL,
  note        VARCHAR(512),
  spent_at    DATE NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_expenses_couple_date ON expenses (couple_id, spent_at);

CREATE TABLE IF NOT EXISTS preferences (
  id         BIGSERIAL PRIMARY KEY,
  user_id    BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  couple_id  BIGINT REFERENCES couples (id) ON DELETE CASCADE,
  pref_key   VARCHAR(64) NOT NULL,
  pref_value JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, pref_key)
);

CREATE INDEX IF NOT EXISTS idx_preferences_couple ON preferences (couple_id);

CREATE TABLE IF NOT EXISTS movies (
  id                BIGSERIAL PRIMARY KEY,
  couple_id         BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  tmdb_id           INTEGER NOT NULL,
  title             VARCHAR(255) NOT NULL,
  poster_path       VARCHAR(255),
  mood_tag          VARCHAR(32),
  synced_state      VARCHAR(16) NOT NULL DEFAULT 'idle'
    CHECK (synced_state IN ('idle','playing','paused')),
  sync_position_sec INTEGER NOT NULL DEFAULT 0,
  last_event_at     TIMESTAMPTZ,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_movies_couple ON movies (couple_id);

CREATE TABLE IF NOT EXISTS trips (
  id            BIGSERIAL PRIMARY KEY,
  couple_id     BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  city          VARCHAR(120) NOT NULL,
  country_code  CHAR(2),
  start_date    DATE NOT NULL,
  end_date      DATE NOT NULL,
  budget_amount DECIMAL(12,2),
  itinerary_json JSONB,
  places_json    JSONB,
  weather_json   JSONB,
  amadeus_json   JSONB,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_trips_couple ON trips (couple_id);

CREATE TABLE IF NOT EXISTS memories (
  id           BIGSERIAL PRIMARY KEY,
  couple_id    BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  created_by   BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  title        VARCHAR(200) NOT NULL,
  body         TEXT,
  latitude     DECIMAL(10,7),
  longitude    DECIMAL(10,7),
  place_name   VARCHAR(255),
  photo_urls   JSONB,
  memory_at    TIMESTAMPTZ NOT NULL,
  story_meta   JSONB,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_memories_couple_time ON memories (couple_id, memory_at);

CREATE TABLE IF NOT EXISTS chats (
  id         BIGSERIAL PRIMARY KEY,
  couple_id  BIGINT NOT NULL REFERENCES couples (id) ON DELETE CASCADE,
  sender_id  BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  message    TEXT NOT NULL,
  read_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_chats_couple_time ON chats (couple_id, created_at);
