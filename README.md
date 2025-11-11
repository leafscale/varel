# Varel

A flexible, high-performance web framework for V inspired by Roda.

## Status

🚧 **Early Development** - Not ready for production use yet.

Varel is currently in active development. **Phase 5 (Templates & MVC)** is **in progress**!

### Core Features Available Now

- ✅ Radix tree router with O(k) parameter extraction
- ✅ Middleware system with chainable middleware (global, group, route)
- ✅ Static file serving with caching and MIME types
- ✅ Application framework with builder pattern
- ✅ HTTP request/response handling with Context
- ✅ Signal handling & graceful shutdown
- ✅ Health check endpoints (/health, /ready)
- ✅ Beautiful error pages (404, 500, 503)
- ✅ **VeeMarker template rendering** (configured by default!)
- ✅ **MVC architecture** (controllers, views, layouts)
- ✅ **CLI scaffolding** (`varel new`, `varel serve`, `varel generate`)
- ✅ PostgreSQL database integration with vareldb module
- ✅ Session management (PostgreSQL-backed with JSONB storage)
- ✅ Authentication middleware with bcrypt password hashing
- ✅ Working examples (hello_world, auth_demo, API server)

## Overview

Varel combines the simplicity of Roda's routing philosophy with V's performance and type safety. It's designed for developers who value flexibility and control over their web applications.

### Key Features

- **Single-process architecture** - Fast picoev event loop with async I/O for high performance
- **Roda-inspired routing** - Progressive path consumption with radix tree performance (O(k) lookups)
- **Flexible middleware** - Three-level middleware system (global, group, route)
- **MVC architecture** - Rails-style controllers with automatic routing
- **VeeMarker templates** - FreeMarker-compatible template engine, built for V
- **Pure V** - No C dependencies, Linux-first, uses V stdlib + pure V modules
- **PostgreSQL integration** - Direct SQL with vareldb helpers, single connection per process
- **Built-in authentication** - Session management and auth middleware
- **CLI scaffolding** - Generate complete CRUD resources with one command
- **LXD development** - Isolated containers with PostgreSQL, Redis, and Caddy

## Design Philosophy

1. **Simplicity** - Clear, readable code over clever abstractions
2. **Flexibility** - Build exactly what you need, no more, no less
3. **Performance** - Fast routing with O(k) lookups, zero-allocation where possible
4. **Convention over configuration** - Smart defaults, but fully customizable

## Performance

Varel's single-process architecture with picoev event loop delivers exceptional performance:

- **Expected >50K requests/sec** on modern hardware
- **O(k) radix tree routing** for consistent fast lookups
- **Async I/O** with picoev (epoll on Linux)
- **Zero-copy operations** for direct request/response handling
- **Fast compilation** with pure V, no C dependencies

Architecture details (v0.4.0):
- Single process with picoev event loop
- Async I/O handles concurrency efficiently
- One database connection per process
- Simple signal handlers for graceful shutdown

## Quick Start

### Option 1: Using Varel CLI (Recommended)

```bash
# 1. Clone and build Varel
git clone https://github.com/leafscale/varel.git
cd varel
v -o varel varel.v

# 2. Install varel command globally
sudo ./varel symlink

# Or use the installation script
./install.vsh

# 3. Create a new project
varel new myapp
cd myapp

# 4. Run your application
varel serve
# Visit http://localhost:8080
```

### Option 2: LXD Container (Recommended for Testing)

Create an isolated development environment with PostgreSQL, Redis, and Caddy:

```bash
# 1. Install LXD
sudo snap install lxd
sudo lxd init  # Use defaults

# 2. Create app container
cd lxd/app
v run setup.vsh myapp

# 3. Access container
lxc exec myapp-dev -- bash

# 4. Create and run app
cd /srv
varel new myapp
cd myapp
varel serve
```

See [lxd/README.md](lxd/README.md) for complete LXD setup documentation.

### Option 3: VPM Installation (Future)

**Note:** Varel will be published to VPM after v0.1 release. Once published:

```bash
# Install from VPM
v install leafscale.varel

# Compile the CLI binary
cd ~/.vmodules/leafscale/varel
v varel.v

# Optional: Install globally
./install.vsh
# Or manually:
sudo ln -s ~/.vmodules/leafscale/varel/varel /usr/local/bin/varel

# Use in your projects
import leafscale.varel.app as varel_app
import leafscale.varel.router
import leafscale.varel.http
```

