/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: tests/router_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Comprehensive unit tests for the Varel routing system

******************************************************************************/

module router

import http

// Helper handlers for testing
fn handler_1(mut ctx http.Context) http.Response {
	mut resp := http.new_response()
	resp.status_code = 200
	return resp.text('test')
}

fn handler_2(mut ctx http.Context) http.Response {
	mut resp := http.new_response()
	resp.status_code = 200
	return resp.text('test2')
}

// Path normalization tests
fn test_normalize_path() {
	assert normalize_path('/') == '/'
	assert normalize_path('') == '/'
	assert normalize_path('/posts') == '/posts'
	assert normalize_path('/posts/') == '/posts'
	assert normalize_path('posts') == '/posts'
	assert normalize_path('/posts//comments') == '/posts/comments'
	assert normalize_path('//posts///') == '/posts'
}

// Path validation tests
fn test_validate_path() {
	// Valid paths
	validate_path('/') or { assert false }
	validate_path('/posts') or { assert false }
	validate_path('/posts/:id') or { assert false }
	validate_path('/files/*path') or { assert false }
	validate_path('/users/:user_id/posts/:post_id') or { assert false }

	// Invalid paths
	if _ := validate_path('') {
		assert false // Should error
	}
	if _ := validate_path('/posts/ ') {
		assert false // Should error (space)
	}
	if _ := validate_path('/posts/:') {
		assert false // Should error (empty param name)
	}
	if _ := validate_path('/posts/*') {
		assert false // Should error (empty catchall name)
	}
	if _ := validate_path('/posts/*/other') {
		assert false // Should error (catchall not at end)
	}
}

// Radix tree basic insertion and lookup tests
fn test_radix_tree_basic() {
	mut tree := new_radix_tree()

	// Insert a simple route
	tree.insert('/posts', handler_1) or { assert false }

	// Lookup the route
	result := tree.lookup('/posts')
	assert result.matched == true
	assert result.handler_id == 0
	assert result.params.len == 0
}

// Static route matching tests
fn test_static_routes() {
	mut tree := new_radix_tree()

	tree.insert('/', handler_1) or { assert false }
	tree.insert('/posts', handler_1) or { assert false }
	tree.insert('/users', handler_1) or { assert false }
	tree.insert('/posts/new', handler_1) or { assert false }

	// Test matches
	assert tree.lookup('/').matched == true
	assert tree.lookup('/posts').matched == true
	assert tree.lookup('/users').matched == true
	assert tree.lookup('/posts/new').matched == true

	// Test non-matches
	assert tree.lookup('/post').matched == false
	assert tree.lookup('/posts/').matched == true // Normalized
	assert tree.lookup('/posts/new/extra').matched == false
}

// Parameter route tests
fn test_param_routes() {
	mut tree := new_radix_tree()

	tree.insert('/posts/:id', handler_1) or { assert false }
	tree.insert('/users/:user_id/posts/:post_id', handler_1) or { assert false }

	// Test single parameter
	result1 := tree.lookup('/posts/123')
	assert result1.matched == true
	assert result1.params['id'] == '123'

	// Test multiple parameters
	result2 := tree.lookup('/users/john/posts/456')
	assert result2.matched == true
	assert result2.params['user_id'] == 'john'
	assert result2.params['post_id'] == '456'

	// Test non-match
	assert tree.lookup('/posts').matched == false
}

// Catch-all route tests
fn test_catchall_routes() {
	mut tree := new_radix_tree()

	tree.insert('/files/*path', handler_1) or { assert false }

	// Test catch-all matches
	result1 := tree.lookup('/files/images/photo.jpg')
	assert result1.matched == true
	assert result1.params['path'] == 'images/photo.jpg'

	result2 := tree.lookup('/files/docs/readme.md')
	assert result2.matched == true
	assert result2.params['path'] == 'docs/readme.md'

	// Test non-match
	assert tree.lookup('/file/something').matched == false
}

