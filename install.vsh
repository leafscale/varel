#!/usr/bin/env -S v run

/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: install.vsh
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Install Varel CLI to /usr/local/bin

******************************************************************************/

import os

fn main() {
	script_dir := os.dir(@FILE)
	binary_path := os.join_path(script_dir, 'varel')
	install_path := '/usr/local/bin/varel'

	println('==> Installing Varel CLI...')

	// Check if binary exists
	if !os.exists(binary_path) {
		eprintln('Error: varel binary not found at ${binary_path}')
		eprintln('')
		eprintln('Please compile first:')
		eprintln('  cd ${script_dir}')
		eprintln('  v varel.v')
		eprintln('')
		exit(1)
	}

	// Check if install path already exists
	if os.is_link(install_path) || os.exists(install_path) {
		println('Found existing installation at ${install_path}')

		// Check if it's our symlink
		if os.is_link(install_path) {
			current_target := os.real_path(install_path)
			if current_target == binary_path {
				println('✓ Already installed and up to date')
				exit(0)
			}
		}

		println('Removing existing installation...')
		result := os.execute('sudo rm -f ${install_path}')
		if result.exit_code != 0 {
			eprintln('Error: Failed to remove existing installation')
			eprintln(result.output)
			exit(1)
		}
	}

	// Create symlink
	println('Creating symlink: ${install_path} -> ${binary_path}')
	result := os.execute('sudo ln -s ${binary_path} ${install_path}')
	if result.exit_code != 0 {
		eprintln('Error: Failed to create symlink')
		eprintln(result.output)
		exit(1)
	}

	println('')
	println('✅ Varel CLI installed successfully!')
	println('')
	println('Usage:')
	println('  varel <command> [options]')
	println('')
	println('Get started:')
	println('  varel new myapp      # Create new project')
	println('  cd myapp             # Enter project directory')
	println('  varel db create      # Create database')
	println('  varel serve          # Start development server')
	println('')
	println('For more information:')
	println('  varel --help')
	println('')
}
