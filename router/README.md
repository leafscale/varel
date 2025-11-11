# Varel Router

High-performance HTTP router using a radix tree data structure with O(k) complexity where k = path depth.

## Features

- **Fast routing**: Radix tree provides O(k) lookup time
- **Route parameters**: Support for `:param` style parameters
- **Catch-all routes**: Support for `*path` catch-all segments
- **HTTP method routing**: Separate routing trees per HTTP method
- **Priority-based matching**: Static routes > Parameter routes > Catchall routes
- **Zero allocations**: Minimal heap allocations during route matching
- **Conflict detection**: Detects and reports ambiguous route patterns

## Usage

### Basic Routing

```v
import router

mut r := router.new_router()

// Register routes
r.get('/') { |ctx| router.Response{ status_code: 200, body: 'Home' } }!
r.get('/posts') { |ctx| router.Response{ status_code: 200, body: 'Posts' } }!
r.post('/posts') { |ctx| router.Response{ status_code: 201, body: 'Created' } }!

// Match a route
result := r.match_route('GET', '/posts')
if result.matched {
    handler := r.get_handler('GET', result.handler_id)?
    response := handler(ctx)
}
```

### Parameter Routes

```v
// Single parameter
r.get('/posts/:id') { |ctx|
    post_id := ctx.params['id']
    router.Response{ status_code: 200, body: 'Post ${post_id}' }
}!

// Multiple parameters
r.get('/users/:user_id/posts/:post_id') { |ctx|
    user_id := ctx.params['user_id']
    post_id := ctx.params['post_id']
    router.Response{ status_code: 200, body: 'User ${user_id}, Post ${post_id}' }
}!
```

### Catch-All Routes

```v
// Serve static files
r.get('/static/*filepath') { |ctx|
    filepath := ctx.params['filepath']
    // Serve file at filepath
    router.Response{ status_code: 200, body: 'File: ${filepath}' }
}!
```

## Route Priority

Routes are matched in the following priority order:

1. **Static routes** - Exact path matches (e.g., `/posts/new`)
2. **Parameter routes** - Dynamic segments (e.g., `/posts/:id`)
3. **Catch-all routes** - Wildcard matches (e.g., `/static/*path`)

This means `/posts/new` will match before `/posts/:id` even if the parameter route was registered first.

## Architecture

### Radix Tree

The router uses a compressed radix tree (also called a Patricia trie) for efficient route storage and lookup:

- **Nodes** represent path segments or prefixes
- **Edges** are labeled with path characters
- **Leaves** contain handler references

### Node Types

- `static` - Fixed path segment (e.g., `/posts`)
- `param` - Parameter segment (e.g., `/:id`)
- `catchall` - Catch-all segment (e.g., `/*path`)

### HTTP Method Trees

Each HTTP method (GET, POST, PUT, DELETE, etc.) has its own radix tree. This allows the same path to have different handlers for different methods.

## Performance

Typical performance characteristics:

- **Static routes**: < 500ns per lookup
- **Parameter routes**: < 1μs per lookup
- **Scales to 10,000+ routes** with minimal performance degradation

Run benchmarks with:

```bash
v run src/router/router_bench.v
```

## Path Normalization

Paths are automatically normalized:

- Leading slash ensured: `posts` → `/posts`
- Trailing slashes removed: `/posts/` → `/posts`
- Consecutive slashes collapsed: `//posts///comments` → `/posts/comments`

## Validation

The router validates route patterns:

- ✅ `/posts`
- ✅ `/posts/:id`
- ✅ `/files/*path`
- ❌ `/posts/` ` (spaces not allowed)
- ❌ `/posts/:` (empty parameter name)
- ❌ `/posts/*/other` (catchall must be last)

## Implementation Details

### Files

- `types.v` - Core type definitions
- `radix_node.v` - Radix tree node structure
- `radix_tree.v` - Tree insertion and lookup logic
- `path_parser.v` - Path normalization and validation
- `router.v` - High-level HTTP method routing API
- `router_test.v` - Comprehensive test suite
- `router_bench.v` - Performance benchmarks

### Algorithms

**Insertion** (O(k) where k = path segments):
1. Walk tree finding longest common prefix with existing nodes
2. Split nodes when partial matches occur
3. Add new node as child
4. Assign handler ID

**Lookup** (O(k) where k = path depth):
1. Start at method-specific tree root
2. Match path segments against node children (static first, then params, then catchall)
3. Extract parameters during traversal
4. Return handler ID and parameters

## Future Optimizations

- Pre-allocated parameter storage for common cases
- Node priority sorting for faster common route access
- Memory pooling for reduced allocations

## References

- [httprouter](https://github.com/julienschmidt/httprouter) - Go radix tree router
- [Chi](https://github.com/go-chi/chi) - Go router with radix tree
- [Roda](https://roda.jeremyevans.net/) - Ruby web framework with routing tree

