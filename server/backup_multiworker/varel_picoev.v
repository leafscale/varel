/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: server/varel_picoev.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Raw picoev callback handler for complete request body reading
             Handles large file uploads by reading body chunks until Content-Length satisfied

******************************************************************************/

module server

import picoev
import net.http as vhttp
import io
import http
import net

// RequestParams holds state for managing incomplete HTTP requests across picoev events
// Following veb's proven pattern for handling request bodies larger than initial buffer
struct RequestParams {
	adapter           &PicoevAdapter  // Varel's adapter for routing/middleware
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
pub fn (mut params RequestParams) request_done(fd int) {
	params.incomplete_requests[fd] = vhttp.Request{}
	params.idx[fd] = 0
}

// handle_read processes read events from picoev raw callback
// This is where we implement the Content-Length aware body reading
// Following veb's exact pattern (veb_picoev.v:205-340)
fn handle_read(mut pv picoev.Picoev, mut params RequestParams, fd int, max_read int) {
	// Create TcpConn from FD (veb pattern)
	mut conn := &net.TcpConn{
		sock:        net.tcp_socket_from_handle_raw(fd)
		handle:      fd
		is_blocking: false
	}

	// Create buffered reader with max_read cap (veb pattern)
	mut reader := io.new_buffered_reader(reader: conn, cap: max_read)
	defer {
		unsafe {
			reader.free()
		}
	}

	// Take the previous incomplete request (veb pattern)
	mut req := params.incomplete_requests[fd]

	// Check if this is a new request
	if params.idx[fd] == 0 {
		// New request - parse headers only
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

	// Convert vhttp.Request → Varel http.Request and route through adapter
	varel_req := params.adapter.convert_vhttp_request(req)

	// Route through Varel's router/middleware
	varel_resp := params.adapter.handle_request(&varel_req)

	// Send Varel response to client
	fast_send_resp(mut conn, varel_resp) or {
		// Error sending response
		pv.close_conn(fd)
		return
	}
}

// fast_send_resp sends Varel response to client
fn fast_send_resp(mut conn net.TcpConn, varel_resp http.Response) ! {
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

	// Add Content-Length only if not already in headers
	if varel_resp.headers.get(.content_length) or { '' } == '' {
		response += 'Content-Length: ${varel_resp.body.len}\r\n'
	}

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

// raw_callback is the entry point called by picoev for each FD event
// This replaces the old `cb` callback which only fired after headers were parsed
pub fn raw_callback(mut pv picoev.Picoev, fd int, events int) {
	mut params := unsafe { &RequestParams(pv.user_data) }

	if events & picoev.picoev_read != 0 {
		// Handle read event (request data available)
		// Pass max_read from worker config (stored when picoev.new() called)
		handle_read(mut pv, mut params, fd, 8192)  // Use 8KB like veb for now
	}

	if events & picoev.picoev_write != 0 {
		// Handle write event (can send response)
		// For now, writing is done inline in handle_read
		// In future, might want buffered response writing like veb
	}
}
