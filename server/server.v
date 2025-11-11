/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: server/server_new.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Single-process HTTP server with picoev integration
             (Replaces multi-worker master/worker architecture)

******************************************************************************/

module server

import picoev
import router
import vareldb
import http
import net.http as vhttp
import net
import net.urllib
import io
import os

// Server is the main single-process HTTP server
pub struct Server {
pub:
	addr    string           // Address to bind to (e.g., ":8080" or "localhost:3000")
	router  &router.Router   // Varel's radix tree router
	config  ServerConfig     // Server configuration
pub mut:
	db      &vareldb.DB = unsafe { nil }  // Database connection (lazy initialized)
	picoev  &picoev.Picoev = unsafe { nil }  // picoev instance
}

// ServerConfig configures the server
pub struct ServerConfig {
pub:
	read_timeout_secs  int = 30
	write_timeout_secs int = 30
	max_read           int = 5_000_000  // 5MB default (for file uploads)
	max_write          int = 16_384     // 16KB
}

// new creates a new Server instance
pub fn new(addr string, rtr &router.Router, config ServerConfig) &Server {
	return &Server{
		addr: addr
		router: rtr
		config: config
	}
}

// listen starts the HTTP server (single process, picoev event loop)
pub fn (mut s Server) listen() ! {
	// Parse address to get port
	parts := s.addr.split(':')
	if parts.len == 0 {
		return error('Invalid address format: ${s.addr}')
	}

	port_str := parts[parts.len - 1]
	port := port_str.int()
	if port <= 0 || port > 65535 {
		return error('Invalid port number: ${port_str}')
	}

	println('[Varel] Starting server on ${s.addr}')
	println('[Varel] Database: ${if isnil(s.db) { 'Not configured' } else { 'Connected' }}')
	println('[Varel] Templates: ${if isnil(s.router.renderer) { 'Not configured' } else { 'Enabled' }}')
	println('[Varel] Press Ctrl+C to stop')

	// Setup signal handlers for graceful shutdown
	setup_signal_handlers()

	// Create ServerRequestParams to manage multi-chunk requests (for large uploads)
	mut params := &ServerRequestParams{
		server: s
		timeout_in_seconds: s.config.read_timeout_secs
		idx: []int{len: 10_000}  // Support up to 10k concurrent connections
		incomplete_requests: []vhttp.Request{len: 10_000}
	}

	// Create picoev instance with raw_callback for chunked body reading
	mut pv := picoev.new(
		port: port
		raw_cb: raw_callback
		user_data: params
		timeout_secs: s.config.read_timeout_secs
		max_read: s.config.max_read
	)!

	s.picoev = pv

	// Serve requests (blocks until server shuts down)
	println('[Varel] Server ready and listening...')
	pv.serve()
}

// ServerRequestParams holds state for managing incomplete HTTP requests across picoev events
// This enables support for large request bodies (file uploads) that span multiple read events
struct ServerRequestParams {
	server             &Server  // Reference to server instance
	timeout_in_seconds int
mut:
	// idx tracks bytes read per file descriptor
	// Values:
	//   0  = new request (need to parse headers)
	//  -1  = headers parsed, awaiting body continuation
	//  >0  = currently reading body (value = bytes read so far)
	idx []int

	// incomplete_requests stores partial requests awaiting full body
	// Indexed by file descriptor number
	incomplete_requests []vhttp.Request
}

// request_done resets state for a file descriptor after request is complete
pub fn (mut params ServerRequestParams) request_done(fd int) {
	params.incomplete_requests[fd] = vhttp.Request{}
	params.idx[fd] = 0
}

// raw_callback is the entry point called by picoev for each FD event
// This is where all HTTP requests enter the Varel framework
pub fn raw_callback(mut pv picoev.Picoev, fd int, events int) {
	mut params := unsafe { &ServerRequestParams(pv.user_data) }

	if events & picoev.picoev_read != 0 {
		// Handle read event (request data available)
		handle_read(mut pv, mut params, fd, params.server.config.max_read)
	}

	if events & picoev.picoev_write != 0 {
		// Handle write event (can send response)
		// For now, writing is done inline in handle_read
		// Future optimization: buffered response writing
	}
}

