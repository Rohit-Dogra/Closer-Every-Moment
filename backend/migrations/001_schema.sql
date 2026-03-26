-- Couple Companion – MySQL schema
-- Run: mysql -u root -p couple_companion < migrations/001_schema.sql

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS couple_companion
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE couple_companion;

-- ---------------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  firebase_uid    VARCHAR(128) NOT NULL,
  email           VARCHAR(255) NULL,
  phone           VARCHAR(32) NULL,
  display_name    VARCHAR(120) NOT NULL DEFAULT '',
  photo_url       VARCHAR(512) NULL,
  salary_monthly  DECIMAL(12,2) NULL DEFAULT NULL,
  is_online       TINYINT(1) NOT NULL DEFAULT 0,
  last_seen_at    DATETIME(3) NULL,
  created_at      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_firebase_uid (firebase_uid),
  UNIQUE KEY uk_users_email (email),
  KEY idx_users_phone (phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- couples
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS couples (
  id                    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  link_code             CHAR(8) NOT NULL,
  partner_one_user_id   BIGINT UNSIGNED NOT NULL,
  partner_two_user_id   BIGINT UNSIGNED NULL,
  relationship_started  DATE NULL,
  created_at            DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at            DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_couples_link_code (link_code),
  UNIQUE KEY uk_couples_partner_one (partner_one_user_id),
  UNIQUE KEY uk_couples_partner_two (partner_two_user_id),
  CONSTRAINT fk_couples_p1 FOREIGN KEY (partner_one_user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_couples_p2 FOREIGN KEY (partner_two_user_id) REFERENCES users (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- locations (history + home/work labels; live sync via Firestore)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS locations (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id       BIGINT UNSIGNED NOT NULL,
  user_id         BIGINT UNSIGNED NOT NULL,
  latitude        DECIMAL(10,7) NOT NULL,
  longitude       DECIMAL(10,7) NOT NULL,
  accuracy_m      FLOAT NULL,
  place_type      ENUM('live','home','work','visit') NOT NULL DEFAULT 'live',
  safe_mode_until DATETIME(3) NULL,
  recorded_at     DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_locations_couple_time (couple_id, recorded_at),
  KEY idx_locations_user (user_id),
  CONSTRAINT fk_locations_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE,
  CONSTRAINT fk_locations_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- budgets
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS budgets (
  id                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id            BIGINT UNSIGNED NOT NULL,
  monthly_shared_budget DECIMAL(12,2) NOT NULL DEFAULT 0,
  savings_goal_name    VARCHAR(120) NULL,
  savings_goal_target  DECIMAL(12,2) NULL,
  savings_current      DECIMAL(12,2) NOT NULL DEFAULT 0,
  currency             CHAR(3) NOT NULL DEFAULT 'USD',
  created_at           DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at           DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_budgets_couple (couple_id),
  CONSTRAINT fk_budgets_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- expenses
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS expenses (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id   BIGINT UNSIGNED NOT NULL,
  user_id     BIGINT UNSIGNED NOT NULL,
  category    VARCHAR(64) NOT NULL,
  amount      DECIMAL(12,2) NOT NULL,
  note        VARCHAR(512) NULL,
  spent_at    DATE NOT NULL,
  created_at  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_expenses_couple_date (couple_id, spent_at),
  CONSTRAINT fk_expenses_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE,
  CONSTRAINT fk_expenses_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- preferences (movies, moods, genres – JSON blob)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS preferences (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  couple_id  BIGINT UNSIGNED NULL,
  pref_key   VARCHAR(64) NOT NULL,
  pref_value JSON NOT NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_preferences_user_key (user_id, pref_key),
  KEY idx_preferences_couple (couple_id),
  CONSTRAINT fk_preferences_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_preferences_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- movies (watch history / queue for AI)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS movies (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id     BIGINT UNSIGNED NOT NULL,
  tmdb_id       INT UNSIGNED NOT NULL,
  title         VARCHAR(255) NOT NULL,
  poster_path   VARCHAR(255) NULL,
  mood_tag      VARCHAR(32) NULL,
  synced_state  ENUM('idle','playing','paused') NOT NULL DEFAULT 'idle',
  sync_position_sec INT UNSIGNED NOT NULL DEFAULT 0,
  last_event_at DATETIME(3) NULL,
  created_at    DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_movies_couple (couple_id),
  CONSTRAINT fk_movies_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- trips
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS trips (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id     BIGINT UNSIGNED NOT NULL,
  city          VARCHAR(120) NOT NULL,
  country_code  CHAR(2) NULL,
  start_date    DATE NOT NULL,
  end_date      DATE NOT NULL,
  budget_amount DECIMAL(12,2) NULL,
  itinerary_json JSON NULL,
  places_json    JSON NULL,
  weather_json   JSON NULL,
  amadeus_json   JSON NULL,
  created_at    DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at    DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_trips_couple (couple_id),
  CONSTRAINT fk_trips_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- memories
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS memories (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id    BIGINT UNSIGNED NOT NULL,
  created_by   BIGINT UNSIGNED NOT NULL,
  title        VARCHAR(200) NOT NULL,
  body         TEXT NULL,
  latitude     DECIMAL(10,7) NULL,
  longitude    DECIMAL(10,7) NULL,
  place_name   VARCHAR(255) NULL,
  photo_urls   JSON NULL,
  memory_at    DATETIME(3) NOT NULL,
  story_meta   JSON NULL,
  created_at   DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_memories_couple_time (couple_id, memory_at),
  CONSTRAINT fk_memories_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE,
  CONSTRAINT fk_memories_user FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- chats
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS chats (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  couple_id  BIGINT UNSIGNED NOT NULL,
  sender_id  BIGINT UNSIGNED NOT NULL,
  message    TEXT NOT NULL,
  read_at    DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_chats_couple_time (couple_id, created_at),
  CONSTRAINT fk_chats_couple FOREIGN KEY (couple_id) REFERENCES couples (id) ON DELETE CASCADE,
  CONSTRAINT fk_chats_sender FOREIGN KEY (sender_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;
