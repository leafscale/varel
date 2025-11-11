-- Migration: create_users
-- Created: 2025-10-13 09:39:16

-- Drop users table and trigger
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
DROP FUNCTION IF EXISTS update_updated_at_column();
DROP TABLE IF EXISTS users;
