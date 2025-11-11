/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/testing/assertions.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Response assertion helpers for testing

******************************************************************************/

module testing

// Response Status Assertions

// assert_ok asserts response status is 200 OK
pub fn (resp &TestResponse) assert_ok() {
	assert resp.status == 200, 'Expected status 200, got ${resp.status}'
}

// assert_created asserts response status is 201 Created
pub fn (resp &TestResponse) assert_created() {
	assert resp.status == 201, 'Expected status 201, got ${resp.status}'
}

// assert_accepted asserts response status is 202 Accepted
pub fn (resp &TestResponse) assert_accepted() {
	assert resp.status == 202, 'Expected status 202, got ${resp.status}'
}

// assert_no_content asserts response status is 204 No Content
pub fn (resp &TestResponse) assert_no_content() {
	assert resp.status == 204, 'Expected status 204, got ${resp.status}'
}

// assert_redirect asserts response status is 3xx redirect
pub fn (resp &TestResponse) assert_redirect() {
	assert resp.status >= 300 && resp.status < 400, 'Expected redirect status (3xx), got ${resp.status}'
}

// assert_redirect_to asserts response redirects to specific location
pub fn (resp &TestResponse) assert_redirect_to(location string) {
	resp.assert_redirect()
	if loc := resp.headers['Location'] {
		assert loc == location, 'Expected redirect to ${location}, got ${loc}'
	} else {
		assert false, 'Expected Location header, but not found'
	}
}

// assert_moved_permanently asserts response status is 301
pub fn (resp &TestResponse) assert_moved_permanently() {
	assert resp.status == 301, 'Expected status 301, got ${resp.status}'
}

// assert_found asserts response status is 302
pub fn (resp &TestResponse) assert_found() {
	assert resp.status == 302, 'Expected status 302, got ${resp.status}'
}

// assert_temporary_redirect asserts response status is 307
pub fn (resp &TestResponse) assert_temporary_redirect() {
	assert resp.status == 307, 'Expected status 307, got ${resp.status}'
}

// assert_bad_request asserts response status is 400
pub fn (resp &TestResponse) assert_bad_request() {
	assert resp.status == 400, 'Expected status 400, got ${resp.status}'
}

// assert_unauthorized asserts response status is 401
pub fn (resp &TestResponse) assert_unauthorized() {
	assert resp.status == 401, 'Expected status 401, got ${resp.status}'
}

// assert_forbidden asserts response status is 403
pub fn (resp &TestResponse) assert_forbidden() {
	assert resp.status == 403, 'Expected status 403, got ${resp.status}'
}

// assert_not_found asserts response status is 404
pub fn (resp &TestResponse) assert_not_found() {
	assert resp.status == 404, 'Expected status 404, got ${resp.status}'
}

// assert_method_not_allowed asserts response status is 405
pub fn (resp &TestResponse) assert_method_not_allowed() {
	assert resp.status == 405, 'Expected status 405, got ${resp.status}'
}

// assert_conflict asserts response status is 409
pub fn (resp &TestResponse) assert_conflict() {
	assert resp.status == 409, 'Expected status 409, got ${resp.status}'
}

// assert_unprocessable_entity asserts response status is 422
pub fn (resp &TestResponse) assert_unprocessable_entity() {
	assert resp.status == 422, 'Expected status 422, got ${resp.status}'
}

// assert_internal_error asserts response status is 500
pub fn (resp &TestResponse) assert_internal_error() {
	assert resp.status == 500, 'Expected status 500, got ${resp.status}'
}

// assert_status asserts response has specific status code
pub fn (resp &TestResponse) assert_status(expected int) {
	assert resp.status == expected, 'Expected status ${expected}, got ${resp.status}'
}

// Response Body Assertions

// assert_body_contains asserts body contains substring
pub fn (resp &TestResponse) assert_body_contains(substring string) {
	assert resp.body.contains(substring), 'Expected body to contain "${substring}", body: ${resp.body[0..100]}'
}

