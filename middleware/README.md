# Middleware System

Varel's middleware system provides a flexible way to process HTTP requests before they reach your handlers and modify responses before they're sent to clients.

## Overview

Middleware in Varel follows the Chi/Express pattern where middleware functions wrap handlers:

```v
pub type Middleware = fn (next http.HandlerFunc) http.HandlerFunc
```

Middleware can:
- Execute code before the handler (authentication, logging, etc.)
- Modify the request context
- Execute code after the handler (response modification)
- Short-circuit the chain and return early (authentication failures, etc.)

## Middleware Chain

The `MiddlewareChain` manages a stack of middleware functions:

```v
mut chain := middleware.new_chain()
chain.use(middleware.logger_default())
chain.use(middleware.recovery_default())
chain.use(middleware.request_id())
```

**Execution Order**: Middleware executes in the order it was added:
```
Request → mw1 → mw2 → mw3 → Handler → mw3 → mw2 → mw1 → Response
```

## Built-in Middleware

### Logger

Logs HTTP requests with configurable formats:

```v
// Default (combined format)
r.use(middleware.logger_default())

// Custom configuration
r.use(middleware.logger(middleware.LoggerConfig{
    format: 'dev'  // 'dev', 'common', 'combined'
    skip_paths: ['/health', '/metrics']
}))
```

**Output formats**:
- `dev`: Colored, concise output for development
- `common`: Common Log Format (CLF)
- `combined`: Combined Log Format (CLF + referer + user-agent)

### Recovery

Handles panics gracefully (placeholder for V's error handling):

```v
r.use(middleware.recovery_default())

// Custom configuration
r.use(middleware.recovery(middleware.RecoveryConfig{
    print_stack: true
    development: true
}))
```

### CORS

Cross-Origin Resource Sharing middleware:

```v
// Permissive defaults (allows all origins)
r.use(middleware.cors_default())

// Strict configuration
r.use(middleware.cors_strict(['https://example.com']))

// Full configuration
r.use(middleware.cors(middleware.CORSConfig{
    allowed_origins: ['https://example.com', 'https://app.example.com']
    allowed_methods: ['GET', 'POST', 'PUT', 'DELETE']
    allowed_headers: ['Content-Type', 'Authorization']
    exposed_headers: ['X-Request-ID']
    max_age: 3600
    allow_credentials: true
}))
```

### Request ID

Adds unique IDs to requests for tracking:

```v
// Default (uses X-Request-ID header)
r.use(middleware.request_id())

// Custom configuration
r.use(middleware.request_id_middleware(middleware.RequestIDConfig{
    header: 'X-Trace-ID'
    generator: my_id_generator
}))

// Access in handler
fn handler(mut ctx http.Context) http.Response {
    id := ctx.get('request_id')
    println('Processing request: ${id}')
    return ctx.text(200, 'OK')
}
```

## Router Integration

### Global Middleware

Applied to all routes:

```v
mut r := router.new_router()
r.use(middleware.logger_default())
r.use(middleware.recovery_default())

r.get('/', handler) or { panic(err) }
r.get('/api/users', users_handler) or { panic(err) }
```

### Router Groups

Apply middleware to specific route groups:

```v
// API routes with CORS
mut api := r.group('/api')
api.use(middleware.cors_default())

api.get('/users', users_handler) or { panic(err) }
api.post('/users', create_user_handler) or { panic(err) }

// Admin routes with authentication
mut admin := r.group('/admin')
admin.use(auth_middleware())

admin.get('/dashboard', dashboard_handler) or { panic(err) }
```

### Nested Groups

Groups can be nested with inherited middleware:

```v
// Base API group
mut api := r.group('/api')
api.use(middleware.cors_default())

// v1 API with additional middleware
mut v1 := api.subgroup('/v1')
v1.use(rate_limit_middleware())

v1.get('/users', users_v1_handler) or { panic(err) }
```

## Writing Custom Middleware

### Basic Middleware

```v
fn my_middleware() middleware.Middleware {
    return fn (next http.HandlerFunc) http.HandlerFunc {
        return fn [next] (mut ctx http.Context) http.Response {
            // Before handler
            ctx.set('custom_value', 'hello')

            // Call next handler
            resp := next(mut ctx)

            // After handler (modify response)
            return resp
        }
    }
}
```

### Middleware with Configuration

```v
struct MyConfig {
    enabled bool = true
    value   string
}

fn my_middleware(config MyConfig) middleware.Middleware {
    return fn [config] (next http.HandlerFunc) http.HandlerFunc {
        return fn [next, config] (mut ctx http.Context) http.Response {
            if !config.enabled {
                return next(mut ctx)
            }

            ctx.set('config_value', config.value)
            return next(mut ctx)
        }
    }
}

// Usage
r.use(my_middleware(MyConfig{ value: 'test' }))
```

### Early Return (Short-circuit)

```v
fn auth_middleware() middleware.Middleware {
    return fn (next http.HandlerFunc) http.HandlerFunc {
        return fn [next] (mut ctx http.Context) http.Response {
            token := ctx.header('Authorization')

            if token == '' {
                // Short-circuit: don't call next handler
                return ctx.unauthorized('Authentication required')
            }

            // Validate token...
            if !is_valid(token) {
                return ctx.forbidden('Invalid token')
            }

            // Token valid, proceed
            ctx.set('user_id', extract_user_id(token))
            return next(mut ctx)
        }
    }
}
```

### Response Modification

```v
fn add_security_headers() middleware.Middleware {
    return fn (next http.HandlerFunc) http.HandlerFunc {
        return fn [next] (mut ctx http.Context) http.Response {
            mut resp := next(mut ctx)

            // Add security headers to response
            resp = resp.header('X-Frame-Options', 'DENY')
            resp = resp.header('X-Content-Type-Options', 'nosniff')
            resp = resp.header('X-XSS-Protection', '1; mode=block')

            return resp
        }
    }
}
```

## Context Storage

Middleware can store data in the context for use by handlers or other middleware:

```v
// Middleware sets value
fn middleware_a() middleware.Middleware {
    return fn (next http.HandlerFunc) http.HandlerFunc {
        return fn [next] (mut ctx http.Context) http.Response {
            ctx.set('user_id', '123')
            ctx.set('role', 'admin')
            return next(mut ctx)
        }
    }
}

// Handler reads value
fn handler(mut ctx http.Context) http.Response {
    user_id := ctx.get('user_id')
    role := ctx.get('role')

    if ctx.has('user_id') {
        println('User: ${user_id}, Role: ${role}')
    }

    return ctx.text(200, 'OK')
}
```

## Best Practices

1. **Order matters**: Place authentication before logging to avoid logging sensitive data
2. **Early returns**: Use short-circuit returns for efficiency
3. **Context storage**: Use the context for request-scoped data
4. **Error handling**: Handle errors gracefully with proper status codes
5. **Performance**: Keep middleware lightweight for high throughput
6. **Composability**: Design middleware to be composable and reusable

## Performance

The middleware chain is built once when routes are registered, not on every request. This provides:
- O(1) overhead per middleware
- No runtime reflection
- Compile-time type safety
- Zero allocations for empty chains
