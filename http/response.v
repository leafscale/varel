/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/response.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: HTTP Response builder with chainable API

******************************************************************************/

module http

import net.http as vhttp
import json

// Response builder with chainable API
pub struct Response {
pub mut:
	status_code int = 200
	headers     vhttp.Header
	body        string
	cookies     []Cookie
}

// Constructors
pub fn new_response() Response {
	return Response{
		headers: vhttp.new_header()
	}
}

pub fn ok(body string) Response {
	mut resp := new_response()
	resp.body = body
	return resp
}

// Status setters (chainable)
pub fn (mut resp Response) status(code int) Response {
	resp.status_code = code
	return resp
}

pub fn (mut resp Response) ok() Response {
	resp.status_code = 200
	return resp
}

pub fn (mut resp Response) created() Response {
	resp.status_code = 201
	return resp
}

pub fn (mut resp Response) accepted() Response {
	resp.status_code = 202
	return resp
}

pub fn (mut resp Response) no_content() Response {
	resp.status_code = 204
	resp.body = ''
	return resp
}

pub fn (mut resp Response) moved_permanently() Response {
	resp.status_code = 301
	return resp
}

pub fn (mut resp Response) found() Response {
	resp.status_code = 302
	return resp
}

pub fn (mut resp Response) see_other() Response {
	resp.status_code = 303
	return resp
}

pub fn (mut resp Response) temporary_redirect() Response {
	resp.status_code = 307
	return resp
}

pub fn (mut resp Response) permanent_redirect() Response {
	resp.status_code = 308
	return resp
}

pub fn (mut resp Response) bad_request() Response {
	resp.status_code = 400
	return resp
}

pub fn (mut resp Response) unauthorized() Response {
	resp.status_code = 401
	return resp
}

pub fn (mut resp Response) forbidden() Response {
	resp.status_code = 403
	return resp
}

pub fn (mut resp Response) not_found() Response {
	resp.status_code = 404
	return resp
}

pub fn (mut resp Response) method_not_allowed() Response {
	resp.status_code = 405
	return resp
}

pub fn (mut resp Response) conflict() Response {
	resp.status_code = 409
	return resp
}

pub fn (mut resp Response) unprocessable_entity() Response {
	resp.status_code = 422
	return resp
}

pub fn (mut resp Response) internal_error() Response {
	resp.status_code = 500
	return resp
}

pub fn (mut resp Response) not_implemented() Response {
	resp.status_code = 501
	return resp
}

pub fn (mut resp Response) bad_gateway() Response {
	resp.status_code = 502
	return resp
}

pub fn (mut resp Response) service_unavailable() Response {
	resp.status_code = 503
	return resp
}

// Body setters (chainable)
pub fn (mut resp Response) set_body(body string) Response {
	resp.body = body
	return resp
}

pub fn (mut resp Response) text(body string) Response {
	resp.body = body
	resp.headers.set(.content_type, 'text/plain; charset=utf-8')
	return resp
}

pub fn (mut resp Response) html(body string) Response {
	resp.body = body
	resp.headers.set(.content_type, 'text/html; charset=utf-8')
	return resp
}

pub fn (mut resp Response) json[T](data T) Response {
	resp.body = json.encode(data)
	resp.headers.set(.content_type, 'application/json; charset=utf-8')
	return resp
}

pub fn (mut resp Response) xml(body string) Response {
	resp.body = body
	resp.headers.set(.content_type, 'application/xml; charset=utf-8')
	return resp
}

// Header setters (chainable)
pub fn (mut resp Response) header(key string, value string) Response {
	resp.headers.add_custom(key, value) or {}
	return resp
}

pub fn (mut resp Response) content_type(ct string) Response {
	resp.headers.set(.content_type, ct)
	return resp
}

pub fn (mut resp Response) location(url string) Response {
	resp.headers.set(.location, url)
	return resp
}

// Cookie setter
pub fn (mut resp Response) cookie(cookie Cookie) Response {
	resp.cookies << cookie
	return resp
}

// Convert to V's Response
pub fn (resp &Response) to_vhttp() vhttp.Response {
	mut vresp := vhttp.new_response(
		status: vhttp.status_from_int(resp.status_code)
		body: resp.body
		header: resp.headers
	)

	// Add cookies
	for cookie in resp.cookies {
		vresp.header.add(.set_cookie, format_cookie(cookie))
	}

	// Ensure Content-Length is set
	if resp.body.len > 0 && !vresp.header.contains(.content_length) {
		vresp.header.set(.content_length, resp.body.len.str())
	}

	return vresp
}

// Cookie formatting
fn format_cookie(c Cookie) string {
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
