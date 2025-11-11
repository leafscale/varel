/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/process.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Process type definitions and utilities for multi-worker server

******************************************************************************/

@[has_globals]
module server

import os

// ProcessType identifies whether this is the master or a worker process
pub enum ProcessType {
	master // Master process: manages workers, doesn't handle HTTP requests
	worker // Worker process: runs picoev event loop, handles HTTP requests
}

// ProcessInfo contains metadata about the current process
pub struct ProcessInfo {
pub:
	process_type ProcessType // Master or worker
	worker_id    int         // 0 for master, 1-N for workers
	pid          int         // Process ID
	ppid         int         // Parent process ID (master's PID for workers)
}

// Global process information (set at startup by master or worker)
__global (
	process_info ProcessInfo
)

// init_master_process initializes process info for the master process
pub fn init_master_process() {
	process_info = ProcessInfo{
		process_type: .master
		worker_id: 0
		pid: os.getpid()
		ppid: os.getppid()
	}
}

// init_worker_process initializes process info for a worker process
pub fn init_worker_process(worker_id int) {
	process_info = ProcessInfo{
		process_type: .worker
		worker_id: worker_id
		pid: os.getpid()
		ppid: os.getppid()
	}
}

// detect_process_type determines if we're running as master or worker based on environment
pub fn detect_process_type() ProcessType {
	process_type := os.getenv('VAREL_PROCESS_TYPE')
	if process_type == 'worker' {
		return .worker
	}
	return .master
}

// get_worker_id_from_env returns the worker ID from environment variable
pub fn get_worker_id_from_env() int {
	return os.getenv('VAREL_WORKER_ID').int()
}

// get_worker_cpu_from_env returns the CPU ID from environment variable
pub fn get_worker_cpu_from_env() int {
	return os.getenv('VAREL_WORKER_CPU').int()
}

// is_master returns true if this is the master process
@[inline]
pub fn is_master() bool {
	return process_info.process_type == .master
}

// is_worker returns true if this is a worker process
@[inline]
pub fn is_worker() bool {
	return process_info.process_type == .worker
}

// get_worker_id returns the worker ID (1-N for workers, 0 for master)
@[inline]
pub fn get_worker_id() int {
	return process_info.worker_id
}
