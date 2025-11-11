/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/master.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Master process manages worker processes (spawn, monitor, restart)

******************************************************************************/

module server

import router
import os
import time
import runtime

// Master manages worker processes by spawning separate V processes
pub struct Master {
pub:
	config MasterConfig
pub mut:
	router     &router.Router
	workers    []WorkerProcess
	running    bool
	start_time time.Time
}

// WorkerProcess tracks a spawned worker process
struct WorkerProcess {
mut:
	id      int
	process &os.Process
	started time.Time
}

// MasterConfig configures the master process
pub struct MasterConfig {
pub:
	addr          string = ':8080' // Address to listen on
	workers       int              // Number of workers (0 = auto-detect from CPU count)
	worker_config WorkerConfig     // Configuration for workers
	db_host       string           // Database host (passed to workers)
	db_port       int              // Database port
	db_name       string           // Database name
	db_user       string           // Database user
	db_password   string           // Database password
	db_sslmode    string           // Database SSL mode
	has_db        bool             // Flag: database configured
}

// new_master creates a master process manager
pub fn new_master(r &router.Router, config MasterConfig) &Master {
	// Determine number of workers
	num_workers := if config.workers == 0 {
		runtime.nr_cpus()
	} else {
		config.workers
	}

	// Parse host:port from addr
	mut host := ''
	mut port := 8080

	if config.addr.starts_with(':') {
		// ":8080" format
		port = config.addr[1..].int()
	} else if idx := config.addr.index(':') {
		// "localhost:8080" format
		host = config.addr[..idx]
		port = config.addr[idx + 1..].int()
	} else {
		// Just port number
		port = config.addr.int()
	}

	// Create worker config
	worker_config := WorkerConfig{
		host: host
		port: port
		timeout_secs: config.worker_config.timeout_secs
		max_read: config.worker_config.max_read
		max_write: config.worker_config.max_write
		enable_cpu_pin: config.worker_config.enable_cpu_pin
	}

	return &Master{
		config: MasterConfig{
			...config
			workers: num_workers
			worker_config: worker_config
		}
		router: r
		workers: []WorkerProcess{} // Will be populated by spawn_workers()
	}
}

// start initializes the master process and spawns all workers
pub fn (mut m Master) start() ! {
	// Initialize master process info
	init_master_process()

	m.running = true
	m.start_time = time.now()

	// Print startup banner
	println('')
	println('🚀 Varel Multi-Worker Server starting...')
	println('   Master PID: ${process_info.pid}')
	println('   Address: ${m.config.worker_config.host}:${m.config.worker_config.port}')
	println('   Workers: ${m.config.workers}')
	println('   CPUs: ${runtime.nr_cpus()}')
	println('')

	// Spawn all workers
	m.spawn_workers()!

	println('✓ All workers started successfully')
	println('')

	// Enter monitor loop (blocks forever)
	m.monitor_loop()
}

// spawn_workers spawns all worker processes
fn (mut m Master) spawn_workers() ! {
	for i in 0 .. m.config.workers {
		m.spawn_worker(i)!
		// Small delay between spawns to avoid thundering herd
		time.sleep(50 * time.millisecond)
	}
}

// spawn_worker spawns a single worker process
// Since picoev sets SO_REUSEPORT, multiple processes can bind to the same port
fn (mut m Master) spawn_worker(worker_idx int) ! {
	worker_id := worker_idx + 1

	// Get current executable path
	exe_path := os.executable()

	// Build environment variables for worker
	mut env := {
		'VAREL_WORKER_ID': worker_id.str()
		'VAREL_WORKER_CPU': (worker_idx % runtime.nr_cpus()).str()
		'VAREL_PROCESS_TYPE': 'worker'
		'VAREL_ADDR': m.config.addr  // Pass server address to worker
	}

	// Pass database config to worker if configured
	if m.config.has_db {
		env['VAREL_DB_HOST'] = m.config.db_host
		env['VAREL_DB_PORT'] = m.config.db_port.str()
		env['VAREL_DB_NAME'] = m.config.db_name
		env['VAREL_DB_USER'] = m.config.db_user
		env['VAREL_DB_PASSWORD'] = m.config.db_password
		env['VAREL_DB_SSLMODE'] = m.config.db_sslmode
		env['VAREL_HAS_DB'] = 'true'
	}

	// Create worker process (re-run this binary as worker)
	mut process := os.new_process(exe_path)
	process.set_environment(env)

	// Start the worker process
	process.run()

	worker_process := WorkerProcess{
		id: worker_id
		process: process
		started: time.now()
	}

	// Append or replace in workers array
	if worker_idx < m.workers.len {
		m.workers[worker_idx] = worker_process
	} else {
		m.workers << worker_process
	}

	println('[Master] Spawned worker ${worker_id} with PID ${process.pid}')
}

// monitor_loop continuously monitors workers and restarts crashed ones
fn (mut m Master) monitor_loop() {
	for m.running {
		// Check each worker's health
		for i, mut worker in m.workers {
			if !m.is_worker_alive(mut worker) {
				old_pid := worker.process.pid
				println('[Master] Worker ${worker.id} (PID ${old_pid}) died - restarting...')

				// Respawn worker
				m.spawn_worker(i) or {
					eprintln('[Master] Failed to respawn worker ${worker.id}: ${err}')
				}
			}
		}

		// Sleep before next check
		time.sleep(1 * time.second)
	}
}

// is_worker_alive checks if a worker process is still running
fn (m &Master) is_worker_alive(mut worker WorkerProcess) bool {
	return worker.process.is_alive()
}

// shutdown gracefully stops all workers
pub fn (mut m Master) shutdown() {
	println('')
	println('[Master] Initiating graceful shutdown...')

	m.running = false

	// Send SIGTERM to all workers
	for mut worker in m.workers {
		if m.is_worker_alive(mut worker) {
			println('[Master] Sending SIGTERM to worker ${worker.id} (PID ${worker.process.pid})')
			worker.process.signal_term()
		}
	}

	// Wait for workers to exit gracefully (max 30 seconds)
	deadline := time.now().add(30 * time.second)
	mut all_exited := false

	for time.now() < deadline {
		all_exited = true
		for mut worker in m.workers {
			if m.is_worker_alive(mut worker) {
				all_exited = false
				break
			}
		}

		if all_exited {
			println('[Master] All workers exited gracefully')
			break
		}

		time.sleep(100 * time.millisecond)
	}

	// Force kill any remaining workers
	if !all_exited {
		println('[Master] Timeout exceeded - force killing remaining workers')
		for mut worker in m.workers {
			if m.is_worker_alive(mut worker) {
				println('[Master] Force killing worker ${worker.id} (PID ${worker.process.pid})')
				worker.process.signal_kill()
			}
		}
	}

	println('[Master] Shutdown complete')
	println('')
}
