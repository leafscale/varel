module server

import http

// Test: get_status_text for common status codes
fn test_get_status_text_200() {
	assert get_status_text(200) == 'OK'
}

fn test_get_status_text_201() {
	assert get_status_text(201) == 'Created'
}

fn test_get_status_text_204() {
	assert get_status_text(204) == 'No Content'
}

fn test_get_status_text_301() {
	assert get_status_text(301) == 'Moved Permanently'
}

fn test_get_status_text_302() {
	assert get_status_text(302) == 'Found'
}

fn test_get_status_text_400() {
	assert get_status_text(400) == 'Bad Request'
}

fn test_get_status_text_401() {
	assert get_status_text(401) == 'Unauthorized'
}

fn test_get_status_text_403() {
	assert get_status_text(403) == 'Forbidden'
}

fn test_get_status_text_404() {
	assert get_status_text(404) == 'Not Found'
}

fn test_get_status_text_500() {
	assert get_status_text(500) == 'Internal Server Error'
}

fn test_get_status_text_unknown() {
	assert get_status_text(999) == 'Unknown'
}

// Test: format_cookie with simple cookie
fn test_format_cookie_simple() {
	c := http.Cookie{
		name:  'session'
		value: 'abc123'
	}
	result := format_cookie(c)
	// Cookie struct has default path='/', so Path is always included
	assert result == 'session=abc123; Path=/'
}

// Test: format_cookie with path
fn test_format_cookie_with_path() {
	c := http.Cookie{
		name:  'session'
		value: 'abc123'
		path:  '/admin'
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('Path=/admin')
}

// Test: format_cookie with domain
fn test_format_cookie_with_domain() {
	c := http.Cookie{
		name:   'session'
		value:  'abc123'
		domain: 'example.com'
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('Domain=example.com')
}

// Test: format_cookie with max_age
fn test_format_cookie_with_max_age() {
	c := http.Cookie{
		name:    'session'
		value:   'abc123'
		max_age: 3600
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('Max-Age=3600')
}

// Test: format_cookie with expires
fn test_format_cookie_with_expires() {
	c := http.Cookie{
		name:    'session'
		value:   'abc123'
		expires: 'Wed, 21 Oct 2025 07:28:00 GMT'
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('Expires=Wed, 21 Oct 2025 07:28:00 GMT')
}

// Test: format_cookie with secure flag
fn test_format_cookie_with_secure() {
	c := http.Cookie{
		name:   'session'
		value:  'abc123'
		secure: true
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('Secure')
}

// Test: format_cookie with http_only flag
fn test_format_cookie_with_http_only() {
	c := http.Cookie{
		name:      'session'
		value:     'abc123'
		http_only: true
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('HttpOnly')
}

// Test: format_cookie with same_site
fn test_format_cookie_with_same_site() {
	c := http.Cookie{
		name:      'session'
		value:     'abc123'
		same_site: 'Strict'
	}
	result := format_cookie(c)
	assert result.contains('session=abc123')
	assert result.contains('SameSite=Strict')
}

// Test: format_cookie with all attributes
fn test_format_cookie_full() {
	c := http.Cookie{
		name:      'auth'
		value:     'token123'
		path:      '/admin'
		domain:    'example.com'
		expires:   'Wed, 21 Oct 2025 07:28:00 GMT'
		max_age:   3600
		secure:    true
		http_only: true
		same_site: 'Strict'
	}
	result := format_cookie(c)

	// Check all parts are present
	assert result.contains('auth=token123')
	assert result.contains('Path=/admin')
	assert result.contains('Domain=example.com')
	assert result.contains('Expires=Wed, 21 Oct 2025 07:28:00 GMT')
	assert result.contains('Max-Age=3600')
	assert result.contains('Secure')
	assert result.contains('HttpOnly')
	assert result.contains('SameSite=Strict')

	// Check format uses semicolon separator
	assert result.contains(';')
}

// Test: format_cookie with special characters in value
fn test_format_cookie_with_special_chars() {
	c := http.Cookie{
		name:  'data'
		value: 'value=with=equals'
	}
	result := format_cookie(c)
	assert result.contains('data=value=with=equals')
}

// Test: format_cookie with empty path (should not include Path)
fn test_format_cookie_no_path() {
	c := http.Cookie{
		name:  'session'
		value: 'abc123'
		path:  ''
	}
	result := format_cookie(c)
	assert result == 'session=abc123'
	assert !result.contains('Path=')
}

// Test: format_cookie with zero max_age (should not include Max-Age)
fn test_format_cookie_no_max_age() {
	c := http.Cookie{
		name:    'session'
		value:   'abc123'
		max_age: 0
	}
	result := format_cookie(c)
	// Cookie struct has default path='/', so Path is always included
	assert result == 'session=abc123; Path=/'
	assert !result.contains('Max-Age=')
}

// Test: format_cookie with secure=false (should not include Secure)
fn test_format_cookie_not_secure() {
	c := http.Cookie{
		name:   'session'
		value:  'abc123'
		secure: false
	}
	result := format_cookie(c)
	// Cookie struct has default path='/', so Path is always included
	assert result == 'session=abc123; Path=/'
	assert !result.contains('Secure')
}

// Test: format_cookie with http_only=false (should not include HttpOnly)
fn test_format_cookie_not_http_only() {
	c := http.Cookie{
		name:      'session'
		value:     'abc123'
		http_only: false
	}
	result := format_cookie(c)
	// Cookie struct has default path='/', so Path is always included
	assert result == 'session=abc123; Path=/'
	assert !result.contains('HttpOnly')
}

// Test: Multiple status codes comprehensively
fn test_all_success_status_codes() {
	assert get_status_text(200) == 'OK'
	assert get_status_text(201) == 'Created'
	assert get_status_text(202) == 'Accepted'
	assert get_status_text(204) == 'No Content'
}

fn test_all_redirect_status_codes() {
	assert get_status_text(301) == 'Moved Permanently'
	assert get_status_text(302) == 'Found'
	assert get_status_text(303) == 'See Other'
	assert get_status_text(307) == 'Temporary Redirect'
	assert get_status_text(308) == 'Permanent Redirect'
}

fn test_all_client_error_status_codes() {
	assert get_status_text(400) == 'Bad Request'
	assert get_status_text(401) == 'Unauthorized'
	assert get_status_text(403) == 'Forbidden'
	assert get_status_text(404) == 'Not Found'
	assert get_status_text(405) == 'Method Not Allowed'
	assert get_status_text(409) == 'Conflict'
	assert get_status_text(422) == 'Unprocessable Entity'
}

fn test_all_server_error_status_codes() {
	assert get_status_text(500) == 'Internal Server Error'
	assert get_status_text(502) == 'Bad Gateway'
	assert get_status_text(503) == 'Service Unavailable'
}
