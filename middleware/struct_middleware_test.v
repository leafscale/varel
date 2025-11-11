/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/struct_middleware_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Tests for v0.2.0 struct-based middleware implementing IMiddleware

******************************************************************************/

module middleware

import http
import net.http as vhttp
import time

// ========================================
// Helper Functions
// ========================================

fn create_test_ctx() http.Context {
	vreq := &vhttp.Request{
		method: .get
		url: 'http://localhost/'
		data: ''
		header: vhttp.new_header()
	}
	return http.new_context(vreq)
}

fn create_post_ctx(form_data map[string]string) http.Context {
	mut header := vhttp.new_header()
	header.add_custom('Content-Type', 'application/x-www-form-urlencoded') or { panic(err) }

	mut form_parts := []string{}
	for key, value in form_data {
		form_parts << '${key}=${value}'
	}
	form_body := form_parts.join('&')

	vreq := &vhttp.Request{
		method: .post
		url: 'http://localhost/'
		data: form_body
		header: header
	}
	return http.new_context(vreq)
}

fn create_ctx_with_header(header_name string, header_value string) http.Context {
	mut header := vhttp.new_header()
	header.add_custom(header_name, header_value) or { panic(err) }

	vreq := &vhttp.Request{
		method: .get
		url: 'http://localhost/'
		data: ''
		header: header
	}
	return http.new_context(vreq)
}

// ========================================
// Logger Middleware Tests
// ========================================

