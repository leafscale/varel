/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/health.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Health check endpoints for monitoring and orchestration

******************************************************************************/

module middleware

import http
import time
import json

// HealthCheckConfig configures health check behavior
pub struct HealthCheckConfig {
pub:
	health_path string = '/health' // Liveness probe path
	ready_path  string = '/ready'  // Readiness probe path
	// Custom readiness check function (return true if ready)
	readiness_check fn () bool = default_readiness_check
}

// HealthResponse is the JSON structure returned by health endpoints
struct HealthResponse {
	status    string @[json: 'status']
	timestamp string @[json: 'timestamp']
}

// default_readiness_check always returns true (override for custom checks)
fn default_readiness_check() bool {
	return true
}

// ========================================
// v0.2.0: Struct-Based Health Middleware
// ========================================

// HealthMiddleware handles health check endpoints for monitoring
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct HealthMiddleware {
	config HealthCheckConfig
}

// new_health_middleware creates a new health check middleware
pub fn new_health_middleware(config HealthCheckConfig) &HealthMiddleware {
	return &HealthMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - handles /health and /ready endpoints
pub fn (mut mw HealthMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	path := ctx.req.path

	// Handle /health (liveness probe)
	if path.starts_with(mw.config.health_path) {
		mut resp := http.new_response()
		resp.status_code = 200
		resp.body = json.encode(HealthResponse{
			status: 'ok'
			timestamp: time.now().format_rfc3339()
		})
		resp.headers.set(.content_type, 'application/json; charset=utf-8')
		return resp
	}

	// Handle /ready (readiness probe)
	if path.starts_with(mw.config.ready_path) {
		is_ready := mw.config.readiness_check()
		status_code := if is_ready { 200 } else { 503 }
		status_text := if is_ready { 'ready' } else { 'not ready' }

		mut resp := http.new_response()
		resp.status_code = status_code
		resp.body = json.encode(HealthResponse{
			status: status_text
			timestamp: time.now().format_rfc3339()
		})
		resp.headers.set(.content_type, 'application/json; charset=utf-8')
		return resp
	}

	// Not a health check endpoint, pass through
	return next(mut ctx)
}

