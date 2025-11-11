/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: examples/middleware_integration/main.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Integration test demonstrating all struct-based middleware

******************************************************************************/

module main

import app
import middleware
import http
import time

fn main() {
	println('===========================================')
	println('Varel Middleware Integration Test')
	println('===========================================')
	println('')

	// Create app
	mut application := app.new_app(app.AppConfig{
		name: 'Middleware Integration Test'
		env: 'development'
	})

	// ========================================
	// Configure all struct-based middleware
	// ========================================

	println('Configuring middleware chain:')

	// 1. Logger - Logs all requests
	println('  1. Logger (dev format)')
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{
		format: 'dev'
		skip_paths: ['/health']
	})
	application.use_middleware(logger)

	// 2. Recovery - Catches panics
	println('  2. Recovery (error handling)')
	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	application.use_middleware(recovery)

	// 3. Request ID - Adds unique ID to each request
	println('  3. Request ID (tracking)')
	mut request_id := middleware.new_request_id_middleware(middleware.RequestIDConfig{
		header: 'X-Request-ID'
	})
	application.use_middleware(request_id)

	// 4. CORS - Cross-Origin Resource Sharing
	println('  4. CORS (cross-origin requests)')
	mut cors := middleware.new_cors_middleware(middleware.CORSConfig{
		allowed_origins: ['http://localhost:3000', 'http://localhost:8080']
		allowed_methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH']
		allowed_headers: ['Content-Type', 'Authorization']
		max_age: 3600
	})
	application.use_middleware(cors)

	// 5. Compression - Gzip response compression
	println('  5. Compression (gzip)')
	mut compression := middleware.new_compression_middleware(middleware.CompressionConfig{
		level: 6
		min_size: 1024
	})
	application.use_middleware(compression)

	// 6. Rate Limit - Limit requests per IP
	println('  6. Rate Limit (100 req/min per IP)')
	mut rate_limit := middleware.new_rate_limit_middleware(middleware.RateLimitConfig{
		requests_per_window: 100
		window_duration: time.minute
		message: 'Rate limit exceeded. Please try again later.'
	})
	application.use_middleware(rate_limit)

	// 7. Method Override - Allow PUT/PATCH/DELETE via POST
	println('  7. Method Override (HTML forms)')
	mut method_override := middleware.new_method_override_middleware(middleware.MethodOverrideConfig{})
	application.use_middleware(method_override)

	// 8. Health Check - /health and /ready endpoints
	println('  8. Health Check (/health, /ready)')
	mut health := middleware.new_health_middleware(middleware.HealthCheckConfig{
		health_path: '/health'
		ready_path: '/ready'
		readiness_check: fn () bool {
			// Always ready for this demo
			return true
		}
	})
	application.use_middleware(health)

	println('')
	println('All 8 middleware configured successfully!')
	println('')

	// ========================================
	// Define routes
	// ========================================

	// Home - Simple text response
	application.get('/', fn (mut ctx http.Context) http.Response {
		req_id := ctx.get(middleware.request_id_key)
		return ctx.text(200, 'Middleware Integration Test\nRequest ID: ${req_id}')
	})

	// JSON endpoint - Tests compression
	application.get('/api/data', fn (mut ctx http.Context) http.Response {
		data := {
			'message': 'This is a JSON response that will be compressed'
			'items': ['item1', 'item2', 'item3', 'item4', 'item5']
			'count': 5
			'timestamp': time.now().unix_time()
		}
		return ctx.json(200, data)
	})

	// Large response - Tests compression
	application.get('/large', fn (mut ctx http.Context) http.Response {
		// Generate 5KB of text (will be compressed)
		large_text := 'x'.repeat(5000)
		return ctx.text(200, large_text)
	})

	// Rate limit test - Can be used to test rate limiting
	application.get('/test-rate-limit', fn (mut ctx http.Context) http.Response {
		return ctx.json(200, {
			'message': 'If you see this, you are not rate limited'
			'timestamp': time.now().unix_time()
		})
	})

	// Method override test - Tests POST -> PUT conversion
	application.post('/method-override-test', fn (mut ctx http.Context) http.Response {
		method := ctx.method()
		original := ctx.get('original_method')
		return ctx.json(200, {
			'method': method
			'original_method': original
		})
	})

	application.put('/method-override-test', fn (mut ctx http.Context) http.Response {
		return ctx.json(200, {
			'message': 'PUT method received (via method override)'
			'method': ctx.method()
		})
	})

	// ========================================
	// Start server
	// ========================================

	println('===========================================')
	println('Server starting on http://localhost:8080')
	println('===========================================')
	println('')
	println('Available endpoints:')
	println('  GET  /              - Home page')
	println('  GET  /health        - Health check')
	println('  GET  /ready         - Readiness check')
	println('  GET  /api/data      - JSON response (compressed)')
	println('  GET  /large         - Large text (compressed)')
	println('  GET  /test-rate-limit - Rate limit test')
	println('  POST /method-override-test - Method override test')
	println('')
	println('Test commands:')
	println('  curl http://localhost:8080/')
	println('  curl http://localhost:8080/health')
	println('  curl -H "Accept-Encoding: gzip" http://localhost:8080/large')
	println('  curl -X POST -d "_method=PUT" http://localhost:8080/method-override-test')
	println('')

	application.listen(8080)
}
