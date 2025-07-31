-- Drop triggers
DROP TRIGGER IF EXISTS trigger_chat_sessions_updated_at ON chat_sessions;
DROP TRIGGER IF EXISTS trigger_properties_updated_at ON properties;
DROP TRIGGER IF EXISTS trigger_users_updated_at ON users;

-- Drop function
DROP FUNCTION IF EXISTS update_updated_at();

-- Drop tables (in reverse dependency order)
DROP TABLE IF EXISTS property_searches;
DROP TABLE IF EXISTS environmental_data;
DROP TABLE IF EXISTS chat_messages;
DROP TABLE IF EXISTS chat_sessions;
DROP TABLE IF EXISTS properties;
DROP TABLE IF EXISTS users;

-- Drop extensions (be careful - only if no other tables use them)
-- DROP EXTENSION IF EXISTS postgis;
-- DROP EXTENSION IF EXISTS "uuid-ossp";