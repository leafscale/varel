/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/helpers_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Tests for Context template helper methods

******************************************************************************/

module http

import net.http as vhttp

// Helper function to create a test context
fn create_test_context() Context {
	mut raw := &vhttp.Request{
		method: .get
		url: 'http://localhost:8080/test'
		header: vhttp.new_header()
	}
	raw.header.add(.host, 'localhost:8080')

	return new_context(raw)
}

// Test url_for with simple path
fn test_url_for_simple_path() {
	ctx := create_test_context()

	url := ctx.url_for('/users/123')
	assert url == '/users/123'
}

// Test url_for with query parameters
fn test_url_for_with_query_params() {
	ctx := create_test_context()

	url := ctx.url_for('/search', {
		'q': 'varel'
		'page': '2'
	})

	// Should contain query parameters (order may vary)
	assert url.starts_with('/search?')
	assert url.contains('q=varel')
	assert url.contains('page=2')
}

// Test url_for with empty query parameters
fn test_url_for_empty_query_params() {
	ctx := create_test_context()

	empty_params := map[string]string{}
	url := ctx.url_for('/users', empty_params)
	assert url == '/users'
}

// Test url_for with multiple query parameters
fn test_url_for_multiple_query_params() {
	ctx := create_test_context()

	url := ctx.url_for('/api/products', {
		'category': 'electronics'
		'sort': 'price'
		'order': 'asc'
	})

	assert url.starts_with('/api/products?')
	assert url.contains('category=electronics')
	assert url.contains('sort=price')
	assert url.contains('order=asc')
}

// Test asset_path with simple filename
fn test_asset_path_simple() {
	ctx := create_test_context()

	path := ctx.asset_path('main.css')
	assert path == '/public/main.css'
}

// Test asset_path with subdirectory
fn test_asset_path_with_subdirectory() {
	ctx := create_test_context()

	path := ctx.asset_path('css/main.css')
	assert path == '/public/css/main.css'
}

// Test asset_path with leading slash
fn test_asset_path_with_leading_slash() {
	ctx := create_test_context()

	path := ctx.asset_path('/images/logo.png')
	assert path == '/public/images/logo.png'
}

// Test asset_path with nested directories
fn test_asset_path_nested_directories() {
	ctx := create_test_context()

	path := ctx.asset_path('js/vendor/jquery.min.js')
	assert path == '/public/js/vendor/jquery.min.js'
}

// Test full_url with http
fn test_full_url_http() {
	ctx := create_test_context()

	url := ctx.full_url('/users/123')
	assert url == 'http://localhost:8080/users/123'
}

// Test full_url with X-Forwarded-Proto header
fn test_full_url_with_forwarded_proto() {
	mut raw := &vhttp.Request{
		method: .get
		url: 'http://localhost:8080/test'
		header: vhttp.new_header()
	}
	raw.header.add(.host, 'example.com')
	raw.header.add_custom('X-Forwarded-Proto', 'https')!

	ctx := new_context(raw)

	url := ctx.full_url('/api/data')
	assert url == 'https://example.com/api/data'
}

// Test full_url with root path
fn test_full_url_root_path() {
	ctx := create_test_context()

	url := ctx.full_url('/')
	assert url == 'http://localhost:8080/'
}

// Test full_url with query string
fn test_full_url_with_query() {
	ctx := create_test_context()

	url := ctx.full_url('/search?q=test')
	assert url == 'http://localhost:8080/search?q=test'
}

// Test url_for and full_url combination
fn test_url_helpers_combination() {
	ctx := create_test_context()

	// Generate relative URL with query params
	relative_url := ctx.url_for('/search', {'q': 'varel'})

	// Convert to full URL
	full_url := ctx.full_url(relative_url)

	assert full_url.starts_with('http://localhost:8080/search?')
	assert full_url.contains('q=varel')
}

// Test asset_path for various file types
fn test_asset_path_various_types() {
	ctx := create_test_context()

	// CSS
	css_path := ctx.asset_path('css/style.css')
	assert css_path == '/public/css/style.css'

	// JavaScript
	js_path := ctx.asset_path('js/app.js')
	assert js_path == '/public/js/app.js'

	// Images
	img_path := ctx.asset_path('images/logo.svg')
	assert img_path == '/public/images/logo.svg'

	// Fonts
	font_path := ctx.asset_path('fonts/roboto.woff2')
	assert font_path == '/public/fonts/roboto.woff2'
}

// Test url_for with special characters in query
fn test_url_for_with_special_chars() {
	ctx := create_test_context()

	// Note: In real usage, these should be URL-encoded, but we're testing the basic functionality
	url := ctx.url_for('/search', {'q': 'hello world'})

	assert url.starts_with('/search?')
	assert url.contains('q=hello world')
}

// Test edge cases
fn test_url_for_empty_path() {
	ctx := create_test_context()

	url := ctx.url_for('')
	assert url == ''
}

fn test_asset_path_empty_string() {
	ctx := create_test_context()

	path := ctx.asset_path('')
	assert path == '/public/'
}
