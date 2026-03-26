-- Dummy data for Couple Companion (development / QA)
USE couple_companion;

INSERT INTO users (firebase_uid, email, phone, display_name, photo_url, salary_monthly, is_online, last_seen_at)
VALUES
  ('dev_firebase_user_1', 'alex@example.com', '+10000000001', 'Alex', NULL, 5200.00, 1, NOW(3)),
  ('dev_firebase_user_2', 'sam@example.com', '+10000000002', 'Sam', NULL, 4800.00, 0, DATE_SUB(NOW(3), INTERVAL 5 MINUTE))
ON DUPLICATE KEY UPDATE display_name = VALUES(display_name);

SET @u1 := (SELECT id FROM users WHERE firebase_uid = 'dev_firebase_user_1' LIMIT 1);
SET @u2 := (SELECT id FROM users WHERE firebase_uid = 'dev_firebase_user_2' LIMIT 1);

INSERT INTO couples (link_code, partner_one_user_id, partner_two_user_id, relationship_started)
SELECT 'DEMO1234', @u1, @u2, '2023-06-14'
FROM DUAL
WHERE @u1 IS NOT NULL AND @u2 IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM couples WHERE link_code = 'DEMO1234');

SET @c := (SELECT id FROM couples WHERE link_code = 'DEMO1234' LIMIT 1);

INSERT INTO budgets (couple_id, monthly_shared_                                         budget, savings_goal_name, savings_goal_target, savings_current, currency)
SELECT @c, 3500.00, 'Dream honeymoon', 8000.00, 1200.00, 'USD'
FROM DUAL
WHERE @c IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM budgets WHERE couple_id = @c);

INSERT INTO expenses (couple_id, user_id, category, amount, note, spent_at)
SELECT @c, @u1, 'Dining', 86.50, 'Date night', CURDATE() FROM DUAL WHERE @c IS NOT NULL
UNION ALL SELECT @c, @u2, 'Groceries', 120.00, 'Weekly shop', CURDATE() FROM DUAL WHERE @c IS NOT NULL
UNION ALL SELECT @c, @u1, 'Entertainment', 24.99, 'Streaming', DATE_SUB(CURDATE(), INTERVAL 3 DAY) FROM DUAL WHERE @c IS NOT NULL;

INSERT INTO preferences (user_id, couple_id, pref_key, pref_value)
SELECT @u1, @c, 'movie_genres', JSON_ARRAY('Romance', 'Comedy', 'Sci-Fi') FROM DUAL WHERE @u1 IS NOT NULL
ON DUPLICATE KEY UPDATE pref_value = VALUES(pref_value);

INSERT INTO preferences (user_id, couple_id, pref_key, pref_value)
SELECT @u2, @c, 'movie_genres', JSON_ARRAY('Drama', 'Thriller') FROM DUAL WHERE @u2 IS NOT NULL
ON DUPLICATE KEY UPDATE pref_value = VALUES(pref_value);

INSERT INTO movies (couple_id, tmdb_id, title, poster_path, mood_tag, synced_state, sync_position_sec)
SELECT @c, 27205, 'Inception', '/9gk7adHYeDvHkCSEqAvQNLV5Uge.jpg', 'cozy', 'idle', 0 FROM DUAL WHERE @c IS NOT NULL;

INSERT INTO trips (couple_id, city, country_code, start_date, end_date, budget_amount, itinerary_json)
SELECT @c, 'Paris', 'FR', '2026-07-01', '2026-07-07', 4000.00,
  JSON_OBJECT('days', JSON_ARRAY('Eiffel evening', 'Louvre morning', 'Seine walk'))
FROM DUAL WHERE @c IS NOT NULL;

INSERT INTO memories (couple_id, created_by, title, body, latitude, longitude, place_name, photo_urls, memory_at, story_meta)
SELECT @c, @u1, 'First coffee together', 'Our spot downtown.', 40.7128, -74.0060, 'NYC Café',
  JSON_ARRAY('https://placehold.co/600x400?text=Memory+1'), DATE_SUB(NOW(3), INTERVAL 30 DAY),
  JSON_OBJECT('collage', false)
FROM DUAL WHERE @c IS NOT NULL;

INSERT INTO chats (couple_id, sender_id, message, created_at)
SELECT @c, @u2, 'Can''t wait for movie night 💕', DATE_SUB(NOW(3), INTERVAL 1 HOUR) FROM DUAL WHERE @c IS NOT NULL;

INSERT INTO locations (couple_id, user_id, latitude, longitude, accuracy_m, place_type, recorded_at)
SELECT @c, @u1, 40.7128000, -74.0060000, 12.0, 'home', NOW(3) FROM DUAL WHERE @c IS NOT NULL;
