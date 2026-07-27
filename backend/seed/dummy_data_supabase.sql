-- Dummy data for Supabase / PostgreSQL (run after 001_schema_supabase.sql)

INSERT INTO users (firebase_uid, email, phone, display_name, photo_url, salary_monthly, is_online, last_seen_at)
VALUES
  ('dev_firebase_user_1', 'alex@example.com', '+10000000001', 'Alex', NULL, 5200.00, TRUE, NOW()),
  ('dev_firebase_user_2', 'sam@example.com', '+10000000002', 'Sam', NULL, 4800.00, FALSE, NOW() - INTERVAL '5 minutes')
ON CONFLICT (firebase_uid) DO UPDATE SET display_name = EXCLUDED.display_name;

INSERT INTO couples (link_code, partner_one_user_id, partner_two_user_id, relationship_started)
SELECT 'DEMO1234', u1.id, u2.id, DATE '2023-06-14'
FROM users u1, users u2
WHERE u1.firebase_uid = 'dev_firebase_user_1'
  AND u2.firebase_uid = 'dev_firebase_user_2'
  AND NOT EXISTS (SELECT 1 FROM couples WHERE link_code = 'DEMO1234');

INSERT INTO budgets (couple_id, monthly_shared_budget, savings_goal_name, savings_goal_target, savings_current, currency)
SELECT c.id, 3500.00, 'Dream honeymoon', 8000.00, 1200.00, 'USD'
FROM couples c
WHERE c.link_code = 'DEMO1234'
  AND NOT EXISTS (SELECT 1 FROM budgets b WHERE b.couple_id = c.id);

INSERT INTO expenses (couple_id, user_id, category, amount, note, spent_at)
SELECT c.id, u.id, v.category, v.amount, v.note, v.spent_at
FROM couples c
CROSS JOIN (VALUES
  ('dev_firebase_user_1', 'Dining', 86.50, 'Date night', CURRENT_DATE),
  ('dev_firebase_user_2', 'Groceries', 120.00, 'Weekly shop', CURRENT_DATE),
  ('dev_firebase_user_1', 'Entertainment', 24.99, 'Streaming', CURRENT_DATE - 3)
) AS v(uid, category, amount, note, spent_at)
JOIN users u ON u.firebase_uid = v.uid
WHERE c.link_code = 'DEMO1234';

INSERT INTO preferences (user_id, couple_id, pref_key, pref_value)
SELECT u.id, c.id, 'movie_genres', '["Romance","Comedy","Sci-Fi"]'::jsonb
FROM users u
JOIN couples c ON c.link_code = 'DEMO1234'
WHERE u.firebase_uid = 'dev_firebase_user_1'
ON CONFLICT (user_id, pref_key) DO UPDATE SET pref_value = EXCLUDED.pref_value;

INSERT INTO preferences (user_id, couple_id, pref_key, pref_value)
SELECT u.id, c.id, 'movie_genres', '["Drama","Thriller"]'::jsonb
FROM users u
JOIN couples c ON c.link_code = 'DEMO1234'
WHERE u.firebase_uid = 'dev_firebase_user_2'
ON CONFLICT (user_id, pref_key) DO UPDATE SET pref_value = EXCLUDED.pref_value;

INSERT INTO movies (couple_id, tmdb_id, title, poster_path, mood_tag, synced_state, sync_position_sec)
SELECT c.id, 27205, 'Inception', '/9gk7adHYeDvHkCSEqAvQNLV5Uge.jpg', 'cozy', 'idle', 0
FROM couples c WHERE c.link_code = 'DEMO1234';

INSERT INTO trips (couple_id, city, country_code, start_date, end_date, budget_amount, itinerary_json)
SELECT c.id, 'Paris', 'FR', DATE '2026-07-01', DATE '2026-07-07', 4000.00,
  '{"days":["Eiffel evening","Louvre morning","Seine walk"]}'::jsonb
FROM couples c WHERE c.link_code = 'DEMO1234';

INSERT INTO memories (couple_id, created_by, title, body, latitude, longitude, place_name, photo_urls, memory_at, story_meta)
SELECT c.id, u.id, 'First coffee together', 'Our spot downtown.', 40.7128, -74.0060, 'NYC Café',
  '["https://placehold.co/600x400?text=Memory+1"]'::jsonb,
  NOW() - INTERVAL '30 days', '{"collage":false}'::jsonb
FROM couples c
JOIN users u ON u.firebase_uid = 'dev_firebase_user_1'
WHERE c.link_code = 'DEMO1234';

INSERT INTO chats (couple_id, sender_id, message, created_at)
SELECT c.id, u.id, 'Can''t wait for movie night 💕', NOW() - INTERVAL '1 hour'
FROM couples c
JOIN users u ON u.firebase_uid = 'dev_firebase_user_2'
WHERE c.link_code = 'DEMO1234';

INSERT INTO locations (couple_id, user_id, latitude, longitude, accuracy_m, place_type, recorded_at)
SELECT c.id, u.id, 40.7128000, -74.0060000, 12.0, 'home', NOW()
FROM couples c
JOIN users u ON u.firebase_uid = 'dev_firebase_user_1'
WHERE c.link_code = 'DEMO1234';
