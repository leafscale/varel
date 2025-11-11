module vareldb

import db.pg

// Database configuration
pub struct Config {
pub:
	host            string = 'localhost'
	port            int    = 5432
	database        string
	user            string
	password        string
	sslmode         string = 'prefer' // disable, allow, prefer, require, verify-ca, verify-full
	connect_timeout int    = 30       // seconds
}

// Database connection wrapper
// Single connection per process (v0.4.0 - no connection pooling)
@[heap]
pub struct DB {
pub mut:
	conn   pg.DB
pub:
	config Config
}

// Connect to database (single connection, no pooling)
pub fn connect(config Config) !DB {
	// Build connection string with SSL support
	mut conninfo := 'host=${config.host} port=${config.port} '
	conninfo += 'user=${config.user} dbname=${config.database} '

	if config.password != '' {
		conninfo += 'password=${config.password} '
	}

	// Add SSL mode
	conninfo += 'sslmode=${config.sslmode} '

	// Add connection timeout
	if config.connect_timeout > 0 {
		conninfo += 'connect_timeout=${config.connect_timeout}'
	}

	conn := pg.connect_with_conninfo(conninfo)!

	return DB{
		conn:   conn
		config: config
	}
}

// Close database connection
pub fn (mut db DB) close() ! {
	db.conn.close()!
}

// Execute a query and return all rows
pub fn (mut db DB) exec(query string) ![]pg.Row {
	return db.conn.exec(query)
}

// Execute a query with parameters ($1, $2, etc.)
pub fn (mut db DB) exec_params(query string, params []string) ![]pg.Row {
	return db.conn.exec_param_many(query, params)
}

// Execute a query and return the first row, or error if no rows
pub fn (mut db DB) exec_one(query string) !pg.Row {
	rows := db.exec(query)!
	if rows.len == 0 {
		return error('no rows returned')
	}
	return rows[0]
}

// Execute a query with params and return the first row
pub fn (mut db DB) exec_one_params(query string, params []string) !pg.Row {
	rows := db.exec_params(query, params)!
	if rows.len == 0 {
		return error('no rows returned')
	}
	return rows[0]
}

// Execute a query and return a single integer value
pub fn (mut db DB) query_int(query string) !int {
	return db.conn.q_int(query)
}

// Execute a query and return a single string value
pub fn (mut db DB) query_string(query string) !string {
	return db.conn.q_string(query)
}

// Run a function within a transaction (Sequel pattern with auto-commit/rollback)
// Example: db.transaction() fn (mut tx Transaction) ! { ... }!
pub fn (mut db DB) transaction(callback fn (mut Transaction) !) ! {
	mut tx := Transaction{
		conn:   &db.conn
		active: true
	}

	// Begin transaction with repeatable read isolation (safe default)
	db.conn.begin()!

	// Run the callback
	callback(mut tx) or {
		// Rollback on error
		if tx.active {
			db.conn.rollback() or {}
		}
		return err
	}

	// Commit if still active (callback didn't commit/rollback manually)
	if tx.active {
		db.conn.commit()!
		tx.active = false
	}
}

// Type conversion helpers for Row values

// Convert Option string to int
pub fn to_int(val ?string) !int {
	s := val or { return error('NULL value') }
	return s.int()
}

// Convert Option string to i64
pub fn to_i64(val ?string) !i64 {
	s := val or { return error('NULL value') }
	return s.i64()
}

// Convert Option string to f64
pub fn to_f64(val ?string) !f64 {
	s := val or { return error('NULL value') }
	return s.f64()
}

// Convert Option string to bool (handles PostgreSQL boolean values)
pub fn to_bool(val ?string) !bool {
	s := val or { return error('NULL value') }
	return s.to_lower() in ['t', 'true', '1', 'yes']
}

// Get string value or default if NULL
pub fn to_string(val ?string, default_val string) string {
	return val or { default_val }
}

// Check if value is NULL
pub fn is_null(val ?string) bool {
	if _ := val {
		return false
	}
	return true
}

// Strip microseconds from PostgreSQL timestamp for time.parse()
// PostgreSQL returns timestamps like "2024-01-15 10:30:45.123456"
// V's time.parse() expects "2024-01-15 10:30:45"
pub fn strip_pg_microseconds(timestamp string) string {
	if timestamp.contains('.') {
		return timestamp.split('.')[0]
	}
	return timestamp
}
