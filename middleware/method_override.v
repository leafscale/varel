/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/method_override.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: HTTP Method Override middleware for HTML forms
             Enables PUT, PATCH, DELETE via POST + _method parameter

******************************************************************************/

module middleware

import http

// MethodOverrideConfig configures the method override middleware
pub struct MethodOverrideConfig {
pub:
	// List of HTTP methods allowed for override (default: PUT, PATCH, DELETE)
	allowed_methods []string = ['PUT', 'PATCH', 'DELETE']

	// Form parameter name to check (default: _method)
	param_name string = '_method'

	// HTTP header name to check (default: X-HTTP-Method-Override)
	header_name string = 'X-HTTP-Method-Override'
}

// ========================================
// v0.2.0: Struct-Based Method Override Middleware
// ========================================

// MethodOverrideMiddleware allows HTML forms to simulate PUT, PATCH, DELETE
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct MethodOverrideMiddleware {
	config MethodOverrideConfig
}

// new_method_override_middleware creates a new method override middleware
pub fn new_method_override_middleware(config MethodOverrideConfig) &MethodOverrideMiddleware {
	return &MethodOverrideMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - overrides HTTP method for HTML forms
pub fn (mut mw MethodOverrideMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Only process POST requests
	// This is a security measure - we don't want GET requests
	// to be overridden to DELETE, for example
	if !ctx.is_post() {
		return next(mut ctx)
	}

	// Skip multipart/form-data requests (file uploads)
	// Method override only works with application/x-www-form-urlencoded
	content_type := ctx.header('Content-Type')
	if content_type.starts_with('multipart/form-data') {
		return next(mut ctx)
	}

	// Try to get override method from form parameter first
	mut override_method := ctx.form(mw.config.param_name)

	// If not in form, check HTTP header
	if override_method == '' {
		override_method = ctx.header(mw.config.header_name)
	}

	// If no override specified, pass through
	if override_method == '' {
		return next(mut ctx)
	}

	// Normalize to uppercase
	override_method = override_method.to_upper()

	// Validate method is in allowed list
	if !is_method_allowed(override_method, mw.config.allowed_methods) {
		// Invalid method - log and pass through as POST
		eprintln('[method_override] Invalid method override: ${override_method}')
		return next(mut ctx)
	}

	// Store original method for debugging/logging
	ctx.set('original_method', ctx.req.method)

	// Override the request method
	ctx.req.method = override_method

	// Continue with overridden method
	return next(mut ctx)
}

// is_method_allowed checks if the method is in the allowed list
fn is_method_allowed(method string, allowed []string) bool {
	for allowed_method in allowed {
		if method == allowed_method {
			return true
		}
	}
	return false
}
