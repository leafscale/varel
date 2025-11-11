/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/symlink.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Symlink command - creates /usr/local/bin/varel symlink

******************************************************************************/

module cli

import os

pub fn cmd_symlink() ! {
	// Get the current executable path
	exe_path := os.executable()
	symlink_path := '/usr/local/bin/varel'

	// Check if /usr/local/bin exists
	if !os.exists('/usr/local/bin') {
		return error('/usr/local/bin does not exist. Please create it first.')
	}

	// Check if symlink already exists
	if os.exists(symlink_path) {
		// Check if it's a symlink
		if os.is_link(symlink_path) {
			println('Symlink already exists at ${symlink_path}')
			print('Overwrite? (y/N) ')
			answer := os.input('')
			if answer.to_lower() != 'y' {
				println('Cancelled')
				return
			}
		} else {
			// Regular file exists
			println('Warning: ${symlink_path} already exists (not a symlink)')
			print('Overwrite? (y/N) ')
			answer := os.input('')
			if answer.to_lower() != 'y' {
				println('Cancelled')
				return
			}
		}

		// Remove old symlink/file
		os.rm(symlink_path) or {
			return error('Failed to remove existing file: ${err}. Try: sudo varel symlink')
		}
	}

	// Create symlink
	os.symlink(exe_path, symlink_path) or {
		return error('Failed to create symlink: ${err}. Try: sudo varel symlink')
	}

	println('✓ Symlink created: ${symlink_path} -> ${exe_path}')
	println('✓ You can now run "varel" from anywhere')
}