Until VPM publication, use Option 1 (direct clone) or Option 2 (LXD).

### What You Get Out of the Box

When you run `varel new myapp`, you get a complete MVC application:

```
myapp/
├── main.v                  # Application entry point
├── config/
│   └── config.toml        # Configuration (database, app settings)
├── controllers/
│   ├── home_controller.v  # Home page controller
│   └── api_controller.v   # API endpoints
├── models/                 # Database models (add your own)
├── views/
│   ├── layouts/
│   │   └── base.html.vtpl  # Default layout with header/footer
│   ├── home/
│   │   ├── index.html.vtpl # Home page template
│   │   └── hello.html.vtpl # Hello page template
│   └── shared/
│       ├── header.html.vtpl
│       └── footer.html.vtpl
├── db/
│   └── migrations/         # Database migrations
├── public/                 # Static assets (CSS, JS, images)
├── storage/
│   ├── logs/              # Application logs
│   └── uploads/           # File uploads
└── tests/                  # Test files
```

### Templates Are Configured by Default

Template rendering with VeeMarker works out of the box:

```v
// controllers/home_controller.v
import leafscale.varel.http
import leafscale.varel.controller

pub struct HomeController {
    controller.Controller
}

pub fn (mut c HomeController) index(mut ctx http.Context) http.Response {
    return ctx.render('home/index.html', {
        'app_name': 'myapp'
        'title': 'Welcome Home'
    })
}
```

```html
<!-- views/home/index.html.vtpl -->
<h1>Welcome to ${app_name}!</h1>
<p>Page title: ${title}</p>
```

Your templates automatically use the layout system with shared header/footer components!

## Example: Manual Setup

```v
import leafscale.varel.app as varel_app
import leafscale.varel.http
import leafscale.varel.middleware
import leafscale.varel.templates
import time

fn main() {
    // Create new application
    mut app := varel_app.new('My App')

    // Configure templates (done automatically in generated apps)
    app.templates(templates.RendererConfig{
        template_dir: 'views'
        dev_mode: true
    })

    // Add middleware
    app.use(middleware.logger_default())
    app.use(middleware.recovery_default())
    app.use(middleware.request_id())

    // Routes with template rendering
    app.get('/', fn (mut ctx http.Context) http.Response {
        return ctx.render('home/index.html', {
            'title': 'Home Page'
            'message': 'Welcome to Varel!'
        })
    })!

    app.get('/hello/:name', fn (mut ctx http.Context) http.Response {
        name := ctx.param('name')
        return ctx.render('home/hello.html', {
            'name': name
            'greeting': 'Hello'
        })
    })!

    // Health check endpoint
    app.get('/health', fn (mut ctx http.Context) http.Response {
        return ctx.json_response(200, {
            'status': 'ok'
            'timestamp': time.now().unix().str()
        })
    })!

    // API group with CORS
    mut api := app.group('/api/v1')
    api.use(middleware.cors_default())
    api.get('/users', fn (mut ctx http.Context) http.Response {
        return ctx.json_response(200, [
            {'name': 'Alice', 'email': 'alice@example.com'},
            {'name': 'Bob', 'email': 'bob@example.com'},
        ])
    })!

    // Start server
    app.listen(':8080')
}
```

## Varel CLI Commands

```bash
varel new <name>           # Create a new Varel project
varel init                 # Initialize Varel in current directory
varel serve                # Run development server (with hot reload)
varel generate scaffold Product name:string price:decimal  # Generate CRUD resource
varel db migrate           # Run database migrations
varel db rollback          # Rollback last migration
varel db status            # Check migration status
varel user create          # Create a user account
varel symlink              # Install varel command globally
varel version              # Show Varel version
varel help                 # Show help message
```

## Project Structure

