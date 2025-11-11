# Varel HTTP Layer

Clean, ergonomic HTTP abstractions for building web applications in V.

## Overview

The Varel HTTP layer provides:

- **Request** - Server-focused request wrapper with query params, forms, JSON, cookies
- **Response** - Fluent response builder with status helpers and content-type setters
- **Context** - Unified request/response with convenience methods
- **Hybrid Design** - Custom API leveraging V's robust stdlib (urllib, multipart, cookies)

## Architecture

### Hybrid Approach

**What We Leverage from V:**
- `net.urllib` - URL and query string parsing (RFC 3986 compliant)
- `net.http.parse_multipart_form()` - File upload handling
- `net.http.parse_cookie()` - Cookie parsing
- `net.http.Status` - HTTP status codes
- `net.http.Server` - Worker pool infrastructure

**What We Built:**
- Clean Request/Response/Context types
- Form parsing with multi-value support
- JSON integration helpers
- Cookie builder with immutable pattern
- Convenience methods for common operations

## Request

The `Request` type wraps V's `http.Request` with a server-focused API.

### Query Parameters

```v
// Single value
user_id := req.query_param('user_id')

// Multiple values (e.g., ?tags=go&tags=web)
tags := req.query_params('tags')

// Check existence
if req.has_query('page') {
    page := req.query_param('page')
}
```

### Form Data

```v
// Parse URL-encoded form (application/x-www-form-urlencoded)
mut req := new_request(&raw_request)
req.parse_form()!

// Single value
name := req.form_value('name')

// Multiple values
interests := req.form_values('interests')
```

### JSON

```v
struct User {
    name  string
    email string
}

// Decode JSON body
user := req.json[User]()!

// Check if request is JSON
if req.is_json() {
    // Handle JSON request
}
```

### Multipart Forms (File Uploads)

```v
mut req := new_request(&raw_request)
req.parse_multipart_form()!

// Get uploaded file
if file := req.file('avatar') {
    println('Filename: ${file.filename}')
    println('Content-Type: ${file.content_type}')
    println('Size: ${file.data.len} bytes')
}

// Get form field from multipart
username := req.form_value('username')
```

### Headers

```v
// Get header
content_type := req.content_type()
user_agent := req.user_agent()

// Custom header
api_key := req.header('X-API-Key')
```

### Cookies

```v
// Get cookie value
session_id := req.cookie('session_id')

// Check if cookie exists
if req.has_cookie('remember_me') {
    // Handle remembered session
}
```

### HTTP Method Checks

```v
if req.is_get() { /* ... */ }
if req.is_post() { /* ... */ }
if req.is_put() { /* ... */ }
if req.is_delete() { /* ... */ }
if req.is_patch() { /* ... */ }
```

## Response

The `Response` type provides a fluent API for building HTTP responses.

### Status Codes

```v
mut resp := new_response()

// Set status code
resp.status_code = 200

// Or use helper methods
resp = resp.ok()                    // 200
resp = resp.created()               // 201
resp = resp.no_content()            // 204
resp = resp.moved_permanently()     // 301
resp = resp.found()                 // 302
resp = resp.bad_request()           // 400
resp = resp.unauthorized()          // 401
resp = resp.forbidden()             // 403
resp = resp.not_found()             // 404
resp = resp.internal_error()        // 500
```

### Content Types

```v
mut resp := new_response()

// Plain text
resp.status_code = 200
resp = resp.text('Hello, World!')

// HTML
resp.status_code = 200
resp = resp.html('<h1>Title</h1>')

// JSON
resp.status_code = 200
resp = resp.json(user)

// XML
resp.status_code = 200
resp = resp.xml('<root><item>data</item></root>')

// Custom content type
resp.status_code = 200
resp = resp.content_type('application/pdf')
resp.body = pdf_data
```

### Headers

```v
mut resp := new_response()

// Add custom header
resp = resp.header('X-Custom-Header', 'value')

// Set location (for redirects)
resp.status_code = 302
resp = resp.location('/login')
```

### Cookies

```v
mut resp := new_response()

// Simple cookie
c := cookie('session_id', 'abc123')
resp = resp.cookie(c)

// Cookie with options
c := cookie('session_id', 'abc123')
    .with_path('/app')
    .with_domain('example.com')
    .with_max_age(3600)
    .make_secure()
    .make_http_only()
    .with_same_site(same_site_strict)

resp = resp.cookie(c)
```

## Context

The `Context` type unifies Request and Response with convenience methods.

### Request Access

