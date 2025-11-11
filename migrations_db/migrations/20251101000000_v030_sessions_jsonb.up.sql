-- Migration: v030_sessions_jsonb
-- Created: 2025-11-01
-- Purpose: v0.3.0 PostgreSQL-only sessions with JSONB storage
-- Breaking Change: Clean break - drops old sessions table

-- Drop old TEXT-based sessions table (v0.2.x)
DROP TABLE IF EXISTS sessions CASCADE;

-- Create sessions table with JSONB data column (v0.3.0)
CREATE TABLE sessions (
    id VARCHAR(64) PRIMARY KEY,                  -- 64-char hex session ID (32 bytes random)
    data JSONB NOT NULL DEFAULT '{}'::jsonb,     -- Session data as JSONB (queryable)
    user_id INTEGER,                             -- Optional: associated user ID
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP  -- NEW: Track last modification
);

-- Index for cleanup queries (delete expired sessions)
CREATE INDEX idx_sessions_expires ON sessions(expires_at);

-- Index for user session queries (get all sessions for a user)
-- Partial index (only where user_id is not NULL) for efficiency
CREATE INDEX idx_sessions_user ON sessions(user_id) WHERE user_id IS NOT NULL;

-- GIN index for JSONB data queries (enables fast JSON queries)
-- Example: SELECT * FROM sessions WHERE data->>'key' = 'value';
CREATE INDEX idx_sessions_data ON sessions USING GIN (data);

-- Function to update updated_at timestamp automatically
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to auto-update updated_at on every UPDATE
CREATE TRIGGER update_sessions_updated_at
    BEFORE UPDATE ON sessions
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Add helpful comment to table
COMMENT ON TABLE sessions IS 'Varel v0.3.0 sessions - PostgreSQL-only with JSONB storage';
COMMENT ON COLUMN sessions.data IS 'Session data stored as JSONB (queryable, validated)';
COMMENT ON COLUMN sessions.updated_at IS 'Auto-updated on every session modification';
