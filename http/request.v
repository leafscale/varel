/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/request.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: HTTP Request type wrapping V's net.http with clean server API

******************************************************************************/

module http

import net.http as vhttp
import net.urllib
import json

// Request wraps V's http.Request with server-focused API
pub struct Request {
pub mut:
	raw     &vhttp.Request // Access to underlying V request
	method  string
	path    string
	query   urllib.Values // Leverage V's Values type for query params
	headers vhttp.Header
	body    string
	cookies map[string]string
	// Lazy-loaded caches
	form_parsed      bool
	form_values      map[string][]string
	multipart_parsed bool
	multipart_files  map[string][]FormFile
}

// new_request creates Request from V's http.Request
pub fn new_request(raw &vhttp.Request) Request {
	// Parse URL to extract query
	url := urllib.parse(raw.url) or { urllib.URL{} }

	// Parse cookies from request header (leverage V's parser)
	cookie_header := raw.header.get(.cookie) or { '' }
	cookies := if cookie_header != '' { parse_cookies(cookie_header) } else { map[string]string{} }

	return Request{
		raw: unsafe { raw }
		method: raw.method.str()
		path: url.path
		query: url.query() // Use V's excellent query parser!
		headers: raw.header
		body: raw.data
		cookies: cookies
		form_parsed: false
		multipart_parsed: false
	}
}

// Query parameter access (leveraging urllib.Values)
pub fn (req &Request) query_param(key string) string {
	return req.query.get(key) or { '' }
}

pub fn (req &Request) query_params(key string) []string {
	return req.query.get_all(key)
}

pub fn (req &Request) has_query(key string) bool {
	return req.query.get(key) or { '' } != ''
}

// Form parsing (urlencoded) with multi-value support
pub fn (mut req Request) parse_form() ! {
	if req.form_parsed {
		return
	}

	content_type := req.headers.get(.content_type) or { '' }
	if !content_type.starts_with('application/x-www-form-urlencoded') {
		return error('not a form request')
	}

	// Use urllib to parse form data (supports multi-value)
	// For now, we'll manually parse to support multi-value
	pairs := req.body.split('&')
	req.form_values = {}

	for pair in pairs {
		if pair.len == 0 { continue }
		kv := pair.split_nth('=', 2)
		if kv.len != 2 { continue }

		key := urllib.query_unescape(kv[0]) or { continue }
		value := urllib.query_unescape(kv[1]) or { continue }

		// Support multiple values for same key
		if key in req.form_values {
			req.form_values[key] << value
		} else {
			req.form_values[key] = [value]
		}
	}

	req.form_parsed = true
}

pub fn (mut req Request) form_value(key string) string {
	req.parse_form() or { return '' }
	values := req.form_values[key] or { return '' }
	if values.len == 0 {
		return ''
	}
	return values[0]
}

pub fn (mut req Request) form_values(key string) []string {
	req.parse_form() or { return [] }
	return req.form_values[key] or { [] }
}

// Multipart form parsing (leverage V's parser)
pub fn (mut req Request) parse_multipart_form() ! {
	if req.multipart_parsed {
		return
	}

	content_type := req.headers.get(.content_type) or { '' }
	if !content_type.starts_with('multipart/form-data') {
		return error('not a multipart request')
	}

	// Use V's multipart parser (returns form fields and files)
	form_fields, files := vhttp.parse_multipart_form(req.body, content_type)

	// Convert to our format
	req.form_values = {}
	req.multipart_files = {}

	// Process form fields
	for key, value in form_fields {
		req.form_values[key] = [value]
	}

	// Process files
	for key, file_list in files {
		mut our_files := []FormFile{}
		for file in file_list {
			our_files << FormFile{
				name: key
				filename: file.filename
				content_type: file.content_type
				data: file.data.bytes()
			}
		}
		req.multipart_files[key] = our_files
	}

	req.multipart_parsed = true
}

pub fn (mut req Request) file(key string) ?FormFile {
	req.parse_multipart_form() or { return none }
	files := req.multipart_files[key] or { return none }
	if files.len == 0 {
		return none
	}
	return files[0]
}

// JSON parsing
pub fn (req &Request) json[T]() !T {
	return json.decode[T](req.body)
}

pub fn (req &Request) is_json() bool {
	content_type := req.headers.get(.content_type) or { '' }
	return content_type.contains('application/json')
}

// Header helpers
pub fn (req &Request) header(key string) string {
	return req.headers.get_custom(key) or { '' }
}

pub fn (req &Request) content_type() string {
	return req.headers.get(.content_type) or { '' }
}

pub fn (req &Request) user_agent() string {
	return req.headers.get(.user_agent) or { '' }
}

pub fn (req &Request) accept() string {
	return req.headers.get(.accept) or { '' }
}

// Cookie access
pub fn (req &Request) cookie(name string) string {
	return req.cookies[name] or { '' }
}

pub fn (req &Request) has_cookie(name string) bool {
	return name in req.cookies
}

// Request type checks
pub fn (req &Request) is_get() bool {
	return req.method == 'GET'
}

pub fn (req &Request) is_post() bool {
	return req.method == 'POST'
}

pub fn (req &Request) is_put() bool {
	return req.method == 'PUT'
}

pub fn (req &Request) is_delete() bool {
	return req.method == 'DELETE'
}

pub fn (req &Request) is_patch() bool {
	return req.method == 'PATCH'
}
