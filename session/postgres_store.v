module session

import db.pg
import json
import vareldb as database
import time

// PostgresStore stores sessions in PostgreSQL database (v0.3.0: JSONB storage)
// Good for: Apps with database, unlimited session size, survives restarts
// Requires: PostgreSQL connection, sessions table with JSONB data column
pub struct PostgresStore {
	config Config
mut:
	db     &database.DB
}

// Create a new PostgreSQL store (v0.3.0: PostgreSQL-only)
pub fn new_postgres_store(config Config, mut db database.DB) !PostgresStore {
	config.validate()!

	return PostgresStore{
		config: config
		db: &db
	}
}

// Save session to database (v0.3.0: JSONB storage, updated_at auto-updated by trigger)
pub fn (mut ps PostgresStore) save(sess Session) ! {
	// Serialize session data to JSON (will be cast to JSONB by PostgreSQL)
	data_json := json.encode(sess.data)

	// Check if session exists (upsert)
	existing := ps.db.exec_params('SELECT id FROM sessions WHERE id = $1', [sess.id]) or {
		// If error, assume doesn't exist
		[]pg.Row{}
	}

	if existing.len > 0 {
		// Update existing session (updated_at auto-updated by PostgreSQL trigger)
		mut query := 'UPDATE sessions SET data = $1::jsonb, expires_at = $2'
		mut params := [data_json, sess.expires_at.format_ss()]

		if user_id := sess.user_id {
			query += ', user_id = $3 WHERE id = $4'
			params << user_id.str()
			params << sess.id
		} else {
			query += ', user_id = NULL WHERE id = $3'
			params << sess.id
		}

		ps.db.exec_params(query, params)!
	} else {
		// Insert new session - explicitly pass all timestamp fields
		if user_id := sess.user_id {
			// User is authenticated - include user_id
			ps.db.exec_params('
				INSERT INTO sessions (id, data, user_id, created_at, expires_at, updated_at)
				VALUES ($1, $2::jsonb, $3, $4, $5, $6)
			', [
				sess.id,
				data_json,
				user_id.str(),
				sess.created_at.format_ss(),
				sess.expires_at.format_ss(),
				sess.updated_at.format_ss(),
			])!
		} else {
			// No user - insert NULL for user_id
			ps.db.exec_params('
				INSERT INTO sessions (id, data, user_id, created_at, expires_at, updated_at)
				VALUES ($1, $2::jsonb, NULL, $3, $4, $5)
			', [
				sess.id,
				data_json,
				sess.created_at.format_ss(),
				sess.expires_at.format_ss(),
				sess.updated_at.format_ss(),
			])!
		}
	}
}

// Load session from database by ID (v0.3.0: includes updated_at)
pub fn (mut ps PostgresStore) load(id string) !Session {
	rows := ps.db.exec_params('
		SELECT id, data, user_id, created_at, expires_at, updated_at
		FROM sessions
		WHERE id = $1 AND expires_at > NOW()
	', [id])!

	if rows.len == 0 {
		return error('session not found or expired')
	}

	row := rows[0]

	// Parse row data - ensure all values are non-Option strings
	mut session_id := ''
	if val := row.vals[0] {
		session_id = val
	} else {
		return error('invalid session id')
	}

	mut data_json := ''
	if val := row.vals[1] {
		data_json = val
	} else {
		return error('invalid session data')
	}

	// Parse user_id (nullable)
	mut user_id := ?int(none)
	if user_id_str := row.vals[2] {
		user_id = user_id_str.int()
	}

	mut created_str := ''
	if val := row.vals[3] {
		created_str = val
	} else {
		return error('invalid created_at')
	}

	mut expires_str := ''
	if val := row.vals[4] {
		expires_str = val
	} else {
		return error('invalid expires_at')
	}

	mut updated_str := ''
	if val := row.vals[5] {
		updated_str = val
	} else {
		return error('invalid updated_at')
	}

	// Deserialize session data from JSON (PostgreSQL returns JSONB as JSON string)
	data := json.decode(map[string]string, data_json)!

	// Parse timestamps (PostgreSQL format: "2025-10-13 03:04:54")
	created_at := time.parse_format(created_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }
	expires_at := time.parse_format(expires_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }
	updated_at := time.parse_format(updated_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }

	mut sess := Session{
		id: session_id
		data: data
		created_at: created_at
		expires_at: expires_at
		updated_at: updated_at
		is_saved: true  // Loaded from database = already saved
	}
	sess.user_id = user_id
	return sess
}

// Delete session from database
pub fn (mut ps PostgresStore) delete(id string) ! {
	ps.db.exec_params('DELETE FROM sessions WHERE id = $1', [id])!
}

// Cleanup expired sessions from database
// Should be called periodically (e.g., via cron job or middleware)
pub fn (mut ps PostgresStore) cleanup() ! {
	_ := ps.db.exec('DELETE FROM sessions WHERE expires_at < NOW()')!
	// Could log how many sessions were deleted if needed
}

// Get all sessions for a user (useful for "logout all devices") (v0.3.0: includes updated_at)
pub fn (mut ps PostgresStore) get_user_sessions(user_id int) ![]Session {
	rows := ps.db.exec_params('
		SELECT id, data, user_id, created_at, expires_at, updated_at
		FROM sessions
		WHERE user_id = $1 AND expires_at > NOW()
		ORDER BY created_at DESC
	', [user_id.str()])!

	mut sessions := []Session{}

	for row in rows {
		// Unwrap Option values explicitly
		mut session_id := ''
		if val := row.vals[0] {
			session_id = val
		} else {
			continue
		}

		mut data_json := ''
		if val := row.vals[1] {
			data_json = val
		} else {
			continue
		}

		mut created_str := ''
		if val := row.vals[3] {
			created_str = val
		} else {
			continue
		}

		mut expires_str := ''
		if val := row.vals[4] {
			expires_str = val
		} else {
			continue
		}

		mut updated_str := ''
		if val := row.vals[5] {
			updated_str = val
		} else {
			continue
		}

		data := json.decode(map[string]string, data_json) or { map[string]string{} }
		created_at := time.parse_format(created_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }
		expires_at := time.parse_format(expires_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }
		updated_at := time.parse_format(updated_str, 'YYYY-MM-DD HH:mm:ss') or { time.now() }

		mut sess := Session{
			id: session_id
			data: data
			created_at: created_at
			expires_at: expires_at
			updated_at: updated_at
			is_saved: true  // Loaded from database = already saved
		}
		sess.user_id = user_id
		sessions << sess
	}

	return sessions
}

// Delete all sessions for a user (logout all devices)
pub fn (mut ps PostgresStore) delete_user_sessions(user_id int) ! {
	ps.db.exec_params('DELETE FROM sessions WHERE user_id = $1', [user_id.str()])!
}

// Note: PostgresStore satisfies SessionStore interface
// Implementation methods: save(), load(), delete(), cleanup()
