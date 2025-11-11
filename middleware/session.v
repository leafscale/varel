/******************************************************************************
              __               ____                __
             / /   ___  ____ _/ __/_____________ _/ /__
            / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
           / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
          /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

  (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

  Project: Varel Web Framework
 Filename: middleware/session.v (v0.3.0 - PostgreSQL-only)
  Authors: Chris Tusa <chris.tusa@leafscale.com>
  License: MIT
Description: PostgreSQL-only session middleware (v0.3.0 - BREAKING CHANGE)

******************************************************************************/

module middleware

import http
import session
import vareldb as database

// ========================================
// v0.3.0: PostgreSQL-Only Session Middleware
// ========================================
//
// BREAKING CHANGES from v0.2.x:
// - Cookie-based sessions removed (PostgreSQL-only)
// - No more copy_session_data() workaround needed
// - Simplified API: one middleware, one storage backend
// - Session data stored as JSONB in PostgreSQL
// - updated_at column auto-updated by database trigger
//
// Benefits:
// - Eliminates V's map.clone() crashes completely
// - No 4KB cookie size limit
// - Sessions survive server restarts
// - Queryable session data (JSONB + GIN indexes)
// - Simpler codebase (one storage path)
//
// Migration from v0.2.x:
// - Replace SessionMiddleware with new_session_middleware()
// - Replace PostgresSessionMiddleware with new_session_middleware()
// - Remove secret_key from config (not needed)
// - Run database migration for JSONB schema
// ========================================

// SessionMiddleware handles PostgreSQL-backed session management (v0.3.0)
// Sessions stored in PostgreSQL with JSONB data column
// Only session ID stored in cookie (HttpOnly, Secure)
pub struct SessionMiddleware {
mut:
	store  &session.PostgresStore  // Database store (PostgreSQL)
	config session.Config
}

// new_session_middleware creates PostgreSQL-backed session middleware (v0.3.0)
// This is called ONCE during server initialization
//
// Example:
//   mut db := vareldb.connect(...)!
//   mut session_mw := middleware.new_session_middleware(session.Config{
//       cookie_name: 'varel_session'
//       max_age: 86400  // 24 hours
//       secure: true
//       http_only: true
//   }, mut db)!
//   app.use_middleware(session_mw)
pub fn new_session_middleware(config session.Config, mut db database.DB) !&SessionMiddleware {
	// Create postgres store (ONCE at startup, not per request)
	mut store_val := session.new_postgres_store(config, mut db)!
	store := &store_val

	return &SessionMiddleware{
		store: store
		config: config
	}
}

// handle implements IMiddleware.handle - processes each request
pub fn (mut mw SessionMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Try to load existing session from cookie (cookie contains only session ID)
	session_id := ctx.cookie(mw.config.cookie_name)

	// v0.3.1 FIX: Heap-allocate session to prevent zero-time corruption
	// When `mut sess` is stack-allocated and passed by reference (`&sess`), V can zero-initialize
	// the struct, causing timestamps to become "0000-00-00 00:00:00"
	mut sess_ptr := if session_id != '' {
		// Load session from database using ID
		sess := mw.store.load(session_id) or {
			// Invalid/expired session - create new one
			session.new_session(mw.config.max_age) or {
				return ctx.internal_error('Failed to create session')
			}
		}
		&sess  // Return heap-allocated pointer
	} else {
		// No session cookie - create new one
		sess := session.new_session(mw.config.max_age) or {
			return ctx.internal_error('Failed to create session')
		}
		&sess  // Return heap-allocated pointer
	}

	// Store session in context (CRITICAL: Set ctx.session so session helpers work)
	// No need to copy session.data - database doesn't trigger map.clone() crashes!
	ctx.session = sess_ptr
	ctx.set('__session_id', sess_ptr.id)
	ctx.set('__session_data', sess_ptr.data.str())
	if user_id := sess_ptr.user_id {
		ctx.set('__session_user_id', user_id.str())
	}

	// Call next handler (handler may modify session)
	mut resp := next(mut ctx)

	// Save session to database if not yet saved or if modified (v0.3.0: updated_at auto-set by trigger)
	if !sess_ptr.is_saved {
		mw.store.save(*sess_ptr) or {
			eprintln('[SessionMiddleware] Session save failed: ${err}')
			// Don't fail the request - session will be recreated next time
			return resp
		}
		sess_ptr.is_saved = true  // Mark as saved after successful save
	}

	// Set session ID cookie (only ID, not full session data)
	// Cookie is HttpOnly (prevent JS access) and Secure (HTTPS only)
	return resp.cookie(http.Cookie{
		name: mw.config.cookie_name
		value: sess_ptr.id
		path: mw.config.path
		domain: mw.config.domain
		max_age: mw.config.max_age
		secure: mw.config.secure
		http_only: mw.config.http_only
		same_site: match mw.config.same_site {
			.strict { http.same_site_strict }
			.lax { http.same_site_lax }
			.none { http.same_site_none }
		}
	})
}

// ========================================
// Convenience Function
// ========================================

// session_middleware is a convenience wrapper for new_session_middleware
// Provides consistent API with other middleware constructors
pub fn session_middleware(config session.Config, mut db database.DB) !&SessionMiddleware {
	return new_session_middleware(config, mut db)!
}
