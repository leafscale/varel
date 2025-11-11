/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/handler.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: VarelHandler bridges V's Handler interface to our Router

******************************************************************************/

module server

import net.http as vhttp
import http
import router

// VarelHandler bridges V's Handler interface to our Router
pub struct VarelHandler {
pub mut:
	router &router.Router
}

// new_handler creates a new VarelHandler
pub fn new_handler(r &router.Router) VarelHandler {
	return VarelHandler{
		router: r
	}
}

// Implement V's Handler interface
pub fn (mut h VarelHandler) handle(req vhttp.Request) vhttp.Response {
	// Create our Context from V's Request (with renderer and DB if available)
	mut ctx := if !isnil(h.router.renderer) && h.router.has_db {
		// Both renderer and DB available
		ctx_temp := http.new_context_with_db(&req, h.router.renderer, h.router.db)
		ctx_temp
	} else if !isnil(h.router.renderer) {
		http.new_context_with_renderer(&req, h.router.renderer)
	} else {
		http.new_context(&req)
	}

	// Parse URL to get path
	path := extract_path(req.url)

	// Determine effective HTTP method (handle method override for HTML forms)
	effective_method := get_effective_method(&req)

	// Match route using effective method (may be overridden from POST)
	result := h.router.match_route(effective_method, path)

	if !result.matched {
		// No route found - return 404 with error page
		mut resp_404 := http.new_response()
		resp_404.status_code = 404
		resp_404.body = http.error_page(404, 'The page you are looking for could not be found.')
		resp_404.headers.set(.content_type, 'text/html; charset=utf-8')
		return resp_404.to_vhttp()
	}

	// Get handler (use effective method to get from correct tree)
	handler := h.router.get_handler(effective_method, result.handler_id) or {
		// Handler not found - return 500 with error page
		mut resp_500 := http.new_response()
		resp_500.status_code = 500
		resp_500.body = http.error_page(500, 'An unexpected error occurred while processing your request.')
		resp_500.headers.set(.content_type, 'text/html; charset=utf-8')
		return resp_500.to_vhttp()
	}

	// Store original method in context if it was overridden
	if effective_method != req.method.str() {
		ctx.set('original_method', req.method.str())
		// Update context's request method so handler sees the overridden method
		ctx.req.method = effective_method
	}

	// Set route parameters
	ctx.params = result.params.clone()

	// Call handler
	resp := handler(mut ctx)

	// Convert our Response to V's Response
	return resp.to_vhttp()
}

// extract_path extracts the path from a URL string
fn extract_path(url string) string {
	// Simple path extraction - just take everything before ? or #
	mut path := url

	// Remove query string
	if query_idx := path.index('?') {
		path = path[..query_idx]
	}

	// Remove fragment
	if fragment_idx := path.index('#') {
		path = path[..fragment_idx]
	}

	// Ensure it starts with /
	if !path.starts_with('/') {
		path = '/' + path
	}

	return path
}

// get_effective_method determines the effective HTTP method for routing
// Implements method override for HTML forms (POST + _method parameter or header)
// This MUST happen before route matching to ensure the correct route is found
fn get_effective_method(req &vhttp.Request) string {
	method := req.method.str()

	// Only override POST requests (security requirement)
	if method != 'POST' {
		return method
	}

	// Note: This code path is only used when NOT using picoev (e.g., in tests with V's http.Server)
	// In production with picoev, method override happens in picoev_adapter.v before routing

	// Try to get override method from form parameter first (_method)
	// Parse form data to look for _method parameter
	if req.data.len > 0 {
		// Look for _method= in the body (case-sensitive)
		if idx := req.data.index('_method=') {
			// Extract the value after _method=
			value_start := idx + '_method='.len
			mut value_end := req.data.len

			// Find the end of the value (either & or end of string)
			if amp_idx := req.data.index_after('&', value_start) {
				value_end = amp_idx
			}

			// Extract and validate the method
			if value_end > value_start {
				override_method := req.data[value_start..value_end].to_upper()
				// Validate method is allowed (PUT, PATCH, DELETE)
				if override_method in ['PUT', 'PATCH', 'DELETE'] {
					return override_method
				}
			}
		}
	}

	// If not in form, check HTTP header (X-HTTP-Method-Override)
	if override_header := req.header.get_custom('X-HTTP-Method-Override') {
		override_method := override_header.to_upper()
		// Validate method is allowed (PUT, PATCH, DELETE)
		if override_method in ['PUT', 'PATCH', 'DELETE'] {
			return override_method
		}
	}

	// No override - return original method
	return method
}
