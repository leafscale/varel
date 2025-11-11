/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/csrf.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: CSRF (Cross-Site Request Forgery) protection middleware

******************************************************************************/

module middleware

import http
import crypto.rand
import crypto.hmac
import crypto.sha256
import encoding.base64

// CSRFConfig configures CSRF protection
pub struct CSRFConfig {
pub:
	secret           string   // Secret key for token generation (required)
	cookie_name      string = '_csrf'
	form_field_name  string = '_csrf_token'
	header_name      string = 'X-CSRF-Token'
	cookie_path      string = '/'
	cookie_domain    string
	cookie_max_age   int = 86400 // 24 hours
	cookie_secure    bool = true  // Require HTTPS
	cookie_http_only bool = true
	cookie_same_site string = 'Strict' // 'Strict', 'Lax', or 'None'
	safe_methods     []string = ['GET', 'HEAD', 'OPTIONS', 'TRACE']
	error_message    string = 'CSRF token validation failed'
}

// ========================================
// v0.2.0: Struct-Based CSRF Middleware
// ========================================

// CSRFMiddleware handles CSRF (Cross-Site Request Forgery) protection
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct CSRFMiddleware {
	config CSRFConfig
}

// new_csrf_middleware creates a new CSRF protection middleware
pub fn new_csrf_middleware(config CSRFConfig) &CSRFMiddleware {
	// Validate config
	if config.secret.len == 0 {
		panic('CSRF middleware requires secret key')
	}

	if config.secret.len < 32 {
		eprintln('Warning: CSRF secret should be at least 32 characters')
	}

	return &CSRFMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - protects against CSRF attacks
pub fn (mut mw CSRFMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	method := ctx.method().to_upper()

	// Check if method is safe (doesn't need CSRF protection)
	if method in mw.config.safe_methods {
		// Generate token for safe requests (for forms)
		ensure_csrf_token(mut ctx, mw.config) or {
			eprintln('CSRF token generation failed: ${err}')
		}
		return next(mut ctx)
	}

	// Verify CSRF token for unsafe methods (POST, PUT, DELETE, etc.)
	if !verify_csrf_token(mut ctx, mw.config) {
		// CSRF validation failed
		return ctx.forbidden(mw.config.error_message)
	}

	// Token valid, proceed
	return next(mut ctx)
}


// ensure_csrf_token generates and sets CSRF token if not present
fn ensure_csrf_token(mut ctx http.Context, config CSRFConfig) ! {
	// Check if token already exists in cookie
	existing_token := ctx.cookie(config.cookie_name)

	if existing_token != '' {
		// Token exists, store in context for template access
		ctx.set('csrf_token', existing_token)
		return
	}

	// Generate new token
	token := generate_csrf_token(config.secret)!

	// Set cookie
	ctx.set_cookie(http.Cookie{
		name: config.cookie_name
		value: token
		path: config.cookie_path
		domain: config.cookie_domain
		max_age: config.cookie_max_age
		secure: config.cookie_secure
		http_only: config.cookie_http_only
		same_site: config.cookie_same_site
	})

	// Store in context for template access
	ctx.set('csrf_token', token)
}

// verify_csrf_token checks if CSRF token is valid
fn verify_csrf_token(mut ctx http.Context, config CSRFConfig) bool {
	// Get token from cookie
	cookie_token := ctx.cookie(config.cookie_name)
	if cookie_token == '' {
		return false
	}

	// Get submitted token (try header first, then form)
	mut submitted_token := ctx.header(config.header_name)

	if submitted_token == '' {
		// Try form field
		submitted_token = ctx.form(config.form_field_name)
	}

	if submitted_token == '' {
		return false
	}

	// Compare tokens (constant-time to prevent timing attacks)
	return constant_time_compare(cookie_token, submitted_token)
}

// generate_csrf_token creates a new CSRF token
fn generate_csrf_token(secret string) !string {
	// Generate random bytes
	random_bytes := rand.bytes(32)!

	// Create HMAC signature
	mac := hmac.new(secret.bytes(), random_bytes, sha256.sum, sha256.block_size)

	// Combine random bytes and signature
	mut token_bytes := []u8{len: random_bytes.len + mac.len}
	copy(mut token_bytes, random_bytes)
	copy(mut token_bytes[random_bytes.len..], mac)

	// Encode as base64
	return base64.url_encode(token_bytes)
}

// constant_time_compare compares two strings in constant time
fn constant_time_compare(a string, b string) bool {
	// Different lengths = not equal
	if a.len != b.len {
		return false
	}

	// XOR all bytes, result should be 0 if equal
	mut result := u8(0)
	for i := 0; i < a.len; i++ {
		result |= a[i] ^ b[i]
	}

	return result == 0
}

// Context helper methods for CSRF
//
// Note: V does not allow defining methods on non-local types like http.Context.
// Use ctx.get('csrf_token') to retrieve the token from the context.
// Use the standalone helper functions csrf_field_html() and csrf_meta_html() for templates.

// Template helper for CSRF token in forms
pub fn csrf_field_html(token string) string {
	if token == '' {
		return ''
	}
	return '<input type="hidden" name="_csrf_token" value="${token}">'
}

// Template helper for CSRF meta tag
pub fn csrf_meta_html(token string) string {
	if token == '' {
		return ''
	}
	return '<meta name="csrf-token" content="${token}">'
}

// Double Submit Cookie pattern (alternative to signed tokens)
pub struct DoubleSubmitConfig {
pub:
	cookie_name     string = '_csrf'
	header_name     string = 'X-CSRF-Token'
	form_field_name string = '_csrf_token'
	cookie_path     string = '/'
	cookie_max_age  int = 86400
	safe_methods    []string = ['GET', 'HEAD', 'OPTIONS', 'TRACE']
}


// generate_random_token creates a random token string
fn generate_random_token() !string {
	random_bytes := rand.bytes(32)!
	return base64.url_encode(random_bytes)
}
