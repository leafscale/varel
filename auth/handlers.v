/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/auth/handlers.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Authentication request handlers (login, logout, register)

******************************************************************************/

module auth

import http
import vareldb as database

// LoginRequest represents login form data
pub struct LoginRequest {
pub:
	username string
	password string
}

// RegisterRequest represents registration form data
pub struct RegisterRequest {
pub:
	username string
	email    string
	password string
}

// Login handler - authenticates user and creates session
// Expects POST with form data: username, password
pub fn handle_login(mut ctx http.Context, mut db database.DB) http.Response {
	// Parse form data
	username := ctx.form('username')
	password := ctx.form('password')

	// Validate input
	if username == '' || password == '' {
		return ctx.bad_request('Username and password are required')
	}

	// Authenticate user
	user := authenticate(mut db, username, password) or {
		return ctx.unauthorized('Invalid username or password')
	}

	// Regenerate session ID (security: prevent session fixation)
	ctx.regenerate_session() or {
		return ctx.internal_error('Failed to create session')
	}

	// Set user in session
	ctx.set_user(user.id)

	// Redirect to dashboard or return success
	return ctx.redirect_temporary('/dashboard')
}

// Logout handler - destroys session
pub fn handle_logout(mut ctx http.Context) http.Response {
	// Clear session
	ctx.session_clear()

	// Redirect to home page
	return ctx.redirect_temporary('/')
}

// Register handler - creates new user account
// Expects POST with form data: username, email, password
pub fn handle_register(mut ctx http.Context, mut db database.DB) http.Response {
	// Parse form data
	username := ctx.form('username')
	email := ctx.form('email')
	password := ctx.form('password')

	// Validate input
	if username == '' || email == '' || password == '' {
		return ctx.bad_request('Username, email, and password are required')
	}

	// Create new user
	new_user := NewUser{
		username: username
		email: email
		password: password
	}

	user := create_user(mut db, new_user) or {
		// Check for duplicate username/email
		error_msg := err.msg()
		if error_msg.contains('duplicate') || error_msg.contains('unique') {
			return ctx.bad_request('Username or email already exists')
		}
		return ctx.bad_request(error_msg)
	}

	// Auto-login after registration
	// Regenerate session ID
	ctx.regenerate_session() or {
		return ctx.internal_error('Failed to create session')
	}

	// Set user in session
	ctx.set_user(user.id)

	// Redirect to dashboard
	return ctx.redirect_temporary('/dashboard')
}

// Login page handler (GET)
// Returns simple HTML login form
pub fn handle_login_page(mut ctx http.Context) http.Response {
	html := '<!DOCTYPE html>
<html>
<head>
    <title>Login</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 400px; margin: 50px auto; padding: 20px; }
        input { width: 100%; padding: 10px; margin: 10px 0; box-sizing: border-box; }
        button { width: 100%; padding: 10px; background: #007bff; color: white; border: none; cursor: pointer; }
        button:hover { background: #0056b3; }
        .error { color: red; }
    </style>
</head>
<body>
    <h1>Login</h1>
    <form method="POST" action="/login">
        <input type="text" name="username" placeholder="Username" required>
        <input type="password" name="password" placeholder="Password" required>
        <button type="submit">Login</button>
    </form>
    <p>Don\'t have an account? <a href="/register">Register</a></p>
</body>
</html>'

	return ctx.html(200, html)
}

// Register page handler (GET)
// Returns simple HTML registration form
pub fn handle_register_page(mut ctx http.Context) http.Response {
	html := '<!DOCTYPE html>
<html>
<head>
    <title>Register</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 400px; margin: 50px auto; padding: 20px; }
        input { width: 100%; padding: 10px; margin: 10px 0; box-sizing: border-box; }
        button { width: 100%; padding: 10px; background: #28a745; color: white; border: none; cursor: pointer; }
        button:hover { background: #218838; }
        .error { color: red; }
    </style>
</head>
<body>
    <h1>Register</h1>
    <form method="POST" action="/register">
        <input type="text" name="username" placeholder="Username" required>
        <input type="email" name="email" placeholder="Email" required>
        <input type="password" name="password" placeholder="Password (min 8 characters)" required>
        <button type="submit">Register</button>
    </form>
    <p>Already have an account? <a href="/login">Login</a></p>
</body>
</html>'

	return ctx.html(200, html)
}