// handle_read processes read events from picoev raw callback
// This implements Content-Length aware body reading for large uploads
// Pattern follows veb's proven approach (veb_picoev.v)
fn handle_read(mut pv picoev.Picoev, mut params ServerRequestParams, fd int, max_read int) {
	// Create TcpConn from file descriptor
	mut conn := &net.TcpConn{
		sock:        net.tcp_socket_from_handle_raw(fd)
		handle:      fd
		is_blocking: false
	}

	// Create buffered reader with max_read cap
	mut reader := io.new_buffered_reader(reader: conn, cap: max_read)
	defer {
		unsafe {
			reader.free()
		}
	}

	// Get previous incomplete request (if any)
	mut req := params.incomplete_requests[fd]

	// Check if this is a new request
	if params.idx[fd] == 0 {
		// New request - parse headers
		conn.set_read_timeout(params.timeout_in_seconds)
		conn.set_write_timeout(params.timeout_in_seconds)

		req = vhttp.parse_request_head(mut reader) or {
			// Error parsing headers or connection closed
			pv.close_conn(fd)
			params.request_done(fd)
			return
		}

		// Check if headers are too large
		if reader.total_read >= max_read {
			send_error(mut conn, 413, 'Request Header Fields Too Large')
			pv.close_conn(fd)
			params.request_done(fd)
			return
		}
	}

	// Check if we're continuing a previous request
	if params.idx[fd] == -1 {
		// Headers parsed previously, ready to read body
		params.idx[fd] = 0
	}

	// Check Content-Length to see if we need to read body
	content_length_str := req.header.get(.content_length) or { '0' }
	content_length_i := content_length_str.int()

	if content_length_i > 0 {
		// Calculate how many bytes we still need to read
		bytes_to_read := content_length_i - params.idx[fd]

		if bytes_to_read > 0 {
			// Allocate buffer for reading
			mut buf := []u8{len: bytes_to_read}

			// Read chunk of body
			n := reader.read(mut buf) or {
				if reader.total_read > 0 {
					// Partial read - headers done but body not ready yet
					params.idx[fd] = -1
					params.incomplete_requests[fd] = req
					return
				}
				// Read error
				send_error(mut conn, 500, 'Failed to read request body')
				pv.close_conn(fd)
				params.request_done(fd)
				return
			}

			// Accumulate body data
			req.data += buf[..n].bytestr()
			params.idx[fd] += n

			// Check if we have complete body
			if params.idx[fd] < content_length_i {
				// Still incomplete - store and return (will be called again)
				params.incomplete_requests[fd] = req
				return
			}
		}
	}

	// Request is complete (either no body, or full body received)
	defer {
		params.request_done(fd)
	}

	// Convert vhttp.Request → Varel http.Request (with method override support)
	varel_req := convert_request(req)

	// Route through Varel's router/middleware stack
	varel_resp := handle_request(params.server, &varel_req)

	// Send Varel response to client
	send_response(mut conn, varel_resp) or {
		// Error sending response
		pv.close_conn(fd)
		return
	}
}

