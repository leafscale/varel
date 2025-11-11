/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/picoev_adapter.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Adapter layer between picoev and Varel's HTTP types

******************************************************************************/

module server

import picohttpparser
import http
import router
import net.http as vhttp
import net.urllib

// PicoevAdapter bridges picoev's callback interface to Varel's router
pub struct PicoevAdapter {
pub mut:
	router &router.Router
	config AdapterConfig
}

// AdapterConfig configures the picoev adapter
pub struct AdapterConfig {
pub:
	max_request_size  int = 8192
	max_response_size int = 16384
}

// new_adapter creates a new picoev adapter
pub fn new_adapter(r &router.Router, config AdapterConfig) &PicoevAdapter {
	return &PicoevAdapter{
		router: r
		config: config
	}
}

// picoev_callback is the callback function called by picoev for each HTTP request
// This is the bridge between picoev and Varel's routing system
pub fn picoev_callback(data voidptr, req picohttpparser.Request, mut res picohttpparser.Response) {
	adapter := unsafe { &PicoevAdapter(data) }

	// Convert picohttpparser.Request → Varel http.Request
	mut varel_req := adapter.convert_request(req)

	// Route through Varel's radix tree router
	varel_resp := adapter.handle_request(&varel_req)

	// Convert Varel http.Response → picohttpparser.Response and write
	adapter.write_response(mut res, varel_resp)
}

// convert_vhttp_request transforms V's net.http.Request to Varel's http.Request
// This is used by the raw_cb callback which parses headers with http.parse_request_head
fn (a &PicoevAdapter) convert_vhttp_request(req vhttp.Request) http.Request {
	// Extract method string from V's Method enum
	method_str := req.method.str()

	// v0.3.2 FIX: Method override MUST happen before routing (not in middleware)
	// Check for _method parameter in POST request body
	mut effective_method := method_str

	// Only override POST requests
	if method_str == 'POST' && req.data.len > 0 {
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
					effective_method = override_method
					eprintln('[METHOD_OVERRIDE] ${method_str} → ${effective_method} (from body)')
				}
			}
		}
	}

	// Parse path and query string
	path_str := req.url
	mut path := path_str
	mut query_values := urllib.new_values()

	if idx := path_str.index('?') {
		path = path_str[..idx]
		query_str := path_str[idx + 1..]
		// Parse query string using urllib
		query_values = urllib.parse_query(query_str) or { urllib.new_values() }
	}

	// Parse cookies from Cookie header
	mut cookies := map[string]string{}
	cookie_header := req.header.get(.cookie) or { '' }
	if cookie_header != '' {
		cookies = http.parse_cookies(cookie_header)
	}

	// Create Varel request (with effective method)
	return http.Request{
		raw: &req  // Store reference to original V request
		method: effective_method  // Use effective method (may be overridden)
		path: path
		query: query_values
		headers: req.header
		body: req.data
		cookies: cookies
	}
}

// convert_request transforms picohttpparser.Request to Varel's http.Request
fn (a &PicoevAdapter) convert_request(req picohttpparser.Request) http.Request {
	eprintln('[convert_request] CALLED: method=${req.method} path=${req.path} body_len=${req.body.len}')

	// Parse headers (picohttpparser.Header has .name and .value fields)
	mut headers := vhttp.new_header()
	for i := 0; i < req.num_headers; i++ {
		header := req.headers[i]
		headers.add_custom(header.name, header.value) or { continue }
	}

	// v0.3.2 FIX: Method override MUST happen before routing (not in middleware)
	// Check for _method parameter in POST request body
	mut effective_method := req.method

	// Only override POST requests
	if req.method == 'POST' && req.body.len > 0 {
		// Look for _method= in the body (case-sensitive)
		if idx := req.body.index('_method=') {
			// Extract the value after _method=
			value_start := idx + '_method='.len
			mut value_end := req.body.len

			// Find the end of the value (either & or end of string)
			if amp_idx := req.body.index_after('&', value_start) {
				value_end = amp_idx
			}

			// Extract and validate the method
			if value_end > value_start {
				override_method := req.body[value_start..value_end].to_upper()
				// Validate method is allowed (PUT, PATCH, DELETE)
				if override_method in ['PUT', 'PATCH', 'DELETE'] {
					effective_method = override_method
					eprintln('[METHOD_OVERRIDE] ${req.method} → ${effective_method} (from body)')
				}
			}
		}
	}

	if effective_method != req.method {
		eprintln('[METHOD_OVERRIDE] ROUTING AS: ${effective_method} (original: ${req.method})')
	}

	// Parse path and query string
	path_str := req.path
	mut path := path_str
	mut query_values := urllib.new_values()

	if idx := path_str.index('?') {
		path = path_str[..idx]
		query_str := path_str[idx + 1..]
		// Parse query string using urllib
		query_values = urllib.parse_query(query_str) or { urllib.new_values() }
	}

	// Parse cookies from Cookie header
	mut cookies := map[string]string{}
	cookie_header := headers.get(.cookie) or { '' }
	if cookie_header != '' {
		cookies = http.parse_cookies(cookie_header)
	}

	// Create stub V http.Request for raw field (required by Varel)
	v_req := &vhttp.Request{
		method: vhttp.method_from_str(effective_method)
		url: path
		data: req.body
		// headers will be empty - we use the Varel headers field instead
	}

	// Create Varel request with body from picohttpparser (using effective method)
	return http.Request{
		raw: v_req
		method: effective_method  // Use effective method (may be overridden)
		path: path
		query: query_values
		headers: headers
		body: req.body
		cookies: cookies  // CRITICAL: Populate cookies from Cookie header!
	}
}

