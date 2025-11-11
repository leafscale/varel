/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/rate_limit.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Rate limiting middleware using token bucket algorithm

******************************************************************************/

module middleware

import http
import time
import sync

// RateLimitConfig configures rate limiting behavior
pub struct RateLimitConfig {
pub:
	requests_per_window int = 100              // Number of requests allowed
	window_duration     time.Duration = time.minute // Time window
	key_func            fn (mut http.Context) string = default_key_func // Function to extract rate limit key
	skip_successful     bool                   // Only count failed requests
	message             string = 'Rate limit exceeded. Please try again later.'
}

// ========================================
// v0.2.0: Struct-Based Rate Limit Middleware
// ========================================

// TokenBucket implements the token bucket algorithm
struct TokenBucket {
mut:
	tokens          f64
	max_tokens      f64
	refill_rate     f64       // Tokens per second
	last_refill     time.Time
	lock            sync.Mutex
}

// RateLimiter manages rate limiting per key
struct RateLimiter {
mut:
	buckets map[string]&TokenBucket
	config  RateLimitConfig
	lock    sync.RwMutex
}

// RateLimitMiddleware handles request rate limiting using token bucket algorithm
// STATEFUL middleware - maintains mutable buckets map across requests
pub struct RateLimitMiddleware {
mut:
	limiter RateLimiter
}

// new_rate_limit_middleware creates a new rate limit middleware
pub fn new_rate_limit_middleware(config RateLimitConfig) &RateLimitMiddleware {
	return &RateLimitMiddleware{
		limiter: RateLimiter{
			buckets: {}
			config: config
			lock: sync.new_rwmutex()
		}
	}
}

// handle implements IMiddleware.handle - rate limits requests by key
pub fn (mut mw RateLimitMiddleware) handle(mut ctx http.Context, next http.HandlerFunc) http.Response {
	// Get rate limit key (typically IP address)
	key := mw.limiter.config.key_func(mut ctx)

	// Check if request is allowed
	allowed := check_rate_limit(key, mw.limiter.config, mut mw.limiter)

	if !allowed {
		// Rate limit exceeded
		mut resp := http.new_response()
		resp.status_code = 429 // Too Many Requests
		resp = resp.text(mw.limiter.config.message)
		resp = resp.header('Retry-After', mw.limiter.config.window_duration.seconds().str())
		return resp
	}

	// Allow request
	return next(mut ctx)
}

// cleanup_old_buckets removes inactive buckets (call periodically if needed)
pub fn (mut mw RateLimitMiddleware) cleanup_old_buckets(max_idle time.Duration) {
	mw.limiter.cleanup_old_buckets(max_idle)
}

// Default key function extracts IP address
fn default_key_func(mut ctx http.Context) string {
	// Try X-Forwarded-For first (if behind proxy)
	forwarded := ctx.header('X-Forwarded-For')
	if forwarded != '' {
		// Take first IP if multiple
		parts := forwarded.split(',')
		return parts[0].trim_space()
	}

	// Fall back to X-Real-IP
	real_ip := ctx.header('X-Real-IP')
	if real_ip != '' {
		return real_ip
	}

	// Fall back to remote address from context
	remote_addr := ctx.get('remote_addr')
	if remote_addr != '' {
		return remote_addr
	}

	// Default fallback
	return 'unknown'
}

// check_rate_limit checks if a request should be allowed
fn check_rate_limit(key string, config RateLimitConfig, mut limiter RateLimiter) bool {
	limiter.lock.@rlock()
	mut bucket := limiter.buckets[key] or {
		limiter.lock.runlock()

		// Create new bucket
		limiter.lock.@lock()
		defer { limiter.lock.unlock() }

		// Check again (another goroutine may have created it)
		mut bucket_check := limiter.buckets[key] or {
			// Create new bucket
			mut new_bucket := new_token_bucket(config)
			limiter.buckets[key] = new_bucket
			return new_bucket.consume()
		}
		return bucket_check.consume()
	}
	limiter.lock.runlock()

	// Try to consume a token
	return bucket.consume()
}

// new_token_bucket creates a new token bucket
fn new_token_bucket(config RateLimitConfig) &TokenBucket {
	max_tokens := f64(config.requests_per_window)
	window_seconds := config.window_duration.seconds()
	refill_rate := max_tokens / window_seconds

	return &TokenBucket{
		tokens: max_tokens
		max_tokens: max_tokens
		refill_rate: refill_rate
		last_refill: time.now()
		lock: sync.new_mutex()
	}
}

// consume tries to consume one token, returns true if allowed
fn (mut bucket TokenBucket) consume() bool {
	bucket.lock.@lock()
	defer { bucket.lock.unlock() }

	// Refill tokens based on time elapsed
	bucket.refill()

	// Check if we have tokens available
	if bucket.tokens >= 1.0 {
		bucket.tokens -= 1.0
		return true
	}

	return false
}

// refill adds tokens based on time elapsed
fn (mut bucket TokenBucket) refill() {
	now := time.now()
	elapsed := now - bucket.last_refill
	elapsed_seconds := elapsed.seconds()

	if elapsed_seconds > 0 {
		// Add tokens based on time elapsed
		tokens_to_add := bucket.refill_rate * elapsed_seconds
		bucket.tokens += tokens_to_add

		// Cap at maximum
		if bucket.tokens > bucket.max_tokens {
			bucket.tokens = bucket.max_tokens
		}

		bucket.last_refill = now
	}
}

// cleanup_old_buckets removes inactive buckets (call periodically)
pub fn (mut limiter RateLimiter) cleanup_old_buckets(max_idle time.Duration) {
	limiter.lock.@lock()
	defer { limiter.lock.unlock() }

	mut keys_to_remove := []string{}
	now := time.now()

	for key, bucket in limiter.buckets {
		// Check if bucket hasn't been used recently
		idle_time := now - bucket.last_refill
		if idle_time > max_idle {
			keys_to_remove << key
		}
	}

	// Remove old buckets
	for key in keys_to_remove {
		limiter.buckets.delete(key)
	}
}

