/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: varel.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Varel CLI - Command-line tool for creating and managing Varel projects

******************************************************************************/

module main

import os
import v.vmod
import cli

const manifest = vmod.decode(@VMOD_FILE) or { panic('Failed to decode v.mod: ${err}') }
const version = manifest.version

fn main() {
	args := os.args[1..]

	if args.len == 0 {
		print_usage()
		exit(0)
	}

	command := args[0]

	match command {
		'new' {
			if args.len < 2 {
				eprintln('Error: Project name required')
				eprintln('Usage: varel new <project-name>')
				exit(1)
			}
			cli.cmd_new(args[1]) or {
				eprintln('Error: ${err}')
				exit(1)
			}
		}
		'init' {
			cli.cmd_init() or {
				eprintln('Error: ${err}')
				exit(1)
			}
		}
		'symlink' {
			cli.cmd_symlink() or {
				eprintln('Error: ${err}')
				exit(1)
			}
		}
		'db' {
			// Database commands
			if args.len < 2 {
				print_db_usage()
				exit(1)
			}
			db_command := args[1]
			match db_command {
				'create' {
					cli.cmd_db_create() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'drop' {
					cli.cmd_db_drop() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'migrate' {
					cli.cmd_db_migrate() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'rollback' {
					cli.cmd_db_rollback() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'status' {
					cli.cmd_db_status() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'seed' {
					cli.cmd_db_seed() or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				else {
					eprintln('Error: Unknown db command "${db_command}"')
					eprintln('')
					print_db_usage()
					exit(1)
				}
			}
		}
		'generate', 'g' {
			// Generate commands
			if args.len < 2 {
				print_generate_usage()
				exit(1)
			}
			gen_type := args[1]
			match gen_type {
				'scaffold' {
					if args.len < 4 {
						eprintln('Error: Resource name and fields required')
						eprintln('Usage: varel generate scaffold <ResourceName> <field:type> [field:type...]')
						eprintln('Example: varel generate scaffold Product name:string price:decimal description:text')
						exit(1)
					}
					cli.cmd_generate_scaffold(args[2..]) or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'controller' {
					if args.len < 3 {
						eprintln('Error: Controller name required')
						eprintln('Usage: varel generate controller <name> [action1 action2 ...]')
						eprintln('Example: varel generate controller Products')
						eprintln('         varel generate controller Api index show')
						exit(1)
					}
					cli.cmd_generate_controller(args[2..]) or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'model' {
					if args.len < 4 {
						eprintln('Error: Model name and fields required')
						eprintln('Usage: varel generate model <name> <field:type> [field:type...]')
						eprintln('Example: varel generate model Product name:string price:decimal')
						exit(1)
					}
					cli.cmd_generate_model(args[2..]) or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				'migration' {
					if args.len < 3 {
						eprintln('Error: Migration name required')
						eprintln('Usage: varel generate migration <name>')
						exit(1)
					}
					cli.cmd_db_generate_migration(args[2]) or {
						eprintln('Error: ${err}')
						exit(1)
					}
				}
				else {
					eprintln('Error: Unknown generate type "${gen_type}"')
					eprintln('')
					print_generate_usage()
					exit(1)
				}
			}
		}
		'user' {
			// User management commands
			if args.len < 2 {
				print_user_usage()
				exit(1)
			}
			user_command := args[1]
			match user_command {
				'create' {
					cli.user_create()
				}
				'list' {
					cli.user_list()
				}
				'delete' {
					if args.len < 3 {
						eprintln('Error: Username required')
						eprintln('Usage: varel user delete <username>')
						exit(1)
					}
					cli.user_delete(args[2])
				}
				else {
					eprintln('Error: Unknown user command "${user_command}"')
					eprintln('')
					print_user_usage()
					exit(1)
				}
			}
		}
		'secret' {
			// Secret key generation commands
			cli.cmd_secret(args[1..]) or {
				eprintln('Error: ${err}')
				exit(1)
			}
		}
		'serve', 'server' {
			// Server commands
			port := if args.len >= 2 && args[1] !in ['start', 'watch'] { args[1] } else { '' }

			if args.len >= 2 && args[1] == 'watch' {
				// Hot reload mode
				cli.cmd_serve_watch(port) or {
					eprintln('Error: ${err}')
					exit(1)
				}
			} else {
				// Normal mode
				cli.cmd_serve(port) or {
					eprintln('Error: ${err}')
					exit(1)
				}
			}
		}
		'version', '-v', '--version' {
			println('Varel version ${version}')
			println('V compiler: ${@VHASH}')
		}
		'help', '-h', '--help' {
			print_usage()
		}
		else {
			eprintln('Error: Unknown command "${command}"')
			eprintln('')
			print_usage()
			exit(1)
		}
	}
}

fn print_usage() {
	println('╦  ╦┌─┐┬─┐┌─┐┬')
	println('╚╗╔╝├─┤├┬┘├┤ │')
	println(' ╚╝ ┴ ┴┴└─└─┘┴─┘')
	println('Version ${version}')
	println('')
	println('A flexible, high-performance web framework for V')
	println('')
	println('Usage:')
	println('  varel <command> [arguments]')
	println('')
	println('Commands:')
	println('  new <name>      Create a new Varel project')
	println('  init            Initialize Varel in current directory')
	println('  serve           Start development server')
	println('  db              Database commands (create, migrate, rollback, etc.)')
	println('  generate        Generate code (migrations, models, controllers)')
	println('  user            User management (create, list, delete)')
	println('  secret          Secret key generation and management')
	println('  symlink         Create symlink in /usr/local/bin')
	println('  version         Show Varel version')
	println('  help            Show this help message')
	println('')
	println('Examples:')
	println('  varel new myapp                    # Create new project')
	println('  varel db create                    # Create database')
	println('  varel generate migration add_users # Generate migration')
	println('  varel db migrate                   # Run migrations')
	println('  varel serve                        # Start server')
	println('  varel serve 3000                   # Start on port 3000')
	println('  varel serve watch                  # Start with hot reload')
	println('')
	println('Get started:')
	println('  1. varel new myapp')
	println('  2. cd myapp')
	println('  3. varel db create')
	println('  4. varel serve')
	println('  5. Visit http://localhost:8080')
	println('')
	println('Documentation: https://github.com/leafscale/varel')
}

fn print_db_usage() {
	println('Database Commands:')
	println('')
	println('Usage:')
	println('  varel db <command>')
	println('')
	println('Commands:')
	println('  create        Create the database')
	println('  drop          Drop the database (with confirmation)')
	println('  migrate       Run all pending migrations')
	println('  rollback      Rollback the last migration')
	println('  status        Show migration status')
	println('  seed          Load seed data from db/seeds.sql')
	println('')
	println('Examples:')
	println('  varel db create         # Create database from config')
	println('  varel db migrate        # Run pending migrations')
	println('  varel db rollback       # Undo last migration')
	println('  varel db status         # List all migrations')
}

fn print_generate_usage() {
	println('Generate Commands:')
	println('')
	println('Usage:')
	println('  varel generate <type> <name> [options]')
	println('  varel g <type> <name>              # Short alias')
	println('')
	println('Types:')
	println('  scaffold       Generate full CRUD resource (controller, model, views, migration, tests)')
	println('  controller     Generate controller only')
	println('  model          Generate model only')
	println('  migration      Generate database migration')
	println('')
	println('Examples:')
	println('  varel generate scaffold Product name:string price:decimal description:text')
	println('  varel g scaffold User username:string email:string')
	println('  varel generate controller Products              # Full CRUD controller')
	println('  varel generate controller Api index show        # Controller with specific actions')
	println('  varel generate model Product name:string price:decimal')
	println('  varel generate migration create_users')
	println('')
	println('Field Types:')
	println('  string         Text field (VARCHAR)')
	println('  int/integer    Integer number')
	println('  f64/float/decimal  Decimal number')
	println('  bool/boolean   Boolean (true/false)')
	println('  text           Large text field (TEXT)')
}

fn print_user_usage() {
	println('User Management Commands:')
	println('')
	println('Usage:')
	println('  varel user <command> [arguments]')
	println('')
	println('Commands:')
	println('  create        Create a new user interactively')
	println('  list          List all users')
	println('  delete <user> Delete a user by username')
	println('')
	println('Examples:')
	println('  varel user create        # Create new user (interactive)')
	println('  varel user list          # Show all users')
	println('  varel user delete john   # Delete user "john"')
}
