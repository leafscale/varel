module main

import http
import router
import middleware
import session
import auth
import vareldb

fn main() {
	println('Starting Varel Authentication Test Server...')

	// Database configuration
	db_config := vareldb.Config{
		host: 'localhost'
		port: 5432
		database: 'varel_dev'
		user: 'postgres'
		password: ''
	}

	// Connect to database
	mut database := vareldb.connect(db_config) or {
		eprintln('Failed to connect to database: ${err}')
		return
	}
	defer {
		database.close() or {}
	}

	// Session configuration
	session_config := session.Config{
		storage: .cookie
		secret_key: 'test-secret-key-change-in-production-please-make-it-long'
		cookie_name: 'varel_session'
		max_age: 3600 // 1 hour
		secure: false // Allow HTTP for testing
		http_only: true
		same_site: .lax
	}

	// Create session middleware
	session_mw := session.new_middleware(session_config)

	// Create authentication middleware
	auth_mw := middleware.new_auth_middleware(database, '/login')

	// Create router
	mut r := router.new_router()

	// Public routes
	r.get('/', fn (mut ctx http.Context) http.Response {
		html := '
			<!DOCTYPE html>
			<html>
			<head><title>Varel Auth Test</title></head>
			<body>
				<h1>Varel Authentication Test</h1>
				<p>Welcome to the authentication test page!</p>
				<ul>
					<li><a href="/login">Login</a></li>
					<li><a href="/dashboard">Dashboard (requires auth)</a></li>
				</ul>
			</body>
			</html>
		'
		return ctx.html(html)
	})

	// Login form
	r.get('/login', fn (mut ctx http.Context) http.Response {
		html := '
			<!DOCTYPE html>
			<html>
			<head><title>Login</title></head>
			<body>
				<h1>Login</h1>
				<form method="POST" action="/login">
					<p>
						<label>Username: <input type="text" name="username" required></label>
					</p>
					<p>
						<label>Password: <input type="password" name="password" required></label>
					</p>
					<p>
						<button type="submit">Login</button>
					</p>
				</form>
				<p><a href="/">Back to home</a></p>
			</body>
			</html>
		'
		return ctx.html(html)
	})

	// Login handler (needs database access)
	r.post('/login', fn [mut database] (mut ctx http.Context) http.Response {
		username := ctx.form('username')
		password := ctx.form('password')

		// Authenticate user
		user := auth.authenticate(mut database, username, password) or {
			html := '
				<!DOCTYPE html>
				<html>
				<head><title>Login Failed</title></head>
				<body>
					<h1>Login Failed</h1>
					<p style="color: red;">Invalid username or password</p>
					<p><a href="/login">Try again</a></p>
				</body>
				</html>
			'
			return ctx.html(html)
		}

		// Set user in session
		ctx.set_user(user.id)

		// Redirect to dashboard
		return ctx.redirect_temporary('/dashboard')
	})

	// Logout handler
	r.post('/logout', fn (mut ctx http.Context) http.Response {
		ctx.session_clear()
		return ctx.redirect_temporary('/')
	})

	// Protected route (requires authentication)
	r.get('/dashboard', auth_mw.require_auth(), fn (mut ctx http.Context) http.Response {
		username := ctx.current_username()
		email := ctx.current_email()

		html := '
			<!DOCTYPE html>
			<html>
			<head><title>Dashboard</title></head>
			<body>
				<h1>Dashboard</h1>
				<p>Welcome, <strong>${username}</strong>!</p>
				<p>Email: ${email}</p>
				<form method="POST" action="/logout">
					<button type="submit">Logout</button>
				</form>
			</body>
			</html>
		'
		return ctx.html(html)
	})

	// Create server with session middleware
	mut server := http.new_server(r)
	server.use(session_mw)

	// Start server
	println('Server running at http://localhost:8080')
	println('- Home: http://localhost:8080/')
	println('- Login: http://localhost:8080/login')
	println('- Dashboard: http://localhost:8080/dashboard (requires auth)')
	println('')
	println('Press Ctrl+C to stop')

	server.listen(8080) or {
		eprintln('Failed to start server: ${err}')
	}
}
