/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/logger.v (v0.2.0 - struct-based)
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Logging middleware for HTTP requests

******************************************************************************/

module middleware

import http
import time

pub struct LoggerConfig {
pub:
	format      string = 'combined' // 'combined', 'common', 'dev'
	skip_paths  []string            // Paths to skip logging
	time_format string = '2006-01-02 15:04:05'
}

// ========================================
// v0.2.0: Struct-Based Logger Middleware
// ========================================

// LoggerMiddleware handles HTTP request logging
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct LoggerMiddleware {
	config LoggerConfig
}

// new_logger_middleware creates a new logging middleware
pub fn new_logger_middleware(config LoggerConfig) &LoggerMiddleware {
	return &LoggerMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - logs each request
pub fn (mut mw LoggerMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Check if path should be skipped
	for skip_path in mw.config.skip_paths {
		if ctx.path() == skip_path {
			return next(mut ctx)
		}
	}

	start := time.now()

	// Call next handler
	resp := next(mut ctx)

	// Calculate duration
	duration := time.now() - start
	duration_ms := duration / 1_000_000 // Convert nanoseconds to milliseconds

	// Format log based on config
	log_line := match mw.config.format {
		'dev' {
			format_dev_log(ctx, resp, duration_ms)
		}
		'common' {
			format_common_log(ctx, resp, start)
		}
		'combined' {
			format_combined_log(ctx, resp, start)
		}
		else {
			format_dev_log(ctx, resp, duration_ms)
		}
	}

	println(log_line)

	return resp
}


// format_dev_log formats log in development style (concise, colored)
fn format_dev_log(ctx &http.Context, resp &http.Response, duration_ms i64) string {
	method := ctx.method()
	path := ctx.path()
	status := resp.status_code

	// Color code status
	status_color := match status {
		200...299 { '\x1b[32m' } // Green
		300...399 { '\x1b[36m' } // Cyan
		400...499 { '\x1b[33m' } // Yellow
		500...599 { '\x1b[31m' } // Red
		else { '\x1b[0m' }
	}
	reset := '\x1b[0m'

	return '${method} ${path} ${status_color}${status}${reset} ${duration_ms}ms'
}

// format_common_log formats log in Common Log Format
fn format_common_log(ctx &http.Context, resp &http.Response, req_time time.Time) string {
	// Common Log Format: host identity userid [time] "request" status bytes
	mut remote_addr := ctx.get('remote_addr')
	if remote_addr == '' {
		remote_addr = '-'
	}
	identity := '-'
	userid := '-'
	timestamp := req_time.format_ss()
	request := '${ctx.method()} ${ctx.path()} HTTP/1.1'
	status := resp.status_code
	bytes := resp.body.len

	return '${remote_addr} ${identity} ${userid} [${timestamp}] "${request}" ${status} ${bytes}'
}

// format_combined_log formats log in Combined Log Format (Common + referrer + user-agent)
fn format_combined_log(ctx &http.Context, resp &http.Response, req_time time.Time) string {
	common := format_common_log(ctx, resp, req_time)
	mut referer := ctx.header('Referer')
	if referer == '' {
		referer = '-'
	}
	user_agent := ctx.req.user_agent()

	return '${common} "${referer}" "${user_agent}"'
}
