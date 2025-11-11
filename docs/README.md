# Varel Web Framework Documentation

Welcome to the Varel documentation! Varel is a modern, fast, and thoughtfully-designed web framework for the V programming language.

## Quick Links

- **[GitHub Repository](https://github.com/leafscale/varel)**
- **[Getting Started](docs/guides/01_getting_started.md)** - Start here!
- **[API Reference](api/)** - Complete API documentation

---

## Guides

### Core Concepts

1. **[Getting Started](guides/01_getting_started.md)**
   - Installation
   - Your first application
   - Basic concepts
   - Project structure

2. **[Routing](guides/02_routing.md)**
   - HTTP methods
   - Route parameters
   - Query strings
   - Route groups
   - Wildcards
   - Performance

3. **[Middleware](guides/03_middleware.md)**
   - What is middleware?
   - Built-in middleware
   - Creating custom middleware
   - Middleware order

### Application Development

4. **[Controllers & MVC](guides/04_controllers.md)**
   - MVC architecture
   - Controller patterns
   - RESTful resources
   - Scaffolding
   - Code organization

5. **[Database](guides/05_database.md)**
   - PostgreSQL integration
   - One connection per worker (no pooling)
   - Transactions
   - Migrations
   - Query helpers

6. **[Templates](guides/06_templates.md)**
   - VeeMarker integration
   - Rendering views
   - Layouts
   - Template helpers

### Security & Sessions

7. **[Sessions & Auth](guides/07_sessions_auth.md)**
   - Session management
   - Cookie vs server-side sessions
   - Authentication
   - User management

8. **[Production Features](guides/08_production.md)**
   - Rate limiting
   - CSRF protection
   - File uploads
   - Response compression
   - Health checks

### Deployment

9. **[Deployment](guides/09_deployment.md)**
   - Deployment with Caddy
   - HTTPS setup
   - Environment configuration
   - Systemd services
   - Monitoring

### Command Line

10. **[CLI Reference](guides/10_cli_reference.md)**
    - Installation and setup
    - Project commands (new, init)
    - Scaffolding (generate scaffold, generate migration)
    - Database commands (migrate, rollback, status, create, drop, reset)
    - User management
    - Complete workflows
    - Troubleshooting

---

## API Reference

Complete API documentation for all Varel modules:

### Core Modules

- **[app](api/app.html)** - Application builder
- **[router](api/router.html)** - Routing system
- **[http](api/http.html)** - HTTP context, request, response
- **[middleware](api/middleware.html)** - Built-in middleware

### Features

- **[db](api/db.html)** - Database helpers
- **[session](api/session.html)** - Session management
- **[auth](api/auth.html)** - Authentication
- **[templates](api/templates.html)** - Template rendering

### Utilities

- **[server](api/server.html)** - HTTP server
- **[staticfs](api/staticfs.html)** - Static file serving
- **[testing](api/testing.html)** - Testing utilities

---

## Examples

Learn by example:

- **[examples/hello_world/](../examples/hello_world/)** - Simple "Hello, World!"
- **[examples/json_api/](../examples/json_api/)** - RESTful JSON API
- **[examples/blog/](../examples/blog/)** - Blog with database
- **[examples/auth/](../examples/auth/)** - Authentication example
- **[examples/production_features/](../examples/production_features/)** - Production features demo

---

## Quick Reference

### Create Application

```v
import app

fn main() {
    mut web_app := app.new('My App')
    web_app.get('/', index)!
    web_app.listen(':8080')
}
```

### Route Handlers

```v
fn index(mut ctx http.Context) http.Response {
    return ctx.html(200, '<h1>Hello, World!</h1>')
}

fn api_users(mut ctx http.Context) http.Response {
    users := [
        {'id': 1, 'name': 'Alice'},
        {'id': 2, 'name': 'Bob'},
    ]
    return ctx.json(200, users)
}
```

### Middleware

```v
import middleware

fn main() {
    mut web_app := app.new('My App')

    // Add middleware
    web_app.use(middleware.logger_default())
    web_app.use(middleware.recovery_default())
    web_app.use(middleware.cors_default())

    web_app.get('/', index)!
    web_app.listen(':8080')
}
```

### Route Groups

```v
fn main() {
    mut web_app := app.new('My App')

    // Admin routes
    admin := web_app.group('/admin')
    admin.use(middleware.auth_required())
    admin.get('/dashboard', dashboard)!

    // API routes
    api := web_app.group('/api')
    api.use(middleware.rate_limit_default())
    api.get('/users', api_users)!

    web_app.listen(':8080')
}
```

### Database

```v
import vareldb

// Configure database (in main.v)
fn main() {
    mut app := varel.new('My App')

    app.database(varel.DBConfig{
        host: 'localhost'
        port: 5432
        database: 'myapp'
        user: 'postgres'
        password: os.getenv('DB_PASSWORD') or { '' }
        sslmode: 'prefer'
        connect_timeout: 30
    })

    // Each worker creates one connection on first use
    app.listen(':8080')
}

// Use database in handlers via context
fn get_users(mut ctx varel.Context) varel.Response {
    mut db := ctx.db!  // Connection per worker
    rows := db.exec('SELECT * FROM users')!

    mut users := []User{}
    for row in rows {
        users << User{
            id: vareldb.to_int(row.vals[0])!
            name: vareldb.to_string(row.vals[1], '')
        }
    }
    return ctx.json_response(200, users)
}
```

---

## Framework Philosophy

Varel is designed with these principles:

1. **Simplicity** - Clean, intuitive APIs that are easy to learn
2. **Performance** - Multi-worker architecture, fast routing (O(k)), efficient middleware
3. **Flexibility** - Modular architecture that adapts to your needs
4. **Production-Ready** - Battle-tested features for real applications

## Architecture

Varel uses a **multi-worker process architecture** for high performance:

- **Master Process** - Spawns N worker processes (N = CPU count)
- **Worker Processes** - Separate OS processes with picoev event loops
- **SO_REUSEPORT** - Multiple workers bind to same port
- **Database** - One connection per worker (lazy initialization via `ctx.db`)
- **Performance** - ~236K req/sec, 9.1x faster than Veb framework

---

## Community

- **GitHub**: [@ctusa/varel](https://github.com/leafscale/varel)
- **V Discord**: [Join the V community](https://discord.gg/vlang)
- **Issues**: [Report bugs or request features](https://github.com/leafscale/varel/issues)

---

## Contributing

Varel is open source (MIT license) and welcomes contributions!

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

See [CONTRIBUTING.md](../CONTRIBUTING.md) for details.

---

## License

Varel is released under the **MIT License**. See [LICENSE](../LICENSE) for details.

---

## Acknowledgments

Varel is inspired by:
- **[Roda](https://roda.jeremyevans.net/)** - Ruby web framework (routing philosophy)
- **[Chi](https://github.com/go-chi/chi)** - Go router (radix tree performance)
- **[Gin](https://github.com/gin-gonic/gin)** - Go framework (middleware patterns)
- **[Rails](https://rubyonrails.org/)** - Ruby framework (conventions)

Special thanks to the V language community for their support and feedback.

---

**Ready to build something awesome? [Get Started →](guides/01_getting_started.md)**
