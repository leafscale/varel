module main

import app
import auth
import vareldb
import http
import middleware
import session

fn main() {
	println('===== Varel Session & Authentication Demo =====')
	println('')

	// Setup database connection
	db_config := vareldb.Config{
		host: 'localhost'
		port: 5432
		database: 'varel_dev'
		user: 'postgres'
		password: ''
	}

	mut database := vareldb.connect(db_config) or {
		eprintln('Failed to connect to database: ${err}')
		eprintln('Please ensure PostgreSQL is running and database exists.')
		exit(1)
	}
	defer {
		database.close() or {}
	}

	println('✓ Connected to database')

	// Setup session configuration (PostgreSQL-backed sessions)
	// Cookie contains session ID only - all data stored in PostgreSQL sessions table
	session_config := session.Config{
		cookie_name: 'varel_session'
		max_age: 3600  // 1 hour
		secure: false  // Set to true in production with HTTPS
		http_only: true
		same_site: .lax
		path: '/'
		domain: ''
		db_conn: unsafe { &database }  // Database connection required
	}

	// Create application
	mut a := app.new('auth_demo')

	// Add middleware
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{})
	a.use_middleware(logger)

	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	a.use_middleware(recovery)

	// Session middleware (PostgreSQL-backed with JSONB storage)
	mut session_mw := middleware.new_session_middleware(session_config, mut database) or {
		eprintln('Failed to create session middleware: ${err}')
		eprintln('Please run: varel db migrate')
		exit(1)
	}
	a.use_middleware(session_mw)

	// Routes
	// Home page (public)
	a.get('/', fn (mut ctx http.Context) http.Response {
		user_id := ctx.session_get('__session_user_id') or { '' }

		html := if user_id != '' {
			'
			<!DOCTYPE html>
			<html>
			<head><title>Home - Auth Demo</title></head>
			<body>
				<h1>Welcome!</h1>
				<p>You are logged in as user ID: ${user_id}</p>
				<p><a href="/dashboard">Go to Dashboard</a></p>
				<p><a href="/logout">Logout</a></p>
			</body>
			</html>
			'
		} else {
			'
			<!DOCTYPE html>
			<html>
			<head><title>Home - Auth Demo</title></head>
			<body>
				<h1>Welcome to Varel Auth Demo</h1>
				<p>This demo shows PostgreSQL-backed session management</p>
				<p>Sessions stored as JSONB in database - unlimited size, queryable, survives restarts</p>
				<ul>
					<li><a href="/login">Login</a></li>
					<li><a href="/register">Register</a></li>
				</ul>
			</body>
			</html>
			'
		}

		return ctx.html(200, html)
	}) or { panic(err) }

	// Login page (GET)
	a.get('/login', fn (mut ctx http.Context) http.Response {
		return auth.handle_login_page(mut ctx)
	}) or { panic(err) }

	// Login handler (POST)
	a.post('/login', fn [mut database] (mut ctx http.Context) http.Response {
		return auth.handle_login(mut ctx, mut database)
	}) or { panic(err) }

	// Register page (GET)
	a.get('/register', fn (mut ctx http.Context) http.Response {
		return auth.handle_register_page(mut ctx)
	}) or { panic(err) }

	// Register handler (POST)
	a.post('/register', fn [mut database] (mut ctx http.Context) http.Response {
		return auth.handle_register(mut ctx, mut database)
	}) or { panic(err) }

	// Dashboard (protected)
	a.get('/dashboard', fn (mut ctx http.Context) http.Response {
		// Check if authenticated
		user_id_str := ctx.session_get('__session_user_id') or {
			return ctx.redirect_temporary('/login')
		}

		html := '
		<!DOCTYPE html>
		<html>
		<head><title>Dashboard - Auth Demo</title></head>
		<body>
			<h1>Dashboard</h1>
			<p>Welcome! You are logged in as user ID: ${user_id_str}</p>
			<p>This page is protected and requires authentication.</p>
			<p><a href="/">Home</a> | <a href="/logout">Logout</a></p>
		</body>
		</html>
		'

		return ctx.html(200, html)
	}) or { panic(err) }

	// Logout handler
	a.get('/logout', fn (mut ctx http.Context) http.Response {
		return auth.handle_logout(mut ctx)
	}) or { panic(err) }

	// Start server
	port := ':8080'
	println('')
	println('🚀 Starting server on http://localhost${port}')
	println('   Home: http://localhost${port}/')
	println('   Login: http://localhost${port}/login')
	println('   Register: http://localhost${port}/register')
	println('')
	println('Press Ctrl+C to stop')
	println('')

	a.listen(port)
}
