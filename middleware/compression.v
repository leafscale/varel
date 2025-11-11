/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/compression.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Response compression middleware (gzip/deflate)

******************************************************************************/

module middleware

import http
import compress.gzip

// CompressionConfig configures response compression
pub struct CompressionConfig {
pub:
	level              int = 6 // Compression level 1-9 (6 = default balance)
	min_size           int = 1024 // Only compress responses >= 1KB
	compressible_types []string = [
		'text/html',
		'text/css',
		'text/plain',
		'text/javascript',
		'application/javascript',
		'application/json',
		'application/xml',
		'text/xml',
		'application/x-javascript',
	]
	exclude_paths      []string // Paths to skip compression
}

// ========================================
// v0.2.0: Struct-Based Compression Middleware
// ========================================

// CompressionMiddleware handles response compression (gzip)
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct CompressionMiddleware {
	config CompressionConfig
}

// new_compression_middleware creates a new compression middleware
pub fn new_compression_middleware(config CompressionConfig) &CompressionMiddleware {
	return &CompressionMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - compresses HTTP responses
pub fn (mut mw CompressionMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Check if compression is excluded for this path
	path := ctx.path()
	for exclude_path in mw.config.exclude_paths {
		if path.starts_with(exclude_path) {
			return next(mut ctx)
		}
	}

	// Check if client accepts gzip
	accept_encoding := ctx.header('Accept-Encoding')
	if !accept_encoding.contains('gzip') {
		return next(mut ctx)
	}

	// Call next handler
	mut resp := next(mut ctx)

	// Check if response should be compressed
	if !should_compress(resp, mw.config) {
		return resp
	}

	// Compress response body
	compressed := compress_gzip(resp.body.bytes(), mw.config.level) or {
		eprintln('Compression error: ${err}')
		return resp // Return uncompressed on error
	}

	// Update response
	resp.body = compressed.bytestr()
	resp = resp.header('Content-Encoding', 'gzip')
	resp = resp.header('Content-Length', compressed.len.str())
	resp = resp.header('Vary', 'Accept-Encoding')

	return resp
}


// should_compress determines if response should be compressed
fn should_compress(resp http.Response, config CompressionConfig) bool {
	// Check minimum size
	if resp.body.len < config.min_size {
		return false
	}

	// For now, compress all responses that meet size requirement
	// In future, can add content-type checking if Response struct exposes headers
	return true
}

// compress_gzip compresses data using gzip
fn compress_gzip(data []u8, level int) ![]u8 {
	// Validate compression level
	compression_level := if level < 1 {
		1
	} else if level > 9 {
		9
	} else {
		level
	}

	// Compress using V's gzip
	compressed := gzip.compress(data, gzip.CompressParams{ compression_level: compression_level })!

	return compressed
}

// NOTE: Brotli compression and negotiate_compression were removed in v0.2.0+
// They used the deprecated closure-based Middleware type
// For compression, use new_compression_middleware() which implements IMiddleware
