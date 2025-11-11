module session

// v0.3.0: PostgreSQL-only sessions (cookie storage removed)
// SameSite cookie attribute for CSRF protection
pub enum SameSite {
	lax
	strict
	none
}

// SessionConfig configures PostgreSQL session behavior (v0.3.0)
pub struct Config {
pub:
	cookie_name  string = 'varel_session' // Session cookie name (stores session ID only)
	max_age      int = 86400 // Session lifetime in seconds (default: 24 hours)
	http_only    bool = true // HttpOnly flag (prevent JS access)
	secure       bool        // Secure flag (HTTPS only) - auto-detect if not set
	same_site    SameSite = .strict // SameSite attribute
	domain       string      // Cookie domain (optional)
	path         string = '/' // Cookie path
	db_conn      voidptr     // Database connection (required)
}

// Validate configuration (v0.3.0: PostgreSQL-only)
pub fn (c &Config) validate() ! {
	if c.max_age < 60 {
		return error('session max_age must be at least 60 seconds')
	}

	if c.db_conn == unsafe { nil } {
		return error('v0.3.0 requires database connection (db_conn) for sessions')
	}
}