// assert_body_not_contains asserts body does not contain substring
pub fn (resp &TestResponse) assert_body_not_contains(substring string) {
	assert !resp.body.contains(substring), 'Expected body to NOT contain "${substring}"'
}

// assert_body_equals asserts body exactly matches string
pub fn (resp &TestResponse) assert_body_equals(expected string) {
	assert resp.body == expected, 'Expected body to equal "${expected}", got "${resp.body}"'
}

// assert_body_empty asserts body is empty
pub fn (resp &TestResponse) assert_body_empty() {
	assert resp.body == '', 'Expected empty body, got "${resp.body}"'
}

// assert_body_not_empty asserts body is not empty
pub fn (resp &TestResponse) assert_body_not_empty() {
	assert resp.body != '', 'Expected non-empty body'
}

// Response Header Assertions

// assert_header asserts specific header exists with expected value
pub fn (resp &TestResponse) assert_header(name string, expected string) {
	if value := resp.headers[name] {
		assert value == expected, 'Expected header ${name}="${expected}", got "${value}"'
	} else {
		assert false, 'Expected header ${name}, but not found'
	}
}

// assert_header_exists asserts header exists (any value)
pub fn (resp &TestResponse) assert_header_exists(name string) {
	if _ := resp.headers[name] {
		// Header exists
	} else {
		assert false, 'Expected header ${name}, but not found'
	}
}

// assert_header_missing asserts header does not exist
pub fn (resp &TestResponse) assert_header_missing(name string) {
	if _ := resp.headers[name] {
		assert false, 'Expected header ${name} to be missing, but found'
	}
}

// assert_content_type asserts Content-Type header
pub fn (resp &TestResponse) assert_content_type(expected string) {
	resp.assert_header('Content-Type', expected)
}

// assert_json asserts response is JSON
pub fn (resp &TestResponse) assert_json() {
	if ct := resp.headers['Content-Type'] {
		assert ct.contains('application/json'), 'Expected JSON content type, got ${ct}'
	} else {
		assert false, 'Expected Content-Type header for JSON response'
	}
}

// assert_html asserts response is HTML
pub fn (resp &TestResponse) assert_html() {
	if ct := resp.headers['Content-Type'] {
		assert ct.contains('text/html'), 'Expected HTML content type, got ${ct}'
	} else {
		assert false, 'Expected Content-Type header for HTML response'
	}
}

// Response Cookie Assertions

// assert_cookie asserts cookie exists with expected value
pub fn (resp &TestResponse) assert_cookie(name string, expected string) {
	if value := resp.cookies[name] {
		assert value == expected, 'Expected cookie ${name}="${expected}", got "${value}"'
	} else {
		assert false, 'Expected cookie ${name}, but not found'
	}
}

// assert_cookie_exists asserts cookie exists (any value)
pub fn (resp &TestResponse) assert_cookie_exists(name string) {
	if _ := resp.cookies[name] {
		// Cookie exists
	} else {
		assert false, 'Expected cookie ${name}, but not found'
	}
}

// assert_cookie_missing asserts cookie was not set
pub fn (resp &TestResponse) assert_cookie_missing(name string) {
	if _ := resp.cookies[name] {
		assert false, 'Expected cookie ${name} to be missing, but found'
	}
}

// Combined Assertions

// assert_success asserts response is successful (2xx)
pub fn (resp &TestResponse) assert_success() {
	assert resp.status >= 200 && resp.status < 300, 'Expected success status (2xx), got ${resp.status}'
}

// assert_client_error asserts response is client error (4xx)
pub fn (resp &TestResponse) assert_client_error() {
	assert resp.status >= 400 && resp.status < 500, 'Expected client error status (4xx), got ${resp.status}'
}

// assert_server_error asserts response is server error (5xx)
pub fn (resp &TestResponse) assert_server_error() {
	assert resp.status >= 500 && resp.status < 600, 'Expected server error status (5xx), got ${resp.status}'
}
