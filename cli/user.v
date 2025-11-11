/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/user.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: User management CLI commands

******************************************************************************/

module cli

import auth
import vareldb
import os
import term

// user_create creates a new user interactively
pub fn user_create() {
	println(term.bold('Create New User'))
	println('─────────────────────────────')

	// Get database connection
	mut database := get_database_connection() or {
		eprintln(term.red('Error: ${err}'))
		eprintln('Make sure config/config.toml exists with database settings')
		exit(1)
	}
	defer {
		database.close() or {}
	}

	// Get username
	username := os.input_opt('Username: ') or {
		eprintln(term.red('Error: Failed to read input'))
		exit(1)
	}

	// Validate username
	auth.validate_username(username) or {
		eprintln(term.red('Error: ${err}'))
		exit(1)
	}

	// Check if username exists
	if _ := auth.find_by_username(mut database, username) {
		eprintln(term.red('Error: Username "${username}" already exists'))
		exit(1)
	}

	// Get email
	email := os.input_opt('Email: ') or {
		eprintln(term.red('Error: Failed to read input'))
		exit(1)
	}

	// Validate email
	auth.validate_email(email) or {
		eprintln(term.red('Error: ${err}'))
		exit(1)
	}

	// Check if email exists
	if _ := auth.find_by_email(mut database, email) {
		eprintln(term.red('Error: Email "${email}" already exists'))
		exit(1)
	}

	// Get password
	password := os.input_password('Password: ') or {
		eprintln(term.red('Error: Failed to read input'))
		exit(1)
	}

	// Validate password
	auth.validate_password(password) or {
		eprintln(term.red('Error: ${err}'))
		exit(1)
	}

	// Confirm password
	password_confirm := os.input_password('Confirm password: ') or {
		eprintln(term.red('Error: Failed to read input'))
		exit(1)
	}

	if password != password_confirm {
		eprintln(term.red('Error: Passwords do not match'))
		exit(1)
	}

	// Create user
	println('\nCreating user...')

	new_user := auth.NewUser{
		username: username
		email: email
		password: password
	}

	user := auth.create_user(mut database, new_user) or {
		eprintln(term.red('Error: Failed to create user: ${err}'))
		exit(1)
	}

	println(term.green('✓ User created successfully!'))
	println('  ID: ${user.id}')
	println('  Username: ${user.username}')
	println('  Email: ${user.email}')
}

// user_list lists all users
pub fn user_list() {
	println(term.bold('Users'))
	println('─────────────────────────────')

	// Get database connection
	mut database := get_database_connection() or {
		eprintln(term.red('Error: ${err}'))
		exit(1)
	}
	defer {
		database.close() or {}
	}

	// List users
	users := auth.list_users(mut database) or {
		eprintln(term.red('Error: Failed to list users: ${err}'))
		exit(1)
	}

	if users.len == 0 {
		println('No users found')
		return
	}

	// Print table header
	println('${term.bold('ID')}\t${term.bold('Username')}\t\t${term.bold('Email')}\t\t\t${term.bold('Created')}')
	println('──\t────────\t\t─────\t\t\t───────')

	// Print users
	for user in users {
		created := user.created_at.format_ss()
		println('${user.id}\t${user.username}\t\t${user.email}\t\t${created}')
	}

	println('\nTotal: ${users.len} users')
}

// user_delete deletes a user by username
pub fn user_delete(username string) {
	if username == '' {
		eprintln(term.red('Error: Username is required'))
		eprintln('Usage: varel user delete <username>')
		exit(1)
	}

	println(term.bold('Delete User'))
	println('─────────────────────────────')

	// Get database connection
	mut database := get_database_connection() or {
		eprintln(term.red('Error: ${err}'))
		exit(1)
	}
	defer {
		database.close() or {}
	}

	// Find user
	user := auth.find_by_username(mut database, username) or {
		eprintln(term.red('Error: User "${username}" not found'))
		exit(1)
	}

	// Confirm deletion
	println('User: ${user.username} (${user.email})')
	confirm := os.input_opt('Are you sure you want to delete this user? (yes/no): ') or {
		eprintln(term.red('Error: Failed to read input'))
		exit(1)
	}

	if confirm.to_lower() != 'yes' {
		println('Deletion cancelled')
		return
	}

	// Delete user
	auth.delete_user(mut database, user.id) or {
		eprintln(term.red('Error: Failed to delete user: ${err}'))
		exit(1)
	}

	println(term.green('✓ User deleted successfully'))
}

// get_database_connection loads config and connects to database
fn get_database_connection() !vareldb.DB {
	// Check if config exists
	if !os.exists('config/config.toml') {
		return error('config/config.toml not found. Run this command from your project root.')
	}

	// Load config (simple TOML parsing for database section)
	config_content := os.read_file('config/config.toml')!

	// Extract database settings from TOML
	lines := config_content.split('\n')
	mut in_db_section := false

	// Collect config values in mut map
	mut config_values := map[string]string{}
	config_values['host'] = 'localhost'
	config_values['port'] = '5432'
	config_values['database'] = 'varel_dev'
	config_values['user'] = 'postgres'
	config_values['password'] = ''
	config_values['sslmode'] = 'prefer'

	for line in lines {
		trimmed := line.trim_space()

		if trimmed == '[database]' {
			in_db_section = true
			continue
		}

		if trimmed.starts_with('[') {
			in_db_section = false
			continue
		}

		if in_db_section && trimmed.contains('=') {
			parts := trimmed.split('=')
			if parts.len != 2 {
				continue
			}

			key := parts[0].trim_space()
			value := parts[1].trim_space().trim('"')
			config_values[key] = value
		}
	}

	// Build immutable config from collected values
	db_config := vareldb.Config{
		host: config_values['host']
		port: config_values['port'].int()
		database: config_values['database']
		user: config_values['user']
		password: config_values['password']
		sslmode: config_values['sslmode']
	}

	// Connect to database
	return vareldb.connect(db_config)
}
