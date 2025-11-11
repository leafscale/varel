/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/types.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Core middleware types and chain management

******************************************************************************/

module middleware

import http

// IMiddleware is the interface all struct-based middleware must implement (v0.2.0+)
// This replaces the closure-based Middleware type to eliminate concurrent map cloning issues
// NOTE: Methods use `mut` receiver to allow middleware to maintain internal mutable state
// (e.g., session stores with crypto state, rate limiters with counters)
pub interface IMiddleware {
mut:
	// handle processes the request through this middleware
	// Returns the response from either this middleware or the next handler
	handle(mut ctx http.Context, next http.HandlerFunc) http.Response
}

// ========================================
// Struct-Based Middleware Support (v0.2.0+)
// ========================================

// build_from_interfaces wraps a handler with struct-based middleware chain
// Middleware is applied in order so first middleware executes first
// CRITICAL FIX (v0.2.1): Execute middleware chain at RUNTIME to avoid closure capture bugs
pub fn build_from_interfaces(middlewares []IMiddleware, handler http.HandlerFunc) http.HandlerFunc {
	if middlewares.len == 0 {
		return handler
	}

	// Return a handler that executes the middleware chain at REQUEST TIME
	// This avoids closure capture bugs where all routes shared the same middleware reference
	return fn [middlewares, handler] (mut ctx http.Context) http.Response {
		// Execute middleware recursively from first to last
		return execute_middleware_chain(middlewares, 0, handler, mut ctx)
	}
}

// execute_middleware_chain recursively executes middleware chain
// This avoids closure capture by using function parameters instead of captured variables
fn execute_middleware_chain(middlewares []IMiddleware, index int, handler http.HandlerFunc, mut ctx http.Context) http.Response {
	if index >= middlewares.len {
		// No more middleware - execute the actual handler
		return handler(mut ctx)
	}

	// Get current middleware (by VALUE to avoid reference sharing)
	mut current_mw := middlewares[index]

	// Create a closure for the "next" handler that continues the chain
	next_handler := fn [middlewares, index, handler] (mut ctx http.Context) http.Response {
		return execute_middleware_chain(middlewares, index + 1, handler, mut ctx)
	}

	// Execute current middleware with the next handler
	return current_mw.handle(mut ctx, next_handler)
}
