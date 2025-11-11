/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/server/signals.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Signal handlers for graceful shutdown and reload

******************************************************************************/

module server

import os

// setup_signal_handlers registers signal handlers for the master process
// This enables graceful shutdown via SIGTERM/SIGINT (Ctrl+C)
pub fn (mut m Master) setup_signal_handlers() {
	// Handle SIGINT (Ctrl+C) - graceful shutdown
	os.signal_opt(.int, fn [mut m] (_ os.Signal) {
		m.shutdown()
		exit(0)
	}) or {
		eprintln('[Master] Warning: Failed to register SIGINT handler: ${err}')
	}

	// Handle SIGTERM - graceful shutdown
	os.signal_opt(.term, fn [mut m] (_ os.Signal) {
		m.shutdown()
		exit(0)
	}) or {
		eprintln('[Master] Warning: Failed to register SIGTERM handler: ${err}')
	}

	println('[Master] Signal handlers registered (SIGTERM, SIGINT)')
}