// convert_request transforms V's http.Request to Varel's http.Request
// Includes method override support for HTML forms (POST + _method parameter)
fn convert_request(req vhttp.Request) http.Request {
	// Extract method string from V's Method enum
	method_str := req.method.str()

	// Method override MUST happen before routing (not in middleware)
	// Check for _method parameter in POST request body
	mut effective_method := method_str

	// Only override POST requests (security requirement)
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

	// Create Varel request (with effective method for routing)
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

// handle_request routes the request through Varel's router
fn handle_request(server &Server, req &http.Request) http.Response {
	// Match route using Varel's radix tree router
	result := server.router.match_route(req.method, req.path)

	// Create context with request and route parameters
	mut ctx := http.Context{
		req: *req  // Dereference to copy the Request
		resp: http.new_response()
		params: result.params.clone()
		values: {}
	}

	// Set renderer if available
	if !isnil(server.router.renderer) {
		ctx.renderer = server.router.renderer
	}

	// Set database if available (single connection)
	if !isnil(server.db) {
		ctx.db = server.db
	}

	// Handle 404 Not Found
	if !result.matched {
		return ctx.not_found('404 - Page Not Found')
	}

	// Get handler function from router
	handler := server.router.get_handler(req.method, result.handler_id) or {
		return ctx.internal_error('Handler not found')
	}

	// Execute handler (middleware already wrapped by router.add_route())
	return handler(mut ctx)
}

// send_response sends Varel response to client
fn send_response(mut conn net.TcpConn, varel_resp http.Response) ! {
	// Build HTTP response string
	mut response := 'HTTP/1.1 ${varel_resp.status_code} ${get_status_text(varel_resp.status_code)}\r\n'

	// Add headers
	headers_str := varel_resp.headers.render(version: .v1_1)
	if headers_str.len > 0 {
		lines := headers_str.split('\r\n')
		for line in lines {
			if line.len > 0 {
				response += '${line}\r\n'
			}
		}
	}

	// Add cookies as Set-Cookie headers
	for cookie in varel_resp.cookies {
		cookie_str := format_cookie(cookie)
		response += 'Set-Cookie: ${cookie_str}\r\n'
	}

	// Add Content-Length if not already in headers
	if varel_resp.headers.get(.content_length) or { '' } == '' {
		response += 'Content-Length: ${varel_resp.body.len}\r\n'
	}

	// End headers and add body
	response += '\r\n'
	response += varel_resp.body

	// Send to socket
	conn.write_string(response)!
}

// get_status_text returns HTTP status text for a status code
fn get_status_text(code int) string {
	return match code {
		200 { 'OK' }
		201 { 'Created' }
		202 { 'Accepted' }
		204 { 'No Content' }
		301 { 'Moved Permanently' }
		302 { 'Found' }
		303 { 'See Other' }
		307 { 'Temporary Redirect' }
		308 { 'Permanent Redirect' }
		400 { 'Bad Request' }
		401 { 'Unauthorized' }
		403 { 'Forbidden' }
		404 { 'Not Found' }
		405 { 'Method Not Allowed' }
		409 { 'Conflict' }
		413 { 'Request Entity Too Large' }
		422 { 'Unprocessable Entity' }
		500 { 'Internal Server Error' }
		502 { 'Bad Gateway' }
		503 { 'Service Unavailable' }
		else { 'Unknown' }
	}
}

// format_cookie converts a Varel Cookie to a Set-Cookie header value
fn format_cookie(c http.Cookie) string {
	mut parts := ['${c.name}=${c.value}']

	if c.path != '' {
		parts << 'Path=${c.path}'
	}
	if c.domain != '' {
		parts << 'Domain=${c.domain}'
	}
	if c.expires != '' {
		parts << 'Expires=${c.expires}'
	}
	if c.max_age > 0 {
		parts << 'Max-Age=${c.max_age}'
	}
	if c.secure {
		parts << 'Secure'
	}
	if c.http_only {
		parts << 'HttpOnly'
	}
	if c.same_site != '' {
		parts << 'SameSite=${c.same_site}'
	}

	return parts.join('; ')
}

// send_error sends HTTP error response
fn send_error(mut conn net.TcpConn, status int, message string) {
	status_text := match status {
		400 { 'Bad Request' }
		413 { 'Request Entity Too Large' }
		500 { 'Internal Server Error' }
		else { 'Error' }
	}

	response := 'HTTP/1.1 ${status} ${status_text}\r\nContent-Length: ${message.len}\r\n\r\n${message}'
	conn.write_string(response) or {}
}

// setup_signal_handlers sets up graceful shutdown on SIGTERM/SIGINT
fn setup_signal_handlers() {
	// Register signal handler for graceful shutdown
	os.signal_opt(.int, shutdown_handler) or {
		eprintln('[Varel] Warning: Failed to register SIGINT handler')
	}
	os.signal_opt(.term, shutdown_handler) or {
		eprintln('[Varel] Warning: Failed to register SIGTERM handler')
	}
}

// shutdown_handler handles SIGTERM/SIGINT for graceful shutdown
fn shutdown_handler(sig os.Signal) {
	println('\n[Varel] Received signal ${sig}, shutting down gracefully...')
	// Note: picoev will stop serving when serve() returns
	// In future, we might want to close DB connections here
	exit(0)
}
