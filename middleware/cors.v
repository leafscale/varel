/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/cors.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: CORS (Cross-Origin Resource Sharing) middleware

******************************************************************************/

module middleware

import http

pub struct CORSConfig {
pub:
	allowed_origins   []string = ['*']
	allowed_methods   []string = ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS', 'PATCH']
	allowed_headers   []string = ['*']
	exposed_headers   []string
	max_age           int = 3600
	allow_credentials bool
}

// ========================================
// v0.2.0: Struct-Based CORS Middleware
// ========================================

// CORSMiddleware handles Cross-Origin Resource Sharing headers
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct CORSMiddleware {
	config CORSConfig
}

// new_cors_middleware creates a new CORS middleware
pub fn new_cors_middleware(config CORSConfig) &CORSMiddleware {
	return &CORSMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - adds CORS headers
pub fn (mut mw CORSMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	origin := ctx.header('Origin')

	// Check if origin is allowed
	allowed := is_origin_allowed(origin, mw.config.allowed_origins)

	// Handle preflight OPTIONS request
	if ctx.method() == 'OPTIONS' {
		mut resp := http.new_response()
		resp.status_code = 204

		if allowed {
			resp = add_cors_headers(mut resp, origin, mw.config)
		}

		return resp
	}

	// Call next handler
	mut resp := next(mut ctx)

	// Add CORS headers to response
	if allowed {
		resp = add_cors_headers(mut resp, origin, mw.config)
	}

	return resp
}


// is_origin_allowed checks if the origin is in the allowed list
fn is_origin_allowed(origin string, allowed []string) bool {
	if origin == '' {
		return false
	}

	for allowed_origin in allowed {
		if allowed_origin == '*' {
			return true
		}
		if allowed_origin == origin {
			return true
		}
	}

	return false
}

// add_cors_headers adds CORS headers to the response
fn add_cors_headers(mut resp http.Response, origin string, config CORSConfig) http.Response {
	// Determine origin header value
	origin_value := if config.allowed_origins.len == 1 && config.allowed_origins[0] == '*' {
		'*'
	} else {
		origin
	}

	resp = resp.header('Access-Control-Allow-Origin', origin_value)
	resp = resp.header('Access-Control-Allow-Methods', config.allowed_methods.join(', '))

	// Handle allowed headers
	if config.allowed_headers.len > 0 {
		if config.allowed_headers[0] == '*' {
			// Echo back the requested headers
			resp = resp.header('Access-Control-Allow-Headers', '*')
		} else {
			resp = resp.header('Access-Control-Allow-Headers', config.allowed_headers.join(', '))
		}
	}

	// Exposed headers
	if config.exposed_headers.len > 0 {
		resp = resp.header('Access-Control-Expose-Headers', config.exposed_headers.join(', '))
	}

	// Max age
	if config.max_age > 0 {
		resp = resp.header('Access-Control-Max-Age', config.max_age.str())
	}

	// Credentials
	if config.allow_credentials {
		resp = resp.header('Access-Control-Allow-Credentials', 'true')
	}

	return resp
}
