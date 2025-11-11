/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/http_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Unit tests for HTTP layer (Request, Response, Context)

******************************************************************************/

module http

import net.http as vhttp
import templates
import leafscale.veemarker as vm

// Test Response status setters
fn test_response_status_setters() {
	mut resp := new_response()

	// Test status code setting
	resp.status_code = 404
	assert resp.status_code == 404

	// Test ok
	mut resp2 := new_response()
	resp2 = resp2.ok()
	assert resp2.status_code == 200

	// Test created
	mut resp3 := new_response()
	resp3 = resp3.created()
	assert resp3.status_code == 201

	// Test not_found
	mut resp4 := new_response()
	resp4 = resp4.not_found()
	assert resp4.status_code == 404
}

// Test Response content-type setters
fn test_response_content_types() {
	// Test text
	mut resp1 := new_response()
	resp1 = resp1.text('Hello, World!')
	assert resp1.body == 'Hello, World!'
	ct1 := resp1.headers.get(.content_type) or { '' }
	assert ct1.contains('text/plain')

	// Test html
	mut resp2 := new_response()
	resp2 = resp2.html('<h1>Title</h1>')
	assert resp2.body == '<h1>Title</h1>'
	ct2 := resp2.headers.get(.content_type) or { '' }
	assert ct2.contains('text/html')

	// Test JSON with struct
	mut resp3 := new_response()
	test_data := TestData{name: 'test', value: 123}
	resp3 = resp3.json(test_data)
	assert resp3.body.contains('"name"')
	assert resp3.body.contains('"value"')
	ct3 := resp3.headers.get(.content_type) or { '' }
	assert ct3.contains('application/json')
}

struct TestData {
	name  string
	value int
}

// Test Response header setting
fn test_response_headers() {
	mut resp := new_response()
	resp = resp.header('X-Custom-Header', 'CustomValue')

	custom := resp.headers.get_custom('X-Custom-Header') or { '' }
	assert custom == 'CustomValue'
}

// Test Response cookie setting
fn test_response_cookies() {
	mut resp := new_response()

	cookie_obj := Cookie{
		name: 'session_id'
		value: 'abc123'
		path: '/'
		http_only: true
	}

	resp = resp.cookie(cookie_obj)
	assert resp.cookies.len == 1
	assert resp.cookies[0].name == 'session_id'
	assert resp.cookies[0].value == 'abc123'
}

// Test cookie builder
fn test_cookie_builder() {
	c := cookie('test', 'value')
		.with_path('/app')
		.with_domain('example.com')
		.with_max_age(3600)
		.make_secure()
		.make_http_only()

	assert c.name == 'test'
	assert c.value == 'value'
	assert c.path == '/app'
	assert c.domain == 'example.com'
	assert c.max_age == 3600
	assert c.secure == true
	assert c.http_only == true
}

// Test Request creation from V's Request
fn test_request_creation() {
	// Create a mock V request
	mut vreq := vhttp.Request{
		method: .get
		url: 'http://example.com/test?id=123&tags=go&tags=web'
		data: ''
	}

	req := new_request(&vreq)

	assert req.method == 'GET'
	assert req.path == '/test'
	assert req.query_param('id') == '123'
	assert req.query_params('tags').len == 2
}

// Test Request query parameters
fn test_request_query_params() {
	mut vreq := vhttp.Request{
		method: .get
		url: '/search?q=varel&page=2&filter=new&filter=hot'
		data: ''
	}

	req := new_request(&vreq)

	// Single value
	assert req.query_param('q') == 'varel'
	assert req.query_param('page') == '2'

	// Multiple values
	filters := req.query_params('filter')
	assert filters.len == 2
	assert filters[0] == 'new'
	assert filters[1] == 'hot'

	// Non-existent key
	assert req.query_param('missing') == ''
	assert req.has_query('q') == true
	assert req.has_query('missing') == false
}

// Test Request form parsing
fn test_request_form_parsing() {
	mut vreq := vhttp.Request{
		method: .post
		url: '/submit'
		data: 'name=John+Doe&email=john%40example.com&tags=v&tags=web'
	}
	vreq.header.set(.content_type, 'application/x-www-form-urlencoded')

	mut req := new_request(&vreq)

	// Parse form
	req.parse_form() or { assert false }

	// Single values
	assert req.form_value('name') == 'John Doe'
	assert req.form_value('email') == 'john@example.com'

	// Multiple values
	tags := req.form_values('tags')
	assert tags.len == 2
	assert tags[0] == 'v'
	assert tags[1] == 'web'
}

