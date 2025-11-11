-- Migration: create_sessions
-- Created: 2025-10-13 09:31:40

-- Create sessions table for session storage
CREATE TABLE sessions (
    id VARCHAR(64) PRIMARY KEY,           -- 64-char hex session ID
    data TEXT NOT NULL,                   -- JSON-encoded session data
    user_id INTEGER,                      -- Optional: associated user ID
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL
);

-- Index for cleanup queries (delete expired sessions)
CREATE INDEX idx_sessions_expires ON sessions(expires_at);

-- Index for user session queries (get all sessions for a user)
CREATE INDEX idx_sessions_user ON sessions(user_id);
