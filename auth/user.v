/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/auth/user.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: User model and authentication

******************************************************************************/

module auth

import crypto.bcrypt
import db.pg
import vareldb as database
import time

// User represents an authenticated user
pub struct User {
pub mut:
	id            int
	username      string
	email         string
	password_hash string
	created_at    time.Time
	updated_at    time.Time
}

// NewUser data for creating a user
pub struct NewUser {
pub:
	username string
	email    string
	password string // Plain text password (will be hashed)
}

// Bcrypt cost factor (higher = more secure but slower)
// 12 = ~300ms on modern hardware (good balance)
const bcrypt_cost = 12

// Hash password using bcrypt
pub fn hash_password(password string) !string {
	// generate_from_password returns string directly
	return bcrypt.generate_from_password(password.bytes(), bcrypt_cost)!
}

// Verify password against bcrypt hash
pub fn verify_password(password string, hash string) bool {
	// compare_hash_and_password returns ! (void on success, error on failure)
	bcrypt.compare_hash_and_password(password.bytes(), hash.bytes()) or { return false }
	return true
}

// Validate username (3-30 alphanumeric/underscore)
pub fn validate_username(username string) !bool {
	if username.len < 3 {
		return error('Username must be at least 3 characters')
	}
	if username.len > 30 {
		return error('Username must be less than 30 characters')
	}
	// Check alphanumeric + underscore only
	for ch in username {
		if !ch.is_alnum() && ch != `_` {
			return error('Username can only contain letters, numbers, and underscores')
		}
	}
	return true
}

// Validate email (basic check)
pub fn validate_email(email string) !bool {
	if email.len < 5 {
		return error('Email must be at least 5 characters')
	}
	if !email.contains('@') || !email.contains('.') {
		return error('Email must be a valid email address')
	}
	if email.len > 255 {
		return error('Email must be less than 255 characters')
	}
	return true
}

// Validate password strength
pub fn validate_password(password string) !bool {
	if password.len < 8 {
		return error('Password must be at least 8 characters')
	}
	if password.len > 72 {
		// Bcrypt has 72 character limit
		return error('Password must be less than 72 characters')
	}
	return true
}

// Create a new user (validates, hashes password, inserts into database)
pub fn create_user(mut db database.DB, new_user NewUser) !User {
	// Validate input
	validate_username(new_user.username)!
	validate_email(new_user.email)!
	validate_password(new_user.password)!

	// Hash password
	password_hash := hash_password(new_user.password)!

	// Insert into database
	rows := db.exec_params('
		INSERT INTO users (username, email, password_hash)
		VALUES ($1, $2, $3)
		RETURNING id, username, email, password_hash, created_at, updated_at
	', [new_user.username, new_user.email, password_hash])!

	if rows.len == 0 {
		return error('Failed to create user')
	}

	return row_to_user(rows[0])!
}

// Find user by username
pub fn find_by_username(mut db database.DB, username string) !User {
	rows := db.exec_params('
		SELECT id, username, email, password_hash, created_at, updated_at
		FROM users
		WHERE username = $1
	', [username])!

	if rows.len == 0 {
		return error('User not found')
	}

	return row_to_user(rows[0])!
}

// Find user by email
pub fn find_by_email(mut db database.DB, email string) !User {
	rows := db.exec_params('
		SELECT id, username, email, password_hash, created_at, updated_at
		FROM users
		WHERE email = $1
	', [email])!

	if rows.len == 0 {
		return error('User not found')
	}

	return row_to_user(rows[0])!
}

// Find user by ID
pub fn find_by_id(mut db database.DB, id int) !User {
	rows := db.exec_params('
		SELECT id, username, email, password_hash, created_at, updated_at
		FROM users
		WHERE id = $1
	', [id.str()])!

	if rows.len == 0 {
		return error('User not found')
	}

	return row_to_user(rows[0])!
}

// List all users (admin function)
pub fn list_users(mut db database.DB) ![]User {
	rows := db.exec('
		SELECT id, username, email, password_hash, created_at, updated_at
		FROM users
		ORDER BY created_at DESC
	')!

	mut users := []User{}
	for row in rows {
		user := row_to_user(row) or { continue }
		users << user
	}

	return users
}

// Delete user by ID
pub fn delete_user(mut db database.DB, id int) ! {
	db.exec_params('DELETE FROM users WHERE id = $1', [id.str()])!
}

// Delete user by username
pub fn delete_user_by_username(mut db database.DB, username string) ! {
	db.exec_params('DELETE FROM users WHERE username = $1', [username])!
}

// Authenticate user (check username and password)
pub fn authenticate(mut db database.DB, username string, password string) !User {
	user := find_by_username(mut db, username)!

	// Verify password
	if !verify_password(password, user.password_hash) {
		return error('Invalid password')
	}

	return user
}

// Convert database row to User struct
fn row_to_user(row pg.Row) !User {
	id := database.to_int(row.vals[0])!
	username := database.to_string(row.vals[1], '')
	email := database.to_string(row.vals[2], '')
	password_hash := database.to_string(row.vals[3], '')
	created_at_str := database.to_string(row.vals[4], '')
	updated_at_str := database.to_string(row.vals[5], '')

	// Parse timestamps
	created_at := time.parse(created_at_str) or { time.now() }
	updated_at := time.parse(updated_at_str) or { time.now() }

	return User{
		id: id
		username: username
		email: email
		password_hash: password_hash
		created_at: created_at
		updated_at: updated_at
	}
}
