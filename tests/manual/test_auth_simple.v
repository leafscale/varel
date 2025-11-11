module main

import vareldb
import auth
import os

// Simple test to verify authentication system compilation and basic functionality
fn main() {
	println('===== Varel Authentication System Test =====')
	println('')

	// Test 1: Password hashing
	println('Test 1: Password Hashing')
	password := 'test123456'
	hash := auth.hash_password(password) or {
		eprintln('  ✗ Failed to hash password: ${err}')
		return
	}
	println('  ✓ Password hashed successfully')
	println('  Hash: ${hash[0..20]}...')

	// Test 2: Password verification
	println('')
	println('Test 2: Password Verification')
	if auth.verify_password(password, hash) {
		println('  ✓ Password verification successful')
	} else {
		eprintln('  ✗ Password verification failed')
		return
	}

	// Test wrong password
	if !auth.verify_password('wrongpassword', hash) {
		println('  ✓ Wrong password correctly rejected')
	} else {
		eprintln('  ✗ Wrong password incorrectly accepted')
		return
	}

	// Test 3: Validation functions
	println('')
	println('Test 3: Validation Functions')

	// Valid username
	auth.validate_username('testuser') or {
		eprintln('  ✗ Valid username rejected: ${err}')
		return
	}
	println('  ✓ Valid username accepted')

	// Invalid username (too short)
	auth.validate_username('ab') or {
		println('  ✓ Short username correctly rejected: ${err}')
	}

	// Valid email
	auth.validate_email('test@example.com') or {
		eprintln('  ✗ Valid email rejected: ${err}')
		return
	}
	println('  ✓ Valid email accepted')

	// Invalid email
	auth.validate_email('notanemail') or {
		println('  ✓ Invalid email correctly rejected: ${err}')
	}

	// Valid password
	auth.validate_password('password123') or {
		eprintln('  ✗ Valid password rejected: ${err}')
		return
	}
	println('  ✓ Valid password accepted')

	// Invalid password (too short)
	auth.validate_password('pass') or {
		println('  ✓ Short password correctly rejected: ${err}')
	}

	// Test 4: Database operations (if database is available)
	println('')
	println('Test 4: Database Operations')

	db_config := vareldb.Config{
		host: 'localhost'
		port: 5432
		database: 'varel_dev'
		user: 'postgres'
		password: ''
	}

	mut database := vareldb.connect(db_config) or {
		eprintln('  ⚠ Skipping database tests (not connected): ${err}')
		eprintln('')
		println('===== Summary =====')
		println('✓ Password hashing works')
		println('✓ Password verification works')
		println('✓ Validation functions work')
		println('⚠ Database tests skipped')
		println('')
		println('To run database tests:')
		println('  1. Ensure PostgreSQL is running')
		println('  2. Create database: createdb varel_dev')
		println('  3. Run migrations: ./varel db migrate')
		return
	}
	defer {
		database.close() or {}
	}

	println('  ✓ Connected to database')

	// Create test user
	test_username := 'testuser_${os.getenv('USER')}_${os.getpid()}'
	test_email := '${test_username}@example.com'
	test_password := 'testpass123'

	new_user := auth.NewUser{
		username: test_username
		email: test_email
		password: test_password
	}

	user := auth.create_user(mut database, new_user) or {
		eprintln('  ✗ Failed to create user: ${err}')
		return
	}
	println('  ✓ User created: ID=${user.id}, username=${user.username}')

	// Find user by username
	found_user := auth.find_by_username(mut database, test_username) or {
		eprintln('  ✗ Failed to find user by username: ${err}')
		return
	}
	println('  ✓ Found user by username: ${found_user.username}')

	// Find user by email
	found_by_email := auth.find_by_email(mut database, test_email) or {
		eprintln('  ✗ Failed to find user by email: ${err}')
		return
	}
	println('  ✓ Found user by email: ${found_by_email.email}')

	// Authenticate user
	auth_user := auth.authenticate(mut database, test_username, test_password) or {
		eprintln('  ✗ Failed to authenticate user: ${err}')
		return
	}
	println('  ✓ Authentication successful: ${auth_user.username}')

	// Try wrong password
	auth.authenticate(mut database, test_username, 'wrongpassword') or {
		println('  ✓ Wrong password correctly rejected')
	}

	// List users
	users := auth.list_users(mut database) or {
		eprintln('  ✗ Failed to list users: ${err}')
		return
	}
	println('  ✓ Listed ${users.len} user(s)')

	// Delete test user
	auth.delete_user(mut database, user.id) or {
		eprintln('  ✗ Failed to delete test user: ${err}')
		return
	}
	println('  ✓ Test user deleted')

	// Verify deletion
	auth.find_by_id(mut database, user.id) or {
		println('  ✓ User deletion verified')
	}

	// Final summary
	println('')
	println('===== All Tests Passed! =====')
	println('')
	println('✓ Password hashing and verification')
	println('✓ Input validation')
	println('✓ User creation and retrieval')
	println('✓ Authentication')
	println('✓ User deletion')
	println('')
	println('Phase 6.2 Authentication System is working correctly!')
}
