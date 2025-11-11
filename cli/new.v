/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/new.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: New command - creates a new Varel project

******************************************************************************/

module cli

import os

pub fn cmd_new(app_name string) ! {
	// Validate app name
	if app_name.contains('/') || app_name.contains('\\') {
		return error('Invalid project name: ${app_name}')
	}

	// Check if directory already exists
	if os.exists(app_name) {
		return error('Directory "${app_name}" already exists')
	}

	println('Creating new Varel project: ${app_name}')
	println('')

	// Create project directory
	os.mkdir(app_name) or {
		return error('Failed to create directory: ${err}')
	}

	// Change to project directory
	original_dir := os.getwd()
	os.chdir(app_name) or {
		os.rmdir(app_name) or {}
		return error('Failed to change directory: ${err}')
	}

	// Initialize project in the new directory
	cmd_init() or {
		// Cleanup on error
		os.chdir(original_dir) or {}
		os.rmdir_all(app_name) or {}
		return error('Failed to initialize project: ${err}')
	}

	// Return to original directory
	os.chdir(original_dir) or {}

	println('')
	println('✓ Project ${app_name} created successfully!')
	println('')
	println('Get started:')
	println('  cd ${app_name}')
	println('  v run main.v')
	println('')
	println('Visit: http://localhost:8080')
}
