module cli

import os
import toml
import vareldb

// Database CLI commands

// cmd_db_create creates the database
pub fn cmd_db_create() ! {
	config := load_db_config()!

	println('Creating database: ${config.database}')

	// Connect to 'postgres' database to create the target database
	mut admin_config := vareldb.Config{
		...config
		database: 'postgres'
	}

	mut admin_db := vareldb.connect(admin_config)!
	defer {
		admin_db.close() or {}
	}

	// Check if database already exists
	result := admin_db.query_int('SELECT COUNT(*) FROM pg_database WHERE datname = \'${config.database}\'') or {
		0
	}

	if result > 0 {
		println('Database already exists: ${config.database}')
		return
	}

	// Create the database
	admin_db.exec('CREATE DATABASE ${config.database}')!
	println('Database created successfully: ${config.database}')
}

// cmd_db_drop drops the database
pub fn cmd_db_drop() ! {
	config := load_db_config()!

	println('Dropping database: ${config.database}')
	println('WARNING: This will permanently delete the database!')
	response := os.input('Are you sure? (yes/no): ')

	if response.trim_space().to_lower() != 'yes' {
		println('Database drop cancelled')
		return
	}

	// Connect to 'postgres' database to drop the target database
	mut admin_config := vareldb.Config{
		...config
		database: 'postgres'
	}

	mut admin_db := vareldb.connect(admin_config)!
	defer {
		admin_db.close() or {}
	}

	// Terminate all connections to the database first
	admin_db.exec("
		SELECT pg_terminate_backend(pg_stat_activity.pid)
		FROM pg_stat_activity
		WHERE pg_stat_activity.datname = '${config.database}'
		  AND pid <> pg_backend_pid()
	") or {}

	// Drop the database
	admin_db.exec('DROP DATABASE IF EXISTS ${config.database}')!
	println('Database dropped successfully: ${config.database}')
}

// cmd_db_migrate runs all pending migrations
pub fn cmd_db_migrate() ! {
	config := load_db_config()!
	mut database := vareldb.connect(config)!
	defer {
		database.close() or {}
	}

	migrations_dir := 'db/migrations'
	mut migrator := vareldb.new_migrator(mut database, migrations_dir)

	migrator.migrate()!
}

// cmd_db_rollback rolls back the last migration
pub fn cmd_db_rollback() ! {
	config := load_db_config()!
	mut database := vareldb.connect(config)!
	defer {
		database.close() or {}
	}

	migrations_dir := 'db/migrations'
	mut migrator := vareldb.new_migrator(mut database, migrations_dir)

	migrator.rollback()!
}

// cmd_db_status shows migration status
pub fn cmd_db_status() ! {
	config := load_db_config()!
	mut database := vareldb.connect(config)!
	defer {
		database.close() or {}
	}

	migrations_dir := 'db/migrations'
	mut migrator := vareldb.new_migrator(mut database, migrations_dir)

	status := migrator.status()!

	if status.len == 0 {
		println('No migrations found')
		return
	}

	println('Migration Status:')
	println('')
	println('Status    Version          Name                    Applied At')
	println('--------  --------------  ----------------------  -------------------')

	for s in status {
		status_mark := if s.applied { '[✓]' } else { '[ ]' }
		applied_str := if s.applied { s.applied_at } else { '' }
		println('${status_mark}      ${s.version}  ${s.name:22}  ${applied_str}')
	}
}

// cmd_db_generate_migration generates a new migration file
pub fn cmd_db_generate_migration(name string) ! {
	migrations_dir := 'db/migrations'
	vareldb.generate_migration(migrations_dir, name)!
}

// cmd_db_seed runs seed data
pub fn cmd_db_seed() ! {
	config := load_db_config()!
	mut database := vareldb.connect(config)!
	defer {
		database.close() or {}
	}

	seed_file := 'db/seeds.sql'

	if !os.exists(seed_file) {
		println('No seed file found: ${seed_file}')
		println('Create ${seed_file} with your seed data')
		return
	}

	println('Loading seed data from ${seed_file}')

	seed_sql := os.read_file(seed_file)!
	database.exec(seed_sql)!

	println('Seed data loaded successfully')
}

// Helper function to load database config from config/config.toml
fn load_db_config() !vareldb.Config {
	config_file := 'config/config.toml'

	if !os.exists(config_file) {
		return error('config file not found: ${config_file}')
	}

	doc := toml.parse_file(config_file)!
	db_section := doc.value('database').as_map()

	mut host := db_section['host'] or { toml.Any('localhost') }.string()
	mut port := db_section['port'] or { toml.Any(5432) }.int()
	mut database := db_section['database'] or { toml.Any('') }.string()
	mut user := db_section['user'] or { toml.Any('postgres') }.string()
	mut password := db_section['password'] or { toml.Any('') }.string()
	mut sslmode := db_section['sslmode'] or { toml.Any('prefer') }.string()
	_ := db_section['max_connections'] or { toml.Any(10) }.int()
	_ = db_section['min_connections'] or { toml.Any(2) }.int()
	_ = db_section['idle_timeout'] or { toml.Any(300) }.int()
	connect_timeout := db_section['connect_timeout'] or { toml.Any(30) }.int()

	// Apply environment variable overrides
	env_host := os.getenv('DB_HOST')
	if env_host != '' {
		host = env_host
	}

	env_port := os.getenv('DB_PORT')
	if env_port != '' {
		port = env_port.int()
	}

	env_database := os.getenv('DB_NAME')
	if env_database != '' {
		database = env_database
	}

	env_user := os.getenv('DB_USER')
	if env_user != '' {
		user = env_user
	}

	env_password := os.getenv('DB_PASSWORD')
	if env_password != '' {
		password = env_password
	}

	env_sslmode := os.getenv('DB_SSLMODE')
	if env_sslmode != '' {
		sslmode = env_sslmode
	}

	if database == '' {
		return error('database name not specified in config')
	}

	return vareldb.Config{
		host: host
		port: port
		database: database
		user: user
		password: password
		sslmode: sslmode
		connect_timeout: connect_timeout
	}
}
