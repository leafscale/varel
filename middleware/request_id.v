/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/request_id.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Request ID middleware for tracking requests

******************************************************************************/

module middleware

import http
import rand
import time

pub const request_id_header = 'X-Request-ID'
pub const request_id_key = 'request_id'

pub struct RequestIDConfig {
pub:
	header    string = request_id_header
	generator ?fn () string
}

// ========================================
// v0.2.0: Struct-Based Request ID Middleware
// ========================================

// RequestIDMiddleware adds unique request IDs for tracking
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct RequestIDMiddleware {
	config RequestIDConfig
}

// new_request_id_middleware creates a new request ID middleware
pub fn new_request_id_middleware(config RequestIDConfig) &RequestIDMiddleware {
	return &RequestIDMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - adds unique request ID
pub fn (mut mw RequestIDMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Check for existing request ID in header
	mut id := ctx.header(mw.config.header)

	// Generate new ID if not present
	if id == '' {
		if generator := mw.config.generator {
			id = generator()
		} else {
			id = generate_request_id()
		}
	}

	// Store in context for handler access
	ctx.set(request_id_key, id)

	// Call next handler
	mut resp := next(mut ctx)

	// Add to response headers
	resp = resp.header(mw.config.header, id)

	return resp
}


// generate_request_id generates a simple request ID
// Format: timestamp-random (e.g., 1234567890-abc123)
fn generate_request_id() string {
	timestamp := time.now().unix()
	random := rand.string(8)
	return '${timestamp}-${random}'
}
