/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/group.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: RouterGroup for scoped middleware and path prefixes

******************************************************************************/

module router

import middleware

// RouterGroup represents a group of routes with a common prefix and middleware
pub struct RouterGroup {
mut:
	router             &Router
	prefix             string
	middleware_structs []middleware.IMiddleware     // Struct-based middleware (v0.2.0+)
}

// group creates a new route group with a path prefix
pub fn (mut r Router) group(prefix string) &RouterGroup {
	return &RouterGroup{
		router: r
		prefix: prefix
	}
}

// use_middleware adds struct-based middleware to this group (v0.2.0+)
// This is the new preferred way to register middleware
pub fn (mut group RouterGroup) use_middleware(mw middleware.IMiddleware) {
	group.middleware_structs << mw
}

// add_route registers a route with the group's prefix and middleware
fn (mut group RouterGroup) add_route(method string, path string, handler HandlerFunc) ! {
	// Combine prefix with path
	full_path := group.prefix + path

	// Wrap handler with group-specific middleware first, then global middleware
	// This ensures execution order: global -> group -> handler
	mut wrapped := handler

	// Apply struct-based group middleware (v0.2.0+)
	if group.middleware_structs.len > 0 {
		wrapped = middleware.build_from_interfaces(group.middleware_structs, wrapped)
	}

	// Register with router (which will apply global middleware)
	group.router.add_route(method, full_path, wrapped)!
}

// get registers a GET route in this group
pub fn (mut group RouterGroup) get(path string, handler HandlerFunc) ! {
	group.add_route('GET', path, handler)!
}

// post registers a POST route in this group
pub fn (mut group RouterGroup) post(path string, handler HandlerFunc) ! {
	group.add_route('POST', path, handler)!
}

// put registers a PUT route in this group
pub fn (mut group RouterGroup) put(path string, handler HandlerFunc) ! {
	group.add_route('PUT', path, handler)!
}

// delete registers a DELETE route in this group
pub fn (mut group RouterGroup) delete(path string, handler HandlerFunc) ! {
	group.add_route('DELETE', path, handler)!
}

// patch registers a PATCH route in this group
pub fn (mut group RouterGroup) patch(path string, handler HandlerFunc) ! {
	group.add_route('PATCH', path, handler)!
}

// head registers a HEAD route in this group
pub fn (mut group RouterGroup) head(path string, handler HandlerFunc) ! {
	group.add_route('HEAD', path, handler)!
}

// options registers an OPTIONS route in this group
pub fn (mut group RouterGroup) options(path string, handler HandlerFunc) ! {
	group.add_route('OPTIONS', path, handler)!
}

// subgroup creates a nested group with combined prefixes and middleware
pub fn (mut group RouterGroup) subgroup(prefix string) &RouterGroup {
	// Create new group with combined prefix
	mut subgroup := &RouterGroup{
		router: group.router
		prefix: group.prefix + prefix
		middleware_structs: group.middleware_structs.clone()  // Inherit parent middleware (v0.2.0+)
	}
	return subgroup
}
