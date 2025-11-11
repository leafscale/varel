/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/app/a.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Application framework with builder pattern

******************************************************************************/

module app

import http
import router
import middleware
import staticfs
import server
import templates
import vareldb

// App is the main application structure
pub struct App {
pub mut:
	name      string
	config    Config
	router    &router.Router
	renderer  &templates.Renderer = unsafe { nil }  // Template renderer (optional)
	db_config vareldb.Config                         // Database config (passed to workers)
	has_db    bool                                   // Flag: database configured
}

// new creates a new Varel application
pub fn new(name string) &App {
	return &App{
		name: name
		config: default_config()
		router: router.new_router()
	}
}

// config_file loads configuration from a TOML file
pub fn (mut a App) config_file(path string) &App {
	a.config = load_config(path) or {
		eprintln('Warning: Failed to load config from ${path}, using defaults: ${err}')
		default_config()
	}
	return a
}

// use_middleware adds struct-based middleware to the application (v0.2.0+)
// This is the new preferred way to register middleware
pub fn (mut a App) use_middleware(mw middleware.IMiddleware) &App {
	a.router.use_middleware(mw)
	return a
}

// templates configures the template renderer
pub fn (mut a App) templates(config templates.RendererConfig) &App {
	a.renderer = templates.new_renderer(config) or {
		eprintln('Warning: Failed to initialize template renderer: ${err}')
		unsafe { nil }
	}
	// Also set renderer on router so it's available in Context
	a.router.renderer = a.renderer
	return a
}

// database stores database configuration for lazy initialization
// The actual connection pool will be created when the server starts (in listen())
pub fn (mut a App) database(config vareldb.Config) &App {
	a.db_config = config
	a.has_db = true
	return a
}

// HTTP method handlers
pub fn (mut a App) get(path string, handler http.HandlerFunc) ! {
	a.router.get(path, handler)!
}

pub fn (mut a App) post(path string, handler http.HandlerFunc) ! {
	a.router.post(path, handler)!
}

pub fn (mut a App) put(path string, handler http.HandlerFunc) ! {
	a.router.put(path, handler)!
}

pub fn (mut a App) delete(path string, handler http.HandlerFunc) ! {
	a.router.delete(path, handler)!
}

pub fn (mut a App) patch(path string, handler http.HandlerFunc) ! {
	a.router.patch(path, handler)!
}

pub fn (mut a App) head(path string, handler http.HandlerFunc) ! {
	a.router.head(path, handler)!
}

pub fn (mut a App) options(path string, handler http.HandlerFunc) ! {
	a.router.options(path, handler)!
}

// group creates a new route group with path prefix
pub fn (mut a App) group(prefix string) &router.RouterGroup {
	return a.router.group(prefix)
}

// static serves static files from a directory
pub fn (mut a App) static(url_path string, root string) ! {
	// Register catch-all route for static files
	static_path := url_path.trim_right('/') + '/*path'
	a.router.get(static_path, staticfs.file_server(staticfs.StaticConfig{
		root: root
		max_age: a.config.static.max_age
		enable_etag: a.config.static.enable_etag
		enable_index: a.config.static.enable_index
	}))!
}

// listen starts the single-process HTTP server using picoev
pub fn (mut a App) listen(addr string) {
	// Override config addr if provided
	if addr != '' {
		a.config.server.addr = addr
	}

	// Initialize database connection if configured
	if a.has_db {
		db := vareldb.connect(a.db_config) or {
			eprintln('Error: Failed to connect to database: ${err}')
			exit(1)
		}
		a.router.db = &db
		a.router.has_db = true
		println('[Varel] Database connected: ${a.db_config.host}:${a.db_config.port}/${a.db_config.database}')
	}

	// Create server configuration
	server_config := server.ServerConfig{
		read_timeout_secs: a.config.server.read_timeout_secs
		write_timeout_secs: a.config.server.write_timeout_secs
		max_read: a.config.server.max_read
		max_write: a.config.server.max_write
	}

	// Create single-process server
	mut srv := server.new(a.config.server.addr, a.router, server_config)

	// Pass database connection to server (if configured)
	if a.has_db {
		srv.db = a.router.db
	}

	// Start server (blocks forever)
	srv.listen() or {
		eprintln('Error: Failed to start server: ${err}')
		exit(1)
	}
}

// close gracefully shuts down the server
// Note: Shutdown is handled by signal handlers in master process
pub fn (mut a App) close() {
	// Cleanup if needed (currently no-op, master handles shutdown)
}
