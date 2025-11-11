/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/types.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Core type definitions for the Varel routing system

******************************************************************************/

module router

import http

// NodeType represents the type of a radix tree node
pub enum NodeType {
	static   // Static path segment (e.g., /posts)
	param    // Parameter segment (e.g., /:id)
	catchall // Catch-all segment (e.g., /*path)
}

// HandlerFunc is the same as http.HandlerFunc for convenience
pub type HandlerFunc = fn (mut ctx http.Context) http.Response

// RouteMatch represents the result of a route lookup
pub struct RouteMatch {
pub:
	handler_id int               // Index into handler registry
	params     map[string]string // Extracted route parameters
	matched    bool              // Whether a route was matched
}

// RouteInfo contains metadata about a registered route
pub struct RouteInfo {
pub:
	method  string       // HTTP method (GET, POST, etc.)
	path    string       // Route path pattern
	handler ?HandlerFunc // Route handler function (optional)
}