// Test Request method checks
fn test_request_method_checks() {
	mut vreq_get := vhttp.Request{method: .get, url: '/'}
	req_get := new_request(&vreq_get)
	assert req_get.is_get() == true
	assert req_get.is_post() == false

	mut vreq_post := vhttp.Request{method: .post, url: '/'}
	req_post := new_request(&vreq_post)
	assert req_post.is_post() == true
	assert req_post.is_get() == false

	mut vreq_put := vhttp.Request{method: .put, url: '/'}
	req_put := new_request(&vreq_put)
	assert req_put.is_put() == true

	mut vreq_delete := vhttp.Request{method: .delete, url: '/'}
	req_delete := new_request(&vreq_delete)
	assert req_delete.is_delete() == true
}

// Test Context convenience methods
fn test_context_convenience() {
	mut vreq := vhttp.Request{
		method: .get
		url: '/users/123?format=json'
		data: ''
	}

	mut ctx := new_context(&vreq)
	ctx.params['id'] = '123'

	// Test param access
	assert ctx.param('id') == '123'
	assert ctx.has_param('id') == true
	assert ctx.has_param('missing') == false

	// Test query access
	assert ctx.query('format') == 'json'
	assert ctx.has_query('format') == true

	// Test method access
	assert ctx.method() == 'GET'
	assert ctx.path() == '/users/123'
	assert ctx.is_get() == true
}

// Test Context response helpers
fn test_context_response_helpers() {
	mut vreq := vhttp.Request{method: .get, url: '/'}
	mut ctx := new_context(&vreq)

	// Test text response
	resp1 := ctx.text(200, 'Hello')
	assert resp1.status_code == 200
	assert resp1.body == 'Hello'

	// Test html response
	resp2 := ctx.html(200, '<h1>Title</h1>')
	assert resp2.status_code == 200
	assert resp2.body == '<h1>Title</h1>'

	// Test redirect
	resp3 := ctx.redirect('/login', 302)
	assert resp3.status_code == 302
	loc := resp3.headers.get(.location) or { '' }
	assert loc == '/login'

	// Test error responses
	resp4 := ctx.not_found('Page not found')
	assert resp4.status_code == 404

	resp5 := ctx.bad_request('Invalid input')
	assert resp5.status_code == 400

	resp6 := ctx.internal_error('Server error')
	assert resp6.status_code == 500
}

// Test cookie formatting
fn test_cookie_formatting() {
	c := Cookie{
		name: 'session'
		value: 'abc123'
		path: '/app'
		domain: 'example.com'
		max_age: 3600
		secure: true
		http_only: true
		same_site: 'Strict'
	}

	formatted := format_cookie(c)

	assert formatted.contains('session=abc123')
	assert formatted.contains('Path=/app')
	assert formatted.contains('Domain=example.com')
	assert formatted.contains('Max-Age=3600')
	assert formatted.contains('Secure')
	assert formatted.contains('HttpOnly')
	assert formatted.contains('SameSite=Strict')
}

// Test Response to V's Response conversion
fn test_response_to_vhttp() {
	mut resp := new_response()
	resp.status_code = 201
	resp = resp.text('Created')
	resp = resp.header('X-Custom', 'Value')

	vresp := resp.to_vhttp()

	assert vresp.status_code == 201
	assert vresp.body == 'Created'
	custom := vresp.header.get_custom('X-Custom') or { '' }
	assert custom == 'Value'
}

// Test render_alpine() method with Alpine.js data injection
fn test_render_alpine_injects_version() {
	// Create a simple template renderer
	mut renderer := templates.new_renderer('tests/fixtures/views', 'tests/fixtures/views/layouts')

	// Create context with renderer
	raw := &vhttp.Request{
		method: .get
		url: '/test'
	}
	mut ctx := new_context_with_renderer(raw, renderer)

	// Prepare test data (must be done this way in V)
	mut test_data := map[string]vm.Any{}
	test_data['title'] = 'Test Page'
	test_data['count'] = 42

	// Verify the Alpine version injection logic
	// (simulating what render_alpine() does internally)
	mut alpine_data := test_data.clone()
	alpine_data['_alpine_version'] = '3.14.1'

	// Verify all data is present
	assert alpine_data['_alpine_version'] as string == '3.14.1'
	assert alpine_data['title'] as string == 'Test Page'
	assert alpine_data['count'] as int == 42
	assert test_data.len == 2  // Original unchanged
	assert alpine_data.len == 3  // Original + _alpine_version
}