```
varel/
├── varel.v            # CLI tool main entry point (module main)
├── install.vsh        # Installation helper script
├── v.mod              # V module definition (name: leafscale.varel)
├── router/            # Radix tree + routing (import varel.router)
├── middleware/        # Core middleware (import varel.middleware)
├── http/              # HTTP request/response (import varel.http)
├── app/               # Application framework (import varel.app)
├── server/            # Single-process HTTP server (import varel.server)
├── staticfs/          # Static file serving (import varel.staticfs)
├── templates/         # VeeMarker template integration (import varel.templates)
├── session/           # Session management (import varel.session)
├── auth/              # Authentication (import varel.auth)
├── vareldb/           # PostgreSQL database module (import varel.vareldb)
├── controller/        # Controller base (import varel.controller)
├── cli/               # CLI commands (internal)
├── tests/             # Test suite
├── examples/          # Example applications
├── template/          # Project templates for code generation
├── lxd/               # LXD container setup
│   └── app/           # App container setup
└── docs/              # Documentation
```

**VPM Installation Structure:**
When installed via VPM (`v install leafscale.varel`), the framework is placed in `~/.vmodules/leafscale/varel/` and can be imported as:
```v
import leafscale.varel.app as varel_app
import leafscale.varel.router
import leafscale.varel.http
import leafscale.varel.middleware
import leafscale.varel.templates
// etc.
```

## Development Roadmap

- [x] **Phase 0: Foundation** - Architecture, documentation
- [x] **Phase 1: Core Router** - Radix tree with parameters
- [x] **Phase 2: HTTP Layer** - Request/response with Context
- [x] **Phase 3: Middleware** - Chainable middleware system
- [x] **Phase 4: Application Framework** - Production-ready base
  - [x] App struct with route registration
  - [x] Server integration
  - [x] Signal handling & graceful shutdown
  - [x] Health check endpoints
  - [x] Error pages
- [x] **Phase 5: Templates & MVC** - Complete web framework (IN PROGRESS)
  - [x] VeeMarker template integration
  - [x] Template rendering configured by default
  - [x] MVC directory structure
  - [x] Controller pattern
  - [x] Layout system with shared components
  - [ ] Advanced template features
- [x] **Phase 6: Database** - Enhanced PostgreSQL integration
  - [x] Basic vareldb module
  - [x] Direct SQL connections (one per worker)
  - [x] Transaction support
  - [x] Migration system
- [x] **Phase 7: Sessions & Auth** - User authentication
  - [x] Session management (cookie & server-side)
  - [x] Authentication middleware
  - [x] Bcrypt password hashing
  - [ ] OAuth integration
- [ ] **Phase 8: Testing** - Comprehensive testing framework
- [x] **Phase 9: CLI Tools** - Scaffolding and generators
  - [x] `varel new` - Create projects
  - [x] `varel serve` - Development server
  - [x] `varel generate scaffold` - CRUD generator
  - [ ] More generators
- [ ] **Phase 10: Documentation** - Complete guides
  - [x] Getting started
  - [x] LXD setup
  - [ ] Complete API documentation
  - [ ] Deployment guides
  - [ ] Best practices
- [ ] **Phase 11: Polish** - Performance tuning, bug fixes

See [CLAUDE.md](CLAUDE.md) for detailed architecture and design decisions.

## Technology Stack

- **Language**: V 0.4.12+ (pure V, no C dependencies)
- **HTTP**: V's net.http (HTTP/1.1)
- **Database**: PostgreSQL 16
- **Templates**: VeeMarker (FreeMarker-compatible)
- **Sessions**: PostgreSQL with JSONB storage
- **Reverse Proxy**: Caddy 2 (for HTTPS/TLS)
- **Platform**: Linux-first (Ubuntu 24.04+)

## Contributing

Varel is in active development. Contributions are welcome!

For development documentation and architecture details, see [CLAUDE.md](CLAUDE.md).

## License

MIT License - see LICENSE file for details

## Credits

Created by Chris Tusa (chris.tusa@leafscale.com)

Inspired by:
- **Roda** (Ruby) - Routing tree and path consumption
- **Rails** (Ruby) - MVC conventions and scaffolding
- **Chi** (Go) - Radix tree routing
- **Gin** (Go) - Clean API design
- **Caddy** (Go) - Automatic HTTPS proxy

---

**Questions?** Open an issue or contact Chris Tusa at chris.tusa@leafscale.com

**Documentation:** See [docs/](docs/) directory for comprehensive guides.
