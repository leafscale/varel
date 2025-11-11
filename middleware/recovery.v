/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/recovery.v (v0.2.0 - struct-based)
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Recovery middleware to catch panics and return 500

******************************************************************************/

module middleware

import http

pub struct RecoveryConfig {
pub:
	print_stack   bool = true
	development   bool
	custom_handler ?fn (mut http.Context, string) http.Response
}

// ========================================
// v0.2.0: Struct-Based Recovery Middleware
// ========================================

// RecoveryMiddleware handles panic recovery and error handling
// Stateless middleware (no mutable state), but follows struct pattern for consistency
pub struct RecoveryMiddleware {
	config RecoveryConfig
}

// new_recovery_middleware creates a new recovery middleware
pub fn new_recovery_middleware(config RecoveryConfig) &RecoveryMiddleware {
	return &RecoveryMiddleware{
		config: config
	}
}

// handle implements IMiddleware.handle - recovers from errors/panics
pub fn (mut mw RecoveryMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Note: V doesn't have panic/recover like Go
	// We'll handle Option/Result errors gracefully
	// In a production system, you'd want proper error handling

	// For now, we'll just call the next handler
	// V's error handling with `!` will propagate errors naturally
	resp := next(mut ctx)

	return resp
}


// Note: In V, panic recovery works differently than Go
// V uses Result types (!) for error handling
// If we want true panic recovery, we'd need to use V's error handling mechanisms
// For now, this is a placeholder that can be enhanced when V adds better panic recovery
