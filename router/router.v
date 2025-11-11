/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/router.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: High-level router API with HTTP method support

******************************************************************************/

module router

import middleware
import templates
import vareldb

// Router manages routing trees for different HTTP methods
@[heap]
pub struct Router {
pub mut:
	trees              map[string]&RadixTree                // One radix tree per HTTP method
	routes             []RouteInfo                          // Metadata about registered routes
	middleware_structs []middleware.IMiddleware             // Struct-based middleware (v0.2.0+)
	renderer           &templates.Renderer = unsafe { nil } // Template renderer (optional)
	db                 &vareldb.DB = unsafe { nil }         // Database connection (single process)
	has_db             bool                                  // Flag: database configured
}

// new_router creates a new router
pub fn new_router() &Router {
	return &Router{
		trees: map[string]&RadixTree{}
		routes: []
	}
}

// use_middleware adds struct-based middleware to the router (v0.2.0+)
// This is the new preferred way to register middleware
pub fn (mut r Router) use_middleware(mw middleware.IMiddleware) {
	r.middleware_structs << mw
}

// add_route registers a route for a specific HTTP method
pub fn (mut r Router) add_route(method string, path string, handler HandlerFunc) ! {
	// Normalize method to uppercase
	method_upper := method.to_upper()

	// Wrap handler with middleware
	mut wrapped_handler := handler

	// Apply struct-based middleware (v0.2.0+)
	if r.middleware_structs.len > 0 {
		wrapped_handler = middleware.build_from_interfaces(r.middleware_structs, wrapped_handler)
	}

	// Get or create tree for this method
	if method_upper !in r.trees {
		r.trees[method_upper] = new_radix_tree()
	}

	mut tree := r.trees[method_upper] or { panic('tree should exist') }

	// Insert wrapped route into tree
	tree.insert(path, wrapped_handler)!

	// Store route metadata (original handler)
	r.routes << RouteInfo{
		method: method_upper
		path: path
		handler: handler
	}
}

// get registers a GET route
pub fn (mut r Router) get(path string, handler HandlerFunc) ! {
	r.add_route('GET', path, handler)!
}

// post registers a POST route
pub fn (mut r Router) post(path string, handler HandlerFunc) ! {
	r.add_route('POST', path, handler)!
}

// put registers a PUT route
pub fn (mut r Router) put(path string, handler HandlerFunc) ! {
	r.add_route('PUT', path, handler)!
}

// delete registers a DELETE route
pub fn (mut r Router) delete(path string, handler HandlerFunc) ! {
	r.add_route('DELETE', path, handler)!
}

// patch registers a PATCH route
pub fn (mut r Router) patch(path string, handler HandlerFunc) ! {
	r.add_route('PATCH', path, handler)!
}

// head registers a HEAD route
pub fn (mut r Router) head(path string, handler HandlerFunc) ! {
	r.add_route('HEAD', path, handler)!
}

// options registers an OPTIONS route
pub fn (mut r Router) options(path string, handler HandlerFunc) ! {
	r.add_route('OPTIONS', path, handler)!
}

// match_route finds a matching route for the given method and path
pub fn (r &Router) match_route(method string, path string) RouteMatch {
	method_upper := method.to_upper()

	// Check if tree exists for this method
	if method_upper !in r.trees {
		return RouteMatch{
			handler_id: -1
			params: map[string]string{}
			matched: false
		}
	}

	tree := r.trees[method_upper] or { return RouteMatch{
		handler_id: -1
		params: map[string]string{}
		matched: false
	} }
	return tree.lookup(path)
}

// get_handler retrieves a handler function by its ID for a specific method
pub fn (r &Router) get_handler(method string, handler_id int) ?HandlerFunc {
	method_upper := method.to_upper()

	if method_upper !in r.trees {
		return none
	}

	tree := r.trees[method_upper] or { return none }

	if handler_id < 0 || handler_id >= tree.handlers.len {
		return none
	}

	return tree.handlers[handler_id]
}

// count_routes returns the total number of registered routes
pub fn (r &Router) count_routes() int {
	return r.routes.len
}

// get_routes_for_method returns all routes for a specific HTTP method
pub fn (r &Router) get_routes_for_method(method string) []RouteInfo {
	method_upper := method.to_upper()
	mut result := []RouteInfo{}

	for route in r.routes {
		if route.method == method_upper {
			result << route
		}
	}

	return result
}
