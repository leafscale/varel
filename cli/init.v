/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/init.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Init command - initializes Varel in current directory

******************************************************************************/

module cli

import os

pub fn cmd_init() ! {
	cwd := os.getwd()
	app_name := os.file_name(cwd)

	println('Initializing Varel project in ${cwd}...')
	println('App name: ${app_name}')
	println('')

	// Check if directory is empty or has varel files
	files := os.ls(cwd) or { []string{} }
	has_main_v := 'main.v' in files
	has_v_mod := 'v.mod' in files

	if has_main_v || has_v_mod {
		println('Warning: Directory already contains Varel files')
		print('Overwrite? (y/N) ')
		answer := os.input('')
		if answer.to_lower() != 'y' {
			println('Cancelled')
			return
		}
	}

	// Get path to varel executable (to find project templates)
	varel_exe := os.executable()
	varel_dir := os.dir(varel_exe)
	template_dir := os.join_path(varel_dir, 'project_templates')

	// If templates not found next to exe, try finding them in source
	mut templates_path := template_dir
	if !os.exists(template_dir) {
		// Try to find source directory
		possible_paths := [
			os.join_path(varel_dir, '..', 'project_templates'),
			os.join_path(cwd, 'project_templates'),
		]
		for path in possible_paths {
			if os.exists(path) {
				templates_path = path
				break
			}
		}
	}

	if !os.exists(templates_path) {
		return error('Project templates directory not found. Make sure varel is compiled from source.')
	}

	// Create directory structure
	create_directory_structure(cwd)!

	// Copy and process templates
	copy_template(templates_path, cwd, app_name)!

	println('')
	println('✓ Varel project initialized!')
	println('')
	println('Get started:')
	println('  v run main.v')
	println('')
	println('Visit: http://localhost:8080')
}

fn create_directory_structure(base_dir string) ! {
	// Standard Varel project structure (V-friendly + Rails-inspired)
	directories := [
		'controllers',      // HTTP request handlers (V module)
		'models',           // Database models (V module)
		'views',            // Templates (VeeMarker)
		'middleware',       // Custom middleware (V module)
		'config',           // Configuration files
		'db',               // Database related
		'db/migrations',    // Database migrations
		'db/seeds',         // Seed data
		'public',           // Static files (served directly)
		'public/css',       // Stylesheets
		'public/js',        // JavaScript
		'public/images',    // Images
		'storage',          // File storage
		'storage/logs',     // Application logs
		'storage/uploads',  // User uploads
		'tests',            // Test files
		'tests/unit',       // Unit tests
		'tests/integration', // Integration tests
	]

	for dir in directories {
		full_path := os.join_path(base_dir, dir)
		if !os.exists(full_path) {
			os.mkdir_all(full_path) or {
				return error('Failed to create directory ${dir}: ${err}')
			}
		}
	}

	// Create .gitkeep files in empty directories
	gitkeep_dirs := [
		'storage/logs',
		'storage/uploads',
		'public/images',
	]

	for dir in gitkeep_dirs {
		gitkeep_path := os.join_path(base_dir, dir, '.gitkeep')
		os.write_file(gitkeep_path, '') or {}
	}

	println('  Created directory structure')
}

fn copy_template(template_dir string, target_dir string, app_name string) ! {
	copy_template_recursive(template_dir, target_dir, '', app_name)!
}