// handle_request routes the request through Varel's router
fn (a &PicoevAdapter) handle_request(req &http.Request) http.Response {
	// Match route using Varel's radix tree router
	result := a.router.match_route(req.method, req.path)

	// Create context directly (don't use new_context which re-parses from raw!)
	mut ctx := http.Context{
		req: *req  // Dereference to copy the Request
		resp: http.new_response()
		params: result.params.clone()
		values: {}
	}

	// Set renderer if available
	if !isnil(a.router.renderer) {
		ctx.renderer = a.router.renderer
	}

	// Set database if available (single connection per worker)
	if a.router.has_db {
		ctx.db = a.router.db
	}

	if !result.matched {
		// 404 Not Found
		return ctx.not_found('404 - Page Not Found')
	}

	// Get handler function
	handler := a.router.get_handler(req.method, result.handler_id) or {
		return ctx.internal_error('Handler not found')
	}

	// Execute handler (middleware already wrapped by router.add_route())
	return handler(mut ctx)
}

// write_response writes Varel's Response to picoev's response buffer
fn (a &PicoevAdapter) write_response(mut res picohttpparser.Response, varel_resp http.Response) {
	// Write HTTP status line based on Varel response status code
	match varel_resp.status_code {
		200 { res.http_ok() }
		404 { res.http_404() }
		405 { res.http_405() }
		500 { res.http_500() }
		else {
			// Use raw() for other status codes (201, 301, 302, 400, 401, 403, etc.)
			status_text := get_status_text(varel_resp.status_code)
			res.raw('HTTP/1.1 ${varel_resp.status_code} ${status_text}\r\n')
		}
	}

	// Write all headers from Varel response
	// Use render() to get headers as "Key: Value\r\n" format, then parse
	headers_str := varel_resp.headers.render(version: .v1_1)
	if headers_str.len > 0 {
		// Parse each header line and write to picoev response
		lines := headers_str.split('\r\n')
		for line in lines {
			if line.len == 0 {
				continue
			}
			// Split on first colon
			if idx := line.index(':') {
				key := line[..idx]
				value := line[idx + 1..].trim_left(' ')
				res.header(key, value)
			}
		}
	}

	// Write cookies as Set-Cookie headers
	for cookie in varel_resp.cookies {
		cookie_str := format_cookie(cookie)
		res.header('Set-Cookie', cookie_str)
	}

	// If no Content-Type header was set, use default based on body
	if varel_resp.headers.get(.content_type) or { '' } == '' {
		if varel_resp.body.starts_with('<') {
			res.content_type('text/html; charset=utf-8')
		} else {
			res.content_type('text/plain; charset=utf-8')
		}
	}

	// Write body with Content-Length
	res.body(varel_resp.body)

	// Send response
	res.end()
}

// NOTE: get_status_text() and format_cookie() moved to varel_picoev.v
// to avoid duplication. These functions are only used by the old cb callback
// which is no longer used. The raw_cb callback in varel_picoev.v has its own copies.
