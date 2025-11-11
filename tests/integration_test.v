/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: tests/integration_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Basic integration test for App framework

******************************************************************************/

module main

import leafscale.varel.app
import leafscale.varel.http
import leafscale.varel.middleware

// This is a basic smoke test to verify compilation and structure
// Full integration tests with actual HTTP requests would require
// spawning server in background and making real HTTP calls

fn test_app_creation() {
	mut a := app.new('Test App')
	assert a.name == 'Test App'
	assert a.config.app.name == 'Varel App' // Default config name
}

fn test_app_middleware_registration() {
	mut a := app.new('Test App')

	// Should not panic when adding middleware
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{})
	a.use_middleware(logger)

	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	a.use_middleware(recovery)

	mut request_id := middleware.new_request_id_middleware(middleware.RequestIDConfig{})
	a.use_middleware(request_id)
}

fn test_app_route_registration() {
	mut a := app.new('Test App')

	// Register routes
	a.get('/', handler_test) or { panic(err) }
	a.post('/submit', handler_test) or { panic(err) }
	a.put('/update/:id', handler_test) or { panic(err) }
	a.delete('/delete/:id', handler_test) or { panic(err) }

	// Verify routes were registered
	assert a.router.count_routes() == 4
}

fn test_app_route_groups() {
	mut a := app.new('Test App')

	// Create route group
	mut api := a.group('/api')

	// CORS middleware
	mut cors_mw := middleware.new_cors_middleware(middleware.CORSConfig{})
	api.use_middleware(cors_mw)

	api.get('/users', handler_test) or { panic(err) }
	api.post('/users', handler_test) or { panic(err) }

	// Routes should be registered with prefix
	assert a.router.count_routes() == 2
}

fn test_static_file_route() {
	mut a := app.new('Test App')

	// Register static file handler
	a.static('/assets', './public') or { panic(err) }

	// Should register catch-all route
	assert a.router.count_routes() == 1
}

fn test_config_defaults() {
	mut a := app.new('Test App')

	// Verify default config values
	assert a.config.server.addr == ':8080'
	assert a.config.app.env == 'development'
	assert a.config.static.enabled == true
	assert a.config.static.max_age == 3600
}

// Test handler
fn handler_test(mut ctx http.Context) http.Response {
	return ctx.text(200, 'OK')
}