fn test_struct_logger_middleware_dev_format() {
	mut mw := new_logger_middleware(LoggerConfig{
		format: 'dev'
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	mut ctx := create_test_ctx()
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'OK'
}

fn test_struct_logger_middleware_skip_paths() {
	mut mw := new_logger_middleware(LoggerConfig{
		format: 'dev'
		skip_paths: ['/health', '/metrics']
	})

	handler := fn (mut ctx http.Context) http.Response {
		ctx.set('handler_called', 'yes')
		return ctx.text(200, 'OK')
	}

	// Test with normal path - should log
	mut ctx1 := create_test_ctx()
	resp1 := mw.handle(mut ctx1, handler)
	assert resp1.status_code == 200
	assert ctx1.get('handler_called') == 'yes'
}

// ========================================
// Recovery Middleware Tests
// ========================================

fn test_struct_recovery_middleware() {
	mut mw := new_recovery_middleware(RecoveryConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	mut ctx := create_test_ctx()
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'OK'
}

// ========================================
// CORS Middleware Tests
// ========================================

fn test_struct_cors_middleware_allowed_origin() {
	mut mw := new_cors_middleware(CORSConfig{
		allowed_origins: ['http://localhost:3000']
		allowed_methods: ['GET', 'POST']
		allowed_headers: ['Content-Type']
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	mut ctx := create_ctx_with_header('Origin', 'http://localhost:3000')
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
}

fn test_struct_cors_middleware_preflight() {
	mut mw := new_cors_middleware(CORSConfig{
		allowed_origins: ['http://localhost:3000']
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'should not reach here')
	}

	// Create OPTIONS request for preflight
	mut header := vhttp.new_header()
	header.add_custom('Origin', 'http://localhost:3000') or { panic(err) }

	vreq := &vhttp.Request{
		method: .options
		url: 'http://localhost/'
		data: ''
		header: header
	}
	mut ctx := http.new_context(vreq)
	resp := mw.handle(mut ctx, handler)

	// Preflight should return 204
	assert resp.status_code == 204
}

// ========================================
// Request ID Middleware Tests
// ========================================

fn test_struct_request_id_middleware_generates_id() {
	mut mw := new_request_id_middleware(RequestIDConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		req_id := ctx.get(request_id_key)
		assert req_id != ''
		return ctx.text(200, req_id)
	}

	mut ctx := create_test_ctx()
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body != ''  // Should have generated an ID
}

fn test_struct_request_id_middleware_uses_existing() {
	mut mw := new_request_id_middleware(RequestIDConfig{
		header: 'X-Request-ID'
	})

	handler := fn (mut ctx http.Context) http.Response {
		req_id := ctx.get(request_id_key)
		return ctx.text(200, req_id)
	}

	mut ctx := create_ctx_with_header('X-Request-ID', 'existing-id-12345')
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'existing-id-12345'
}

// ========================================
// Health Middleware Tests
// ========================================

fn test_struct_health_middleware_health_endpoint() {
	mut mw := new_health_middleware(HealthCheckConfig{
		health_path: '/health'
		ready_path: '/ready'
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'should not reach here')
	}

	// Create request to /health
	vreq := &vhttp.Request{
		method: .get
		url: 'http://localhost/health'
		data: ''
		header: vhttp.new_header()
	}
	mut ctx := http.new_context(vreq)
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body.contains('ok')
}

fn test_struct_health_middleware_ready_endpoint() {
	mut mw := new_health_middleware(HealthCheckConfig{
		ready_path: '/ready'
		readiness_check: fn () bool {
			return true
		}
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'should not reach here')
	}

	// Create request to /ready
	vreq := &vhttp.Request{
		method: .get
		url: 'http://localhost/ready'
		data: ''
		header: vhttp.new_header()
	}
	mut ctx := http.new_context(vreq)
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body.contains('ready')
}

fn test_struct_health_middleware_ready_not_ready() {
	mut mw := new_health_middleware(HealthCheckConfig{
		ready_path: '/ready'
		readiness_check: fn () bool {
			return false  // Not ready
		}
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'should not reach here')
	}

	vreq := &vhttp.Request{
		method: .get
		url: 'http://localhost/ready'
		data: ''
		header: vhttp.new_header()
	}
	mut ctx := http.new_context(vreq)
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 503  // Service Unavailable
	assert resp.body.contains('not ready')
}

// ========================================
// Method Override Middleware Tests
// ========================================

fn test_struct_method_override_post_to_put() {
	mut mw := new_method_override_middleware(MethodOverrideConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		method := ctx.method()
		return ctx.text(200, method)
	}

	mut ctx := create_post_ctx({'_method': 'PUT'})
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'PUT'
	assert ctx.get('original_method') == 'POST'
}

fn test_struct_method_override_invalid_method() {
	mut mw := new_method_override_middleware(MethodOverrideConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		method := ctx.method()
		return ctx.text(200, method)
	}

	mut ctx := create_post_ctx({'_method': 'INVALID'})
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'POST'  // Should remain POST
}

fn test_struct_method_override_custom_param_name() {
	mut mw := new_method_override_middleware(MethodOverrideConfig{
		param_name: '_http_method'
	})

	handler := fn (mut ctx http.Context) http.Response {
		method := ctx.method()
		return ctx.text(200, method)
	}

	mut ctx := create_post_ctx({'_http_method': 'DELETE'})
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'DELETE'
}

// ========================================
// Rate Limit Middleware Tests
// ========================================

fn test_struct_rate_limit_middleware_allows_requests() {
	mut mw := new_rate_limit_middleware(RateLimitConfig{
		requests_per_window: 10
		window_duration: time.minute
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	// First request should be allowed
	mut ctx1 := create_test_ctx()
	resp1 := mw.handle(mut ctx1, handler)
	assert resp1.status_code == 200

	// Second request should also be allowed
	mut ctx2 := create_test_ctx()
	resp2 := mw.handle(mut ctx2, handler)
	assert resp2.status_code == 200
}

fn test_struct_rate_limit_middleware_limits_requests() {
	mut mw := new_rate_limit_middleware(RateLimitConfig{
		requests_per_window: 2
		window_duration: time.minute
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	// First request - allowed
	mut ctx1 := create_test_ctx()
	resp1 := mw.handle(mut ctx1, handler)
	assert resp1.status_code == 200

	// Second request - allowed
	mut ctx2 := create_test_ctx()
	resp2 := mw.handle(mut ctx2, handler)
	assert resp2.status_code == 200

	// Third request - should be rate limited
	mut ctx3 := create_test_ctx()
	resp3 := mw.handle(mut ctx3, handler)
	assert resp3.status_code == 429  // Too Many Requests
}

// ========================================
// CSRF Middleware Tests
// ========================================

fn test_struct_csrf_middleware_safe_methods() {
	mut mw := new_csrf_middleware(CSRFConfig{
		secret: 'test-secret-key-32-characters!'
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'OK')
	}

	// GET request should pass through (safe method)
	mut ctx := create_test_ctx()
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body == 'OK'
}

// ========================================
// Compression Middleware Tests
// ========================================

fn test_struct_compression_middleware_no_accept_encoding() {
	mut mw := new_compression_middleware(CompressionConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'x'.repeat(2000))  // 2KB of data
	}

	// Request without Accept-Encoding: gzip should not compress
	mut ctx := create_test_ctx()
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	assert resp.body.len == 2000  // Uncompressed
}

fn test_struct_compression_middleware_with_gzip() {
	mut mw := new_compression_middleware(CompressionConfig{
		min_size: 1024
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'x'.repeat(2000))  // 2KB of data
	}

	mut ctx := create_ctx_with_header('Accept-Encoding', 'gzip')
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	// Response should be compressed (smaller than original)
	assert resp.body.len < 2000
}

fn test_struct_compression_middleware_min_size() {
	mut mw := new_compression_middleware(CompressionConfig{
		min_size: 1024
	})

	handler := fn (mut ctx http.Context) http.Response {
		return ctx.text(200, 'small')  // Only 5 bytes
	}

	mut ctx := create_ctx_with_header('Accept-Encoding', 'gzip')
	resp := mw.handle(mut ctx, handler)

	assert resp.status_code == 200
	// Should not compress (below min_size)
	assert resp.body == 'small'
}

// ========================================
// Integration Test: Multiple Struct Middleware
// ========================================

fn test_struct_middleware_chain() {
	// Create multiple struct-based middleware
	mut logger := new_logger_middleware(LoggerConfig{ format: 'dev' })
	mut recovery := new_recovery_middleware(RecoveryConfig{})
	mut request_id := new_request_id_middleware(RequestIDConfig{})

	handler := fn (mut ctx http.Context) http.Response {
		// Check that request ID was added
		req_id := ctx.get(request_id_key)
		assert req_id != ''
		return ctx.text(200, 'OK')
	}

	// Build chain: logger -> recovery -> request_id -> handler
	wrapped := fn [mut request_id, handler] (mut ctx http.Context) http.Response {
		return request_id.handle(mut ctx, handler)
	}

	wrapped2 := fn [mut recovery, wrapped] (mut ctx http.Context) http.Response {
		return recovery.handle(mut ctx, wrapped)
	}

	wrapped3 := fn [mut logger, wrapped2] (mut ctx http.Context) http.Response {
		return logger.handle(mut ctx, wrapped2)
	}

	mut ctx := create_test_ctx()
	resp := wrapped3(mut ctx)

	assert resp.status_code == 200
	assert resp.body == 'OK'
}
