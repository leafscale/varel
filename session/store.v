module session

// SessionStore defines the interface for session storage backends
// v0.3.0: PostgreSQL-only (CookieStore removed)
// Implementations: PostgresStore (future: RedisStore)
pub interface SessionStore {
mut:
	// Save session to storage
	save(session Session) !

	// Load session from storage by ID
	load(id string) !Session

	// Delete session from storage
	delete(id string) !

	// Cleanup expired sessions (for server-side storage)
	cleanup() !
}
