/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: cli/secret.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Secret key generation commands

******************************************************************************/

module cli

import os

pub fn cmd_secret(args []string) ! {
	if args.len == 0 {
		print_secret_help()
		return
	}

	match args[0] {
		'generate' {
			cmd_secret_generate(args[1..])!
		}
		else {
			return error('Unknown secret command: ${args[0]}')
		}
	}
}

fn cmd_secret_generate(args []string) ! {
	// Default to 32 bytes (64 hex characters)
	mut length := 32
	mut replace_in_config := false

	// Parse flags
	mut i := 0
	for i < args.len {
		match args[i] {
			'--length', '-l' {
				if i + 1 >= args.len {
					return error('--length requires a value')
				}
				i++
				length = args[i].int()
				if length < 16 {
					return error('Length must be at least 16 bytes (32 characters)')
				}
			}
			'--replace', '-r' {
				replace_in_config = true
			}
			else {
				return error('Unknown flag: ${args[i]}')
			}
		}
		i++
	}

	// Generate secret
	secret := generate_secret_key(length)!

	if replace_in_config {
		// Find and update config.toml
		config_path := 'config/config.toml'
		if !os.exists(config_path) {
			return error('config/config.toml not found. Run from project root.')
		}

		content := os.read_file(config_path)!

		// Replace secret_key line in [session] section
		lines := content.split_into_lines()
		mut new_lines := []string{}
		mut in_session_section := false
		mut replaced := false

		for line in lines {
			if line.trim_space().starts_with('[session]') {
				in_session_section = true
				new_lines << line
			} else if in_session_section && line.trim_space().starts_with('secret_key') {
				new_lines << 'secret_key = "${secret}"  # Auto-generated ${length * 2}-character random hex string (${length} bytes)'
				replaced = true
				in_session_section = false
			} else if line.trim_space().starts_with('[') {
				in_session_section = false
				new_lines << line
			} else {
				new_lines << line
			}
		}

		if !replaced {
			return error('Could not find secret_key in config/config.toml [session] section')
		}

		os.write_file(config_path, new_lines.join('\n'))!
		println('✓ Updated secret_key in config/config.toml')
		println('  New secret: ${secret}')
	} else {
		// Just print the secret
		println(secret)
	}
}

fn print_secret_help() {
	println('Usage: varel secret <command> [options]')
	println('')
	println('Commands:')
	println('  generate              Generate a random secret key')
	println('')
	println('Options:')
	println('  --length, -l <bytes>  Length in bytes (default: 32, produces 64 hex chars)')
	println('  --replace, -r         Replace secret_key in config/config.toml')
	println('')
	println('Examples:')
	println('  varel secret generate                    # Generate and print 64-char secret')
	println('  varel secret generate --length 64        # Generate 128-char secret')
	println('  varel secret generate --replace          # Generate and update config.toml')
	println('')
}
