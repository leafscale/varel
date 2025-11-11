/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: examples/middleware_example.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Example demonstrating middleware usage

******************************************************************************/

module main

import http
import router
import middleware
import staticfs

fn main() {
	// Create router
	mut r := router.new_router()

	// Register global middleware (applies to all routes)
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{})
	r.use_middleware(logger)

	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	r.use_middleware(recovery)

	mut request_id := middleware.new_request_id_middleware(middleware.RequestIDConfig{})
	r.use_middleware(request_id)

	// Basic routes
	r.get('/', fn (mut ctx http.Context) http.Response {
		return ctx.html(200, '<h1>Welcome to Varel!</h1><p>Request ID: ${ctx.get('request_id')}</p>')
	}) or { panic(err) }

	r.get('/hello/:name', fn (mut ctx http.Context) http.Response {
		name := ctx.param('name')
		return ctx.text(200, 'Hello, ${name}!')
	}) or { panic(err) }

	// API group with CORS middleware
	mut api := r.group('/api')

	mut cors_mw := middleware.new_cors_middleware(middleware.CORSConfig{})
	api.use_middleware(cors_mw)

	api.get('/users', fn (mut ctx http.Context) http.Response {
		users := [
			{'id': '1', 'name': 'Alice'},
			{'id': '2', 'name': 'Bob'},
		]
		return ctx.json_response(200, users)
	}) or { panic(err) }

	api.post('/users', fn (mut ctx http.Context) http.Response {
		// In real app, parse JSON and save to DB
		return ctx.created({'id': '3', 'name': 'Charlie'})
	}) or { panic(err) }

	// Admin group with custom authentication middleware
	mut admin := r.group('/admin')

	mut auth_mw := new_auth_middleware()
	admin.use_middleware(auth_mw)

	admin.get('/dashboard', fn (mut ctx http.Context) http.Response {
		user := ctx.get('user')
		return ctx.html(200, '<h1>Admin Dashboard</h1><p>Welcome, ${user}!</p>')
	}) or { panic(err) }

	// Static file serving
	r.get('/static/*path', staticfs.file_server(staticfs.StaticConfig{
		root: './public'
		max_age: 3600 // 1 hour cache
		enable_etag: true
	})) or { panic(err) }

	println('Server starting on http://localhost:8080')
	println('Available routes:')
	println('  GET  /')
	println('  GET  /hello/:name')
	println('  GET  /api/users')
	println('  POST /api/users')
	println('  GET  /admin/dashboard (requires auth)')
	println('  GET  /static/* (serves from ./public)')

	// In a real app, you would start the server here
	// server.listen_and_serve(':8080', r) or { panic(err) }
}

// Custom authentication middleware
struct AuthMiddleware {}

fn new_auth_middleware() &AuthMiddleware {
	return &AuthMiddleware{}
}

pub fn (mut mw AuthMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Check for auth header
	auth := ctx.header('Authorization')
	if auth == '' {
		return ctx.unauthorized('Authentication required')
	}

	// In real app, validate token and extract user
	// For demo, just check for a simple token
	if auth != 'Bearer secret-token' {
		return ctx.forbidden('Invalid credentials')
	}

	// Store user in context for handler
	ctx.set('user', 'admin@example.com')

	// Call next handler
	return next(mut ctx)
}
