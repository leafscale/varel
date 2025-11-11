# Static File Serving

Varel provides efficient static file serving with built-in support for caching, content-type detection, and directory indexes.

## Quick Start

```v
import router
import static

mut r := router.new_router()

// Serve files from ./public directory
r.get('/static/*path', static.file_server(static.StaticConfig{
    root: './public'
})) or { panic(err) }
```

## Configuration

The `StaticConfig` struct provides full control over static file serving:

```v
pub struct StaticConfig {
pub:
    root         string   // Root directory for static files
    index_files  []string // Default index files (default: ['index.html', 'index.htm'])
    enable_index bool     // Enable directory index serving (default: true)
    max_age      int      // Cache-Control max-age in seconds (default: 0 = no caching)
    enable_etag  bool     // Enable ETag generation (default: true)
}
```

### Basic Configuration

```v
r.get('/assets/*path', static.file_server(static.StaticConfig{
    root: './assets'
})) or { panic(err) }
```

### With Caching

```v
r.get('/assets/*path', static.file_server(static.StaticConfig{
    root: './assets'
    max_age: 86400  // 24 hours
    enable_etag: true
})) or { panic(err) }
```

### Custom Index Files

```v
r.get('/docs/*path', static.file_server(static.StaticConfig{
    root: './documentation'
    index_files: ['index.html', 'readme.html', 'README.md']
    enable_index: true
})) or { panic(err) }
```

### Disable Directory Indexes

```v
r.get('/downloads/*path', static.file_server(static.StaticConfig{
    root: './files'
    enable_index: false  // Only serve files, not directories
})) or { panic(err) }
```

## Features

### Content-Type Detection

Automatic MIME type detection based on file extensions:

| Extension | Content-Type |
|-----------|--------------|
| `.html`, `.htm` | `text/html; charset=utf-8` |
| `.css` | `text/css; charset=utf-8` |
| `.js`, `.mjs` | `application/javascript; charset=utf-8` |
| `.json` | `application/json; charset=utf-8` |
| `.png` | `image/png` |
| `.jpg`, `.jpeg` | `image/jpeg` |
| `.svg` | `image/svg+xml` |
| `.woff`, `.woff2` | `font/woff`, `font/woff2` |
| `.mp4` | `video/mp4` |
| `.pdf` | `application/pdf` |

See `src/static/mime.v` for the complete list of supported MIME types.

### Caching Headers

#### Cache-Control

When `max_age` is set, the server sends `Cache-Control` headers:

```
Cache-Control: public, max-age=3600
```

#### Last-Modified

All files include a `Last-Modified` header based on file modification time:

```
Last-Modified: Mon, 11 Oct 2025 10:30:00 GMT
```

#### ETag

When `enable_etag: true`, the server generates ETags based on file mtime and size:

```
ETag: "1728642600-4096"
```

The server automatically returns `304 Not Modified` when the client sends a matching `If-None-Match` header.

### Directory Index

When a directory is requested and `enable_index: true`:

1. Server looks for index files in order: `index.html`, `index.htm` (or custom list)
2. If found, serves the index file
3. If not found, returns 404

Example:
```
GET /docs/         → serves /docs/index.html if it exists
GET /docs/api/     → serves /docs/api/index.html if it exists
```

### Security

#### Path Traversal Prevention

The file server automatically prevents directory traversal attacks:

```v
GET /static/../../../etc/passwd  → 403 Forbidden
GET /static/..%2F..%2Fetc/passwd → 403 Forbidden
```

Any path containing `..` is rejected with a `403 Forbidden` response.

## Examples

### Single Directory

```v
// Serve everything from ./public
r.get('/static/*path', static.file_server(static.StaticConfig{
    root: './public'
})) or { panic(err) }
```

Directory structure:
```
public/
├── index.html
├── css/
│   └── style.css
├── js/
│   └── app.js
└── images/
    └── logo.png
```

Access files:
- `GET /static/` → `public/index.html`
- `GET /static/css/style.css` → `public/css/style.css`
- `GET /static/js/app.js` → `public/js/app.js`
- `GET /static/images/logo.png` → `public/images/logo.png`

### Multiple Static Routes

```v
// CDN assets with long cache
r.get('/cdn/*path', static.file_server(static.StaticConfig{
    root: './cdn'
    max_age: 31536000  // 1 year
    enable_etag: true
})) or { panic(err) }

// User uploads with short cache
r.get('/uploads/*path', static.file_server(static.StaticConfig{
    root: './uploads'
    max_age: 3600  // 1 hour
    enable_index: false
})) or { panic(err) }

// Documentation with index
r.get('/docs/*path', static.file_server(static.StaticConfig{
    root: './docs'
    index_files: ['index.html', 'readme.html']
})) or { panic(err) }
```

### With Middleware

```v
// Static files with logging and CORS
mut static_group := r.group('/public')
static_group.use(middleware.logger_default())
static_group.use(middleware.cors_default())

static_group.get('/*path', static.file_server(static.StaticConfig{
    root: './public'
    max_age: 86400
})) or { panic(err) }
```

## Performance Tips

1. **Enable caching**: Set appropriate `max_age` for static assets
2. **Enable ETags**: Allows browsers to use cached content with validation
3. **Use CDN**: For production, serve static files from a CDN
4. **Compress files**: Pre-compress assets (gzip/brotli) and serve with compression middleware
5. **Group by cache policy**: Separate routes for different caching strategies

## HTTP Status Codes

| Status | When |
|--------|------|
| `200 OK` | File served successfully |
| `304 Not Modified` | ETag matches (file not changed) |
| `403 Forbidden` | Path contains `..` (traversal attempt) |
| `404 Not Found` | File doesn't exist or directory without index |
| `500 Internal Server Error` | File read error or stat error |

## Best Practices

1. **Root outside source**: Place static files outside your source tree
2. **Separate by type**: Use different routes for different asset types
3. **Version assets**: Use versioned filenames for cache busting (e.g., `app.v1.2.3.js`)
4. **Serve index files**: Enable directory indexes for documentation
5. **Security**: Never serve from sensitive directories (`.git`, `src`, etc.)
6. **Production**: Use a reverse proxy (nginx, Caddy) or CDN for static files in production

## Advanced: Custom Handler

For more control, create a custom static file handler:

```v
fn custom_static_handler(mut ctx http.Context) http.Response {
    // Get path from context
    path := ctx.param('path')

    // Custom logic
    if path.ends_with('.html') {
        // Process HTML files differently
    }

    // Use static file server
    config := static.StaticConfig{
        root: './public'
        max_age: 3600
    }

    return static.file_server(config)(mut ctx)
}

r.get('/custom/*path', custom_static_handler) or { panic(err) }
```
