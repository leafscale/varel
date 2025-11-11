#!/usr/bin/env -S v run

/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: generate_docs.vsh
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Generate API documentation for all Varel modules

******************************************************************************/

import os

const modules = [
	'app',
	'router',
	'http',
	'middleware',
	'vareldb',
	'templates',
	'session',
	'auth',
	'staticfs',
	'server',
	'controller',
	'testing',
]

fn main() {
	println('🚀 Generating Varel API Documentation...')
	println('')

	// Get script directory (should be varel root)
	script_dir := os.dir(os.real_path(os.executable()))
	docs_dir := os.join_path(script_dir, 'docs', 'api')

	// Clean and recreate docs directory
	if os.exists(docs_dir) {
		println('🗑️  Cleaning old documentation...')
		os.rmdir_all(docs_dir) or {
			eprintln('Error: Failed to clean docs directory: ${err}')
			exit(1)
		}
	}

	os.mkdir_all(docs_dir) or {
		eprintln('Error: Failed to create docs directory: ${err}')
		exit(1)
	}

	// Generate documentation for each module
	println('📝 Generating module documentation...')
	for module_name in modules {
		module_path := os.join_path(script_dir, module_name)

		if !os.exists(module_path) {
			println('⚠️  Warning: Module directory not found: ${module_path}')
			continue
		}

		print('   ${module_name}... ')
		result := os.execute('v doc -f html -o ${docs_dir} ./${module_name}')

		if result.exit_code != 0 {
			println('❌ FAILED')
			eprintln('Error generating docs for ${module_name}:')
			eprintln(result.output)
			exit(1)
		}

		println('✅')
	}

	// Create index.html landing page
	println('📄 Creating index.html...')
	create_index_html(docs_dir) or {
		eprintln('Error: Failed to create index.html: ${err}')
		exit(1)
	}

	// Summary
	println('')
	println('✨ Documentation generation complete!')
	println('📂 Output directory: ${docs_dir}')
	println('🌐 Open: ${os.join_path(docs_dir, 'index.html')}')
	println('')

	// Count generated files
	html_files := os.walk_ext(docs_dir, '.html')
	println('Generated ${html_files.len} HTML files')
}

fn create_index_html(docs_dir string) ! {
	index_path := os.join_path(docs_dir, 'index.html')

	module_cards := modules.map(fn (name string) string {
		desc := get_module_description(name)
		return '
				<div class="module-card">
					<a href="${name}.html">
						<h3>${name}</h3>
						<p>${desc}</p>
					</a>
				</div>'
	}).join('\n')

	html := '<!doctype html>
<html lang="en">
	<head>
		<meta charset="UTF-8" />
		<meta http-equiv="x-ua-compatible" content="IE=edge" />
		<meta name="viewport" content="width=device-width, initial-scale=1.0" />
		<title>Varel Web Framework - API Documentation</title>
		<link rel="preconnect" href="https://fonts.googleapis.com" />
		<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
		<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500;600;700&display=swap" rel="stylesheet" />
		<link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono&display=swap" rel="stylesheet" />
		<link rel="apple-touch-icon" sizes="180x180" href="apple-touch-icon.png" />
		<link rel="icon" type="image/png" sizes="32x32" href="favicon-32x32.png" />
		<link rel="icon" type="image/png" sizes="16x16" href="favicon-16x16.png" />
		<link rel="manifest" href="site.webmanifest" />
		<link rel="mask-icon" href="safari-pinned-tab.svg" color="#5bbad5" />
		<meta name="msapplication-TileColor" content="#da532c" />
		<meta name="theme-color" content="#ffffff" />
		<link rel="stylesheet" href="doc.css" />
		<link rel="stylesheet" href="normalize.css" />
		<script src="dark-mode.js"></script>
		<style>
			.module-grid {
				display: grid;
				grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
				gap: 2rem;
				padding: 2rem;
				max-width: 1200px;
				margin: 0 auto;
			}
			.module-card {
				background: var(--doc-content-bg, #fff);
				border: 1px solid var(--doc-border-color, #e0e0e0);
				border-radius: 8px;
				padding: 1.5rem;
				transition: transform 0.2s, box-shadow 0.2s;
			}
			.module-card:hover {
				transform: translateY(-2px);
				box-shadow: 0 4px 12px rgba(0,0,0,0.1);
			}
			.module-card h3 {
				margin: 0 0 0.5rem 0;
				color: var(--doc-link-color, #007bff);
			}
			.module-card a {
				text-decoration: none;
				color: inherit;
			}
			.module-card a:hover h3 {
				text-decoration: underline;
			}
			.module-card p {
				margin: 0;
				color: var(--doc-text-color, #666);
				font-size: 0.9rem;
				line-height: 1.5;
			}
			.page-header {
				text-align: center;
				padding: 3rem 2rem 2rem;
				background: var(--doc-header-bg, #f8f9fa);
				border-bottom: 1px solid var(--doc-border-color, #e0e0e0);
			}
			.page-header h1 {
				margin: 0 0 0.5rem 0;
				font-size: 2.5rem;
			}
			.page-header p {
				margin: 0;
				color: var(--doc-text-color, #666);
				font-size: 1.1rem;
			}
		</style>
	</head>

	<body>
		<div id="page">
			<div class="page-header">
				<h1>Varel Web Framework</h1>
				<p>API Documentation - Version 0.1.6</p>
			</div>

			<div class="module-grid">
${module_cards}
			</div>

			<footer style="text-align: center; padding: 2rem; color: #999; font-size: 0.9rem;">
				<p>Varel Web Framework &copy; 2025 Leafscale, LLC - <a href="https://github.com/ctusa/varel" style="color: #007bff;">GitHub</a> - MIT License</p>
			</footer>
		</div>

		<script src="doc.js"></script>
	</body>
</html>
'

	os.write_file(index_path, html)!
}

fn get_module_description(name string) string {
	return match name {
		'app' { 'Application framework with builder pattern for configuring Varel applications.' }
		'router' { 'High-performance radix tree router with O(k) lookup and Roda-style path consumption.' }
		'http' { 'HTTP request/response handling with Context, cookies, uploads, and helper functions.' }
		'middleware' { 'Built-in middleware: logging, CORS, sessions, auth, CSRF, rate limiting, compression.' }
		'vareldb' { 'PostgreSQL database helpers with direct connections, transactions, and migrations.' }
		'templates' { 'VeeMarker template rendering with layouts and compile-time template compilation.' }
		'session' { 'Session management with cookie-based and PostgreSQL storage backends.' }
		'auth' { 'Authentication handlers and user management for securing Varel applications.' }
		'staticfs' { 'Static file serving with MIME type detection, caching headers, and ETag support.' }
		'server' { 'Multi-worker picoev server with master process management and graceful shutdown.' }
		'controller' { 'Rails-style controller pattern for organizing application route handlers.' }
		'testing' { 'Testing framework with HTTP test client, assertions, and test fixtures.' }
		else { 'Varel module' }
	}
}
