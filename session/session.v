module session

import time
import crypto.rand

// Session represents a user session with data and metadata
pub struct Session {
pub mut:
	id         string            // 64-char hex session ID (32 bytes random)
	data       map[string]string // Session data (key-value pairs)
	user_id    ?int              // User ID if authenticated
	created_at time.Time          // Session creation time
	expires_at time.Time          // Session expiration time
	updated_at time.Time          // Last modification time (auto-updated by PostgreSQL trigger)
	is_saved   bool               // True if session exists in database, false if needs saving
}

// Create a new session with secure random ID
pub fn new_session(max_age int) !Session {
	id := generate_session_id()!
	now := time.now()

	return Session{
		id: id
		data: map[string]string{}
		user_id: none
		created_at: now
		expires_at: now.add_seconds(max_age)
		updated_at: now
		is_saved: false  // New sessions need to be saved to database
	}
}

// Generate a cryptographically secure session ID
// Returns 64-character hex string (32 bytes random)
pub fn generate_session_id() !string {
	random_bytes := rand.bytes(32)!
	return random_bytes.hex()
}

// Get value from session data
pub fn (s &Session) get(key string) ?string {
	return s.data[key] or { none }
}

// Set value in session data
pub fn (mut s Session) set(key string, value string) {
	s.data[key] = value
	s.is_saved = false
}

// Delete value from session data
pub fn (mut s Session) delete(key string) {
	s.data.delete(key)
	s.is_saved = false
}

// Clear all session data
pub fn (mut s Session) clear() {
	s.data.clear()
	s.user_id = none
	s.is_saved = false
}

// Check if session has expired
pub fn (s &Session) is_expired() bool {
	return time.now() > s.expires_at
}

// Regenerate session ID (for security after login)
pub fn (mut s Session) regenerate_id() ! {
	s.id = generate_session_id()!
	s.is_saved = false
}

// Set authenticated user
pub fn (mut s Session) set_user(user_id int) {
	s.user_id = user_id
	s.is_saved = false
}

// Clear authenticated user
pub fn (mut s Session) clear_user() {
	s.user_id = none
	s.is_saved = false
}

// Check if session has an authenticated user
pub fn (s &Session) is_authenticated() bool {
	return s.user_id != none
}
