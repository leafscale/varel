-- Migration: v030_sessions_jsonb (ROLLBACK)
-- Created: 2025-11-01
-- Purpose: Roll back v0.3.0 JSONB sessions to v0.2.x TEXT sessions

-- Drop v0.3.0 JSONB sessions table
DROP TRIGGER IF EXISTS update_sessions_updated_at ON sessions;
DROP FUNCTION IF EXISTS update_updated_at_column();
DROP TABLE IF EXISTS sessions CASCADE;

-- Restore v0.2.x TEXT-based sessions table
CREATE TABLE sessions (
    id VARCHAR(64) PRIMARY KEY,
    data TEXT NOT NULL,                      -- TEXT format (v0.2.x)
    user_id INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL
    -- NO updated_at column in v0.2.x
);

-- Restore v0.2.x indexes
CREATE INDEX idx_sessions_expires ON sessions(expires_at);
CREATE INDEX idx_sessions_user ON sessions(user_id);
