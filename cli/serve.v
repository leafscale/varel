/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/serve.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Development server command

******************************************************************************/

module cli

import os

// cmd_serve starts the development server
pub fn cmd_serve(port string) ! {
	// Check if we're in a Varel project directory
	if !os.exists('main.v') {
		return error('main.v not found. Run this command from your project root.')
	}

	if !os.exists('config/config.toml') {
		return error('config/config.toml not found. Is this a Varel project?')
	}

	// Build command - use '.' to compile all .v files in the module
	mut cmd := 'v run .'

	// Add port override if specified
	if port != '' {
		// Set environment variable before command
		os.setenv('PORT', port, true)
	}

	println('Starting Varel development server...')
	if port != '' {
		println('Port override: ${port}')
	}
	println('')

	// Execute command - this runs in foreground and allows terminal interaction
	exit_code := os.system(cmd)

	if exit_code != 0 {
		return error('Server exited with code ${exit_code}')
	}
}

// cmd_serve_watch starts the development server with hot reload
pub fn cmd_serve_watch(port string) ! {
	// Check if we're in a Varel project directory
	if !os.exists('main.v') {
		return error('main.v not found. Run this command from your project root.')
	}

	if !os.exists('config/config.toml') {
		return error('config/config.toml not found. Is this a Varel project?')
	}

	// Build command with watch - use '.' to compile all .v files in the module
	cmd := 'v watch run .'

	// Add port override if specified
	if port != '' {
		os.setenv('PORT', port, true)
	}

	println('Starting Varel development server with hot reload...')
	if port != '' {
		println('Port override: ${port}')
	}
	println('Watching for file changes...')
	println('')

	// Execute command - this runs in foreground and allows terminal interaction
	exit_code := os.system(cmd)

	if exit_code != 0 {
		return error('Server exited with code ${exit_code}')
	}
}