fn copy_template_recursive(template_dir string, target_dir string, rel_path string, app_name string) ! {
	current_template := if rel_path == '' { template_dir } else { os.join_path(template_dir, rel_path) }

	entries := os.ls(current_template) or { return error('Failed to list ${current_template}: ${err}') }

	for entry in entries {
		src_path := os.join_path(current_template, entry)
		entry_rel_path := if rel_path == '' { entry } else { os.join_path(rel_path, entry) }

		// Skip non-template directories
		if os.is_dir(src_path) {
			// Recurse into subdirectories
			copy_template_recursive(template_dir, target_dir, entry_rel_path, app_name)!
			continue
		}

		// Process both .tmpl (legacy) and .vtpl (VeeMarker) files, plus static assets
		is_template := entry.ends_with('.tmpl') || entry.ends_with('.vtpl')
		is_static_asset := entry.ends_with('.png') || entry.ends_with('.jpg') || entry.ends_with('.jpeg') ||
		                   entry.ends_with('.gif') || entry.ends_with('.svg') || entry.ends_with('.ico') ||
		                   entry.ends_with('.woff') || entry.ends_with('.woff2') || entry.ends_with('.ttf') ||
		                   entry.ends_with('.eot') || entry.ends_with('.css') || entry.ends_with('.js')

		// Skip files that are neither templates nor static assets
		if !is_template && !is_static_asset {
			continue
		}

		// Determine destination file name
		mut dst_name := entry
		if entry.ends_with('.tmpl') {
			dst_name = entry.replace('.tmpl', '')
		} else if entry.ends_with('.vtpl') {
			// Determine if this is a view template (keep .vtpl) or a code/config template (strip .vtpl)
			// View templates are in views/ subdirectory
			// Code/config templates have double extensions: main.v.vtpl, config.toml.vtpl, etc.
			is_view_template := entry_rel_path.starts_with('views/') || entry_rel_path.contains('/views/')
			has_double_extension := entry.count('.') > 1  // e.g., main.v.vtpl, config.toml.vtpl

			if is_view_template && !has_double_extension {
				dst_name = entry // Keep as-is: index.vtpl stays index.vtpl
			} else {
				dst_name = entry.replace('.vtpl', '') // main.v.vtpl becomes main.v, config.toml.vtpl becomes config.toml
			}
		} else {
			// Static assets: keep filename as-is
			dst_name = entry
		}

		dst_path := if rel_path == '' {
			os.join_path(target_dir, dst_name)
		} else {
			dst_dir := os.join_path(target_dir, rel_path)
			// Ensure target subdirectory exists
			if !os.exists(dst_dir) {
				os.mkdir_all(dst_dir) or { return error('Failed to create ${dst_dir}: ${err}') }
			}
			os.join_path(dst_dir, dst_name)
		}

		// Read and render template
		template_content := os.read_file(src_path) or {
			return error('Failed to read template ${entry_rel_path}: ${err}')
		}

		// Determine rendering strategy:
		// - For view templates (.vtpl in views/ dir), copy as-is (no substitution) - they're runtime templates
		// - For binary static assets (images, fonts), copy binary (no text processing)
		// - For text static files (CSS, JS generated from templates), use simple string replacement
		// - For V source files (.v), use simple string replacement to avoid V ${} syntax conflicts
		// - For other files (TOML, MD, SQL, config files), use simple string replacement
		is_runtime_view_template := dst_name.ends_with('.vtpl') && (entry_rel_path.starts_with('views/') || entry_rel_path.contains('/views/'))
		is_binary_asset := dst_name.ends_with('.png') || dst_name.ends_with('.jpg') || dst_name.ends_with('.jpeg') ||
		                   dst_name.ends_with('.gif') || dst_name.ends_with('.ico') ||
		                   dst_name.ends_with('.woff') || dst_name.ends_with('.woff2') || dst_name.ends_with('.ttf') ||
		                   dst_name.ends_with('.eot')
		is_text_static := dst_name.ends_with('.css') || dst_name.ends_with('.js') || dst_name.ends_with('.svg')

		// Write file based on type
		if is_binary_asset {
			// Binary assets: Copy directly without reading as text
			os.cp(src_path, dst_path) or {
				return error('Failed to copy binary asset ${dst_path}: ${err}')
			}
		} else {
			// Text files: Process with optional template substitution
			rendered_content := if is_runtime_view_template || is_text_static {
				// Runtime view templates and text static files: Copy as-is
				template_content
			} else {
				// All other files: Simple string replacement for APP_NAME and SECRET_KEY
				mut content := template_content.replace('$' + '{APP_NAME}', app_name)

				// Generate secret key for config.toml
				if dst_name == 'config.toml' {
					secret_key := generate_secret_key(32) or {
						eprintln('Warning: Failed to generate secret key: ${err}')
						'change-me-in-production-use-32-plus-character-random-string'
					}
					content = content.replace('$' + '{SECRET_KEY}', secret_key)
				}

				content
			}

			// Write rendered file
			os.write_file(dst_path, rendered_content) or {
				return error('Failed to write ${dst_path}: ${err}')
			}
		}

		// Show relative path for nested files
		display_path := if rel_path == '' { dst_name } else { os.join_path(rel_path, dst_name) }
		println('  Created ${display_path}')
	}
}
