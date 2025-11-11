/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/testing/fixtures.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Test fixtures and factory helpers

******************************************************************************/

module testing

import vareldb as database
import time
import math

// unique_int returns a unique integer for fixtures based on timestamp
pub fn unique_int() int {
	return int(time.now().unix_milli() % 1000000)
}

// unique_string returns a unique string for fixtures
pub fn unique_string(prefix string) string {
	return '${prefix}_${unique_int()}'
}

// unique_email returns a unique email address for fixtures
pub fn unique_email() string {
	return 'test_${unique_int()}@example.com'
}

// random_string generates a random string of specified length
pub fn random_string(length int) string {
	chars := 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
	mut result := ''
	mut rng := time.now().unix_milli()

	for i := 0; i < length; i++ {
		// Simple pseudo-random (good enough for tests)
		rng = (rng * 1103515245 + 12345) & 0x7fffffff
		idx := int(math.abs(rng % chars.len))
		result += chars[idx..idx + 1]
	}

	return result
}

// Fixture builder pattern
// This allows creating test data with sensible defaults and overrides

pub struct UserFixture {
pub mut:
	username string
	email    string
	password string = 'test123456'
}

// build_user_fixture creates a user fixture with defaults
pub fn build_user_fixture() UserFixture {
	return UserFixture{
		username: unique_string('user')
		email: unique_email()
		password: 'test123456'
	}
}

// with_username sets username on fixture (builder pattern)
pub fn (mut f UserFixture) with_username(username string) UserFixture {
	f.username = username
	return f
}

// with_email sets email on fixture (builder pattern)
pub fn (mut f UserFixture) with_email(email string) UserFixture {
	f.email = email
	return f
}

// with_password sets password on fixture (builder pattern)
pub fn (mut f UserFixture) with_password(password string) UserFixture {
	f.password = password
	return f
}

// Fixture loading from SQL files
// This loads predefined test data from testdata/ directory

// load_sql_fixture executes SQL from a fixture file
// Useful for loading complex test data scenarios
pub fn load_sql_fixture(mut db database.DB, filename string) ! {
	// TODO: Read SQL file from testdata/ and execute
	// sql_content := os.read_file('testdata/${filename}')!
	// db.exec(sql_content)!
}

// truncate_tables clears specified tables (useful for test setup)
pub fn truncate_tables(mut db database.DB, tables []string) ! {
	for table in tables {
		db.exec('TRUNCATE TABLE ${table} CASCADE')!
	}
}

// seed_test_data populates database with common test data
pub fn seed_test_data(mut db database.DB) ! {
	// Example: Create standard test users, etc.
	// This can be customized per application
}
