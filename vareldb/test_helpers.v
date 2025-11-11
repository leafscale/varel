module vareldb

import os

// Test helper functions shared across vareldb tests
// This file is NOT a test file, so it won't be executed by `v test`

// Test database configuration
pub fn get_test_config() Config {
	return Config{
		host:            os.getenv_opt('DB_HOST') or { 'localhost' }
		port:            os.getenv_opt('DB_PORT') or { '5432' }.int()
		database:        os.getenv_opt('DB_NAME') or { 'varel_test' }
		user:            os.getenv_opt('DB_USER') or { 'postgres' }
		password:        os.getenv_opt('DB_PASSWORD') or { '' }
		sslmode:         'prefer'
		connect_timeout: 10
	}
}

// Helper to create test database if it doesn't exist
pub fn ensure_test_db() ! {
	// Connect to postgres database to create test database
	mut admin_db := connect(Config{
		host:     'localhost'
		port:     5432
		database: 'postgres'
		user:     'postgres'
		password: ''
	}) or {
		eprintln('Warning: Could not connect to PostgreSQL. Tests may fail.')
		eprintln('Error: ${err}')
		return
	}
	defer {
		admin_db.close() or {}
	}

	// Try to create test database (ignore error if exists)
	admin_db.exec('CREATE DATABASE varel_test') or {
		// Database may already exist, that's ok
	}
}

// Helper to clean up test database and return a fresh connection
pub fn setup_test_db() !DB {
	ensure_test_db()!

	mut db := connect(get_test_config())!

	// Drop all tables
	db.exec('
		DROP SCHEMA public CASCADE;
		CREATE SCHEMA public;
		GRANT ALL ON SCHEMA public TO postgres;
		GRANT ALL ON SCHEMA public TO public;
	') or {
		// Ignore errors during cleanup
	}

	return db
}