```v
fn handler(mut ctx Context) Response {
    // Query parameters
    page := ctx.query('page')
    tags := ctx.query_all('tags')

    // Route parameters (from router)
    user_id := ctx.param('user_id')

    // Form data
    name := ctx.form('name')
    interests := ctx.form_all('interests')

    // Headers
    api_key := ctx.header('X-API-Key')

    // Cookies
    session := ctx.cookie('session_id')

    // JSON
    user := ctx.json[User]()!

    // Method checks
    if ctx.is_post() { /* ... */ }

    // Path and method
    path := ctx.path()
    method := ctx.method()

    return ctx.ok('Success')
}
```

### Response Helpers

```v
fn handler(mut ctx Context) Response {
    // Simple text response
    return ctx.text(200, 'Hello, World!')

    // HTML response
    return ctx.html(200, '<h1>Title</h1>')

    // JSON response
    return ctx.json_response(200, user)

    // Quick OK
    return ctx.ok('Success')

    // Created with JSON
    return ctx.created(new_user)

    // No content
    return ctx.no_content()
}
```

### Error Responses

```v
fn handler(mut ctx Context) Response {
    // 400 Bad Request
    return ctx.bad_request('Invalid input')

    // 401 Unauthorized
    return ctx.unauthorized('Authentication required')

    // 403 Forbidden
    return ctx.forbidden('Access denied')

    // 404 Not Found
    return ctx.not_found('Page not found')

    // 500 Internal Server Error
    return ctx.internal_error('Something went wrong')
}
```

### Redirects

```v
fn handler(mut ctx Context) Response {
    // Temporary redirect (302)
    return ctx.redirect_temporary('/login')

    // Permanent redirect (301)
    return ctx.redirect_permanent('/new-url')

    // Custom status redirect
    return ctx.redirect('/other', 307)
}
```

### Setting Cookies

```v
fn handler(mut ctx Context) Response {
    // Set cookie on context
    c := cookie('session_id', 'abc123')
        .with_max_age(3600)
        .make_http_only()

    ctx.set_cookie(c)

    return ctx.ok('Cookie set')
}
```

## Complete Example

```v
import router
import server
import http as vhttp

fn main() {
    mut r := router.new_router()

    r.get('/', home_handler) or { panic(err) }
    r.get('/users/:id', get_user_handler) or { panic(err) }
    r.post('/users', create_user_handler) or { panic(err) }

    config := server.ServerConfig{
        addr: ':8080'
        workers: 4
    }

    mut srv := server.new_server(config, r)
    srv.listen_and_serve() or { panic(err) }
}

fn home_handler(mut ctx vhttp.Context) vhttp.Response {
    return ctx.html(200, '<h1>Welcome to Varel!</h1>')
}

struct User {
    id    int
    name  string
    email string
}

fn get_user_handler(mut ctx vhttp.Context) vhttp.Response {
    user_id := ctx.param('id')

    // Fetch user from database...
    user := User{
        id: user_id.int()
        name: 'John Doe'
        email: 'john@example.com'
    }

    return ctx.json_response(200, user)
}

fn create_user_handler(mut ctx vhttp.Context) vhttp.Response {
    // Parse JSON body
    user := ctx.json[User]() or {
        return ctx.bad_request('Invalid JSON')
    }

    // Validate
    if user.name == '' || user.email == '' {
        return ctx.bad_request('Name and email required')
    }

    // Save to database...
    new_user := User{
        id: 123
        ...user
    }

    return ctx.created(new_user)
}
```

## Performance

The HTTP layer is designed for minimal overhead:

- **Zero-copy where possible** - Direct struct access
- **Lazy parsing** - Form and multipart data parsed on demand
- **Efficient routing** - O(k) radix tree lookup
- **Worker pool** - Concurrent request handling via V's http.Server

## Testing

Run HTTP layer tests:

```bash
v test src/http/
```

Comprehensive test coverage includes:
- Request query parameter parsing
- Form data parsing (single and multi-value)
- JSON encoding/decoding
- Cookie parsing and setting
- Response status helpers
- Response content-type setters
- Context convenience methods

## Implementation Files

- `types.v` - Cookie and FormFile type definitions
- `request.v` - Request wrapper (200+ lines)
- `response.v` - Response builder (213 lines)
- `context.v` - Context convenience methods (189 lines)
- `cookies.v` - Cookie helpers (93 lines)
- `status.v` - Status code constants (56 lines)
- `http_test.v` - Comprehensive unit tests

## Future Enhancements

Potential additions for future phases:

- Streaming responses
- WebSocket support
- Server-Sent Events (SSE)
- Request body size limits
- Custom error handlers
- Response compression
- Content negotiation helpers
