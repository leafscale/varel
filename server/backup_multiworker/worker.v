/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/worker.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Worker process implementation (runs picoev event loop)

******************************************************************************/

module server

import picoev
import router
import vareldb
import os
import time
import runtime
import net.http as vhttp

// Worker represents a single worker process that runs a picoev event loop
pub struct Worker {
pub:
	id     int          // Worker ID (1, 2, 3, ...)
	cpu_id int          // CPU core to pin to (0-based)
	config WorkerConfig // Worker configuration
pub mut:
	pid      int                 // Process ID (set after fork)
	router   &router.Router      // Varel router
	adapter  &PicoevAdapter      // picoev adapter
	picoev   &picoev.Picoev = unsafe { nil } // picoev instance (created in serve())
	started  time.Time           // When worker started
	requests u64                 // Approximate request count
}

// WorkerConfig configures a worker process
pub struct WorkerConfig {
pub:
	host             string          // Host to bind to (empty = all interfaces)
	port             int    = 8080   // Port to listen on
	timeout_secs     int    = 30     // Request timeout
	max_read         int    = 524288000  // Max request size (500MB for file uploads)
	max_write        int    = 16384  // Max response size
	enable_cpu_pin   bool   = true   // Enable CPU pinning
}

// new_worker creates a new worker instance (doesn't start it)
pub fn new_worker(id int, r &router.Router, config WorkerConfig) &Worker {
	cpu_count := runtime.nr_cpus()

	return &Worker{
		id: id
		cpu_id: (id - 1) % cpu_count // Round-robin CPU assignment (0-indexed)
		config: config
		router: r
		adapter: new_adapter(r, AdapterConfig{
			max_request_size: config.max_read
			max_response_size: config.max_write
		})
	}
}

// serve starts the worker's event loop (blocks forever)
// This function is called when the worker process starts
pub fn (mut w Worker) serve() ! {
	// Initialize process info
	init_worker_process(w.id)

	// Print worker startup message
	println('[Worker ${w.id}] Starting (PID ${process_info.pid}, CPU ${w.cpu_id})')

	// Create database connection if configured (read from environment variables)
	if os.getenv('VAREL_HAS_DB') == 'true' {
		db_config := vareldb.Config{
			host: os.getenv('VAREL_DB_HOST')
			port: os.getenv('VAREL_DB_PORT').int()
			database: os.getenv('VAREL_DB_NAME')
			user: os.getenv('VAREL_DB_USER')
			password: os.getenv('VAREL_DB_PASSWORD')
			sslmode: os.getenv('VAREL_DB_SSLMODE')
		}

		db := vareldb.connect(db_config) or {
			eprintln('[Worker ${w.id}] Failed to connect to database: ${err}')
			return err
		}

		// Store DB connection in router so it's available in Context
		w.router.db = &db
		w.router.has_db = true
		println('[Worker ${w.id}] Database connection established')
	}

	// Note: CPU pinning removed - let OS scheduler handle it
	// Modern Linux schedulers are very efficient at CPU allocation

	// Initialize RequestParams for raw_cb handler (following veb's pattern)
	// Allocates arrays for tracking incomplete requests across FD events
	mut req_params := &RequestParams{
		adapter: w.adapter
		timeout_in_seconds: w.config.timeout_secs
	}

	// Allocate per-FD state arrays (one entry per possible file descriptor)
	req_params.idx = []int{len: picoev.max_fds}  // Bytes read per FD
	req_params.incomplete_requests = []vhttp.Request{len: picoev.max_fds}  // Partial requests

	// Create picoev instance with raw_cb instead of cb
	// raw_cb gives us control over body reading based on Content-Length
	w.picoev = picoev.new(
		host: w.config.host
		port: w.config.port
		raw_cb: raw_callback  // Use raw callback instead of parsed callback
		user_data: req_params  // Pass RequestParams instead of adapter directly
		timeout_secs: w.config.timeout_secs
		max_read: w.config.max_read
		max_write: w.config.max_write
	)!

	w.started = time.now()

	println('[Worker ${w.id}] Ready on ${w.config.host}:${w.config.port}')

	// Start event loop (blocks forever)
	w.picoev.serve()
}