// Mixed route priority tests
fn test_route_priority() {
	mut tree := new_radix_tree()

	// Static routes should take priority over parameter routes
	tree.insert('/posts/:id', handler_1) or { assert false }
	tree.insert('/posts/new', handler_2) or { assert false }

	// Static should match first
	result := tree.lookup('/posts/new')
	assert result.matched == true
	assert result.handler_id == 1 // handler_2

	// Parameter should match others
	result2 := tree.lookup('/posts/123')
	assert result2.matched == true
	assert result2.handler_id == 0 // handler_1
	assert result2.params['id'] == '123'
}

// Router HTTP method tests
fn test_router_methods() {
	mut r := new_router()

	// Register routes for different methods
	r.get('/posts', handler_1) or { assert false }
	r.post('/posts', handler_2) or { assert false }
	r.put('/posts/:id', handler_1) or { assert false }
	r.delete('/posts/:id', handler_2) or { assert false }

	// Test GET
	get_result := r.match_route('GET', '/posts')
	assert get_result.matched == true

	// Test POST
	post_result := r.match_route('POST', '/posts')
	assert post_result.matched == true

	// Test PUT with parameter
	put_result := r.match_route('PUT', '/posts/123')
	assert put_result.matched == true
	assert put_result.params['id'] == '123'

	// Test DELETE with parameter
	delete_result := r.match_route('DELETE', '/posts/456')
	assert delete_result.matched == true
	assert delete_result.params['id'] == '456'

	// Test method not registered
	patch_result := r.match_route('PATCH', '/posts')
	assert patch_result.matched == false
}

// Edge case: empty path segments
fn test_empty_segments() {
	mut tree := new_radix_tree()

	tree.insert('/posts//comments', handler_1) or { assert false }

	// Should be normalized and match
	result := tree.lookup('/posts/comments')
	assert result.matched == true
}

// Edge case: trailing slashes
fn test_trailing_slashes() {
	mut tree := new_radix_tree()

	tree.insert('/posts/', handler_1) or { assert false }

	// Should match without trailing slash (normalized)
	assert tree.lookup('/posts').matched == true
	assert tree.lookup('/posts/').matched == true
}

// Edge case: root path
fn test_root_path() {
	mut tree := new_radix_tree()

	tree.insert('/', handler_1) or { assert false }

	assert tree.lookup('/').matched == true
	assert tree.lookup('').matched == true // Normalized to /
}

// Edge case: deep paths
fn test_deep_paths() {
	mut tree := new_radix_tree()

	deep_path := '/a/b/c/d/e/f/g/h/i/j'
	tree.insert(deep_path, handler_1) or { assert false }

	result := tree.lookup(deep_path)
	assert result.matched == true
}

// Edge case: many parameters
fn test_many_params() {
	mut tree := new_radix_tree()

	tree.insert('/:a/:b/:c/:d/:e', handler_1) or { assert false }

	result := tree.lookup('/1/2/3/4/5')
	assert result.matched == true
	assert result.params['a'] == '1'
	assert result.params['b'] == '2'
	assert result.params['c'] == '3'
	assert result.params['d'] == '4'
	assert result.params['e'] == '5'
}

// Test duplicate route detection
fn test_duplicate_routes() {
	mut tree := new_radix_tree()

	tree.insert('/posts', handler_1) or { assert false }

	// Should error on duplicate
	if _ := tree.insert('/posts', handler_2) {
		assert false // Should have errored
	} else {
		assert true
	}
}

// Test router route counting
fn test_router_count() {
	mut r := new_router()

	assert r.count_routes() == 0

	r.get('/posts', handler_1) or { assert false }
	assert r.count_routes() == 1

	r.post('/posts', handler_1) or { assert false }
	assert r.count_routes() == 2

	r.get('/users', handler_1) or { assert false }
	assert r.count_routes() == 3
}

// Test getting routes by method
fn test_get_routes_by_method() {
	mut r := new_router()

	r.get('/posts', handler_1) or { assert false }
	r.get('/users', handler_1) or { assert false }
	r.post('/posts', handler_1) or { assert false }

	get_routes := r.get_routes_for_method('GET')
	assert get_routes.len == 2

	post_routes := r.get_routes_for_method('POST')
	assert post_routes.len == 1

	put_routes := r.get_routes_for_method('PUT')
	assert put_routes.len == 0
}
