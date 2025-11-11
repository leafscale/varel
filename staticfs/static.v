/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/static/static.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Static file serving handler

******************************************************************************/

module staticfs

import http
import os
import time

pub struct StaticConfig {
pub:
	root         string   // Root directory for static files
	index_files  []string = ['index.html', 'index.htm'] // Default index files
	enable_index bool = true // Enable directory index serving
	max_age      int  // Cache-Control max-age in seconds (0 = no caching)
	enable_etag  bool = true // Enable ETag generation
}

// file_server creates a static file handler
pub fn file_server(config StaticConfig) http.HandlerFunc {
	return fn [config] (mut ctx http.Context) http.Response {
		// Get the requested path from the wildcard parameter
		// When registered as /static/*path, ctx.param('path') gives us everything after /static/
		mut file_path := ctx.param('path')

		// Fallback to full path if no wildcard param (shouldn't happen with standard setup)
		if file_path == '' {
			file_path = ctx.path()
		}

		// Security: prevent directory traversal
		if file_path.contains('..') {
			return ctx.forbidden('Forbidden')
		}

		// Combine with root directory
		full_path := os.join_path(config.root, file_path)

		// Check if path exists
		if !os.exists(full_path) {
			return ctx.not_found('File not found')
		}

		// If directory, try to serve index file
		if os.is_dir(full_path) {
			if config.enable_index {
				// Try each index file
				for index_file in config.index_files {
					index_path := os.join_path(full_path, index_file)
					if os.exists(index_path) && os.is_file(index_path) {
						return serve_file(mut ctx, index_path, config)
					}
				}
			}
			// No index file found
			return ctx.not_found('Directory index disabled or not found')
		}

		// Serve the file
		return serve_file(mut ctx, full_path, config)
	}
}

// serve_file serves a single file with appropriate headers
fn serve_file(mut ctx http.Context, file_path string, config StaticConfig) http.Response {
	// Read file contents
	content := os.read_file(file_path) or {
		return ctx.internal_error('Failed to read file')
	}

	// Get file info for headers
	file_stat := os.stat(file_path) or {
		return ctx.internal_error('Failed to get file info')
	}

	// Detect content type
	content_type := detect_content_type(file_path)

	// Create response
	mut resp := http.new_response()
	resp.status_code = 200
	resp.body = content
	resp = resp.header('Content-Type', content_type)
	resp = resp.header('Content-Length', content.len.str())

	// Add Last-Modified header (RFC 7231 HTTP date format)
	last_modified := time.unix(file_stat.mtime)
	// Format: Mon, 02 Jan 2006 15:04:05 GMT
	last_modified_str := last_modified.custom_format('ddd, DD MMM YYYY HH:mm:ss') + ' GMT'
	resp = resp.header('Last-Modified', last_modified_str)

	// Add Cache-Control if max_age is set
	if config.max_age > 0 {
		resp = resp.header('Cache-Control', 'public, max-age=${config.max_age}')
	}

	// Add ETag if enabled
	if config.enable_etag {
		etag := generate_etag(file_path, file_stat.mtime, file_stat.size)
		resp = resp.header('ETag', etag)

		// Check If-None-Match header for 304 response
		if_none_match := ctx.header('If-None-Match')
		if if_none_match == etag {
			resp.status_code = 304
			resp.body = ''
			return resp
		}
	}

	return resp
}

// generate_etag creates an ETag based on file path, mtime, and size
fn generate_etag(path string, mtime i64, size i64) string {
	// Simple ETag: "mtime-size"
	// In production, you might want to use a hash of the content
	return '"${mtime}-${size}"'
}
