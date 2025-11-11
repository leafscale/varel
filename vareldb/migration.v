module vareldb

import os
import time

// Migration file representation
pub struct Migration {
pub:
	version   string // timestamp: 20250112120000
	name      string // create_users
	up_file   string // full path to .up.sql
	down_file string // full path to .down.sql
}

// Migration status
pub struct MigrationStatus {
pub:
	version    string
	name       string
	applied_at string
	applied    bool
}

// Migrator manages database migrations (Sequel-inspired)
pub struct Migrator {
mut:
	db             &DB
	migrations_dir string
}

// Create a new migrator
pub fn new_migrator(mut db DB, migrations_dir string) Migrator {
	return Migrator{
		db: db
		migrations_dir: migrations_dir
	}
}

// Ensure schema_migrations table exists
pub fn (mut m Migrator) ensure_schema_table() ! {
	m.db.exec('
		CREATE TABLE IF NOT EXISTS schema_migrations (
			version VARCHAR(14) PRIMARY KEY,
			name VARCHAR(255) NOT NULL,
			applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
		)
	')!
}

// Find all migration files in directory
pub fn (m &Migrator) find_migrations() ![]Migration {
	if !os.exists(m.migrations_dir) {
		return error('migrations directory not found: ${m.migrations_dir}')
	}

	files := os.ls(m.migrations_dir)!
	mut migrations_map := map[string]Migration{}

	// Parse migration files
	for file in files {
		if file.ends_with('.up.sql') {
			// Extract version and name from filename
			// Format: 20250112120000_create_users.up.sql
			parts := file.replace('.up.sql', '').split('_')
			if parts.len < 2 {
				continue
			}

			version := parts[0]
			name := parts[1..].join('_')

			mut migration := migrations_map[version] or {
				Migration{
					version: version
					name: name
					up_file: ''
					down_file: ''
				}
			}
			migration = Migration{
				...migration
				up_file: os.join_path(m.migrations_dir, file)
			}
			migrations_map[version] = migration
		} else if file.ends_with('.down.sql') {
			parts := file.replace('.down.sql', '').split('_')
			if parts.len < 2 {
				continue
			}

			version := parts[0]
			name := parts[1..].join('_')

			mut migration := migrations_map[version] or {
				Migration{
					version: version
					name: name
					up_file: ''
					down_file: ''
				}
			}
			migration = Migration{
				...migration
				down_file: os.join_path(m.migrations_dir, file)
			}
			migrations_map[version] = migration
		}
	}

	// Convert map to sorted array
	mut migrations := migrations_map.values()
	migrations.sort(a.version < b.version)

	return migrations
}

// Get applied migrations from database
pub fn (mut m Migrator) get_applied_migrations() ![]string {
	m.ensure_schema_table()!

	rows := m.db.exec('SELECT version FROM schema_migrations ORDER BY version')!
	mut versions := []string{}
	for row in rows {
		if row.vals.len > 0 {
			if version := row.vals[0] {
				versions << version
			}
		}
	}
	return versions
}

// Get pending migrations
pub fn (mut m Migrator) get_pending_migrations() ![]Migration {
	all_migrations := m.find_migrations()!
	applied := m.get_applied_migrations()!

	mut pending := []Migration{}
	for migration in all_migrations {
		if migration.version !in applied {
			pending << migration
		}
	}
	return pending
}

// Run all pending migrations
pub fn (mut m Migrator) migrate() ! {
	pending := m.get_pending_migrations()!

	if pending.len == 0 {
		println('No pending migrations')
		return
	}

	println('Running ${pending.len} migration(s)...')

	for migration in pending {
		m.migrate_up(migration)!
	}

	println('All migrations completed successfully')
}

// Run a single migration up
pub fn (mut m Migrator) migrate_up(migration Migration) ! {
	if migration.up_file == '' {
		return error('no up file for migration ${migration.version}')
	}

	println('Migrating: ${migration.version}_${migration.name}')

	// Read SQL file
	migration_sql := os.read_file(migration.up_file)!

	// Run in transaction
	m.db.transaction(fn [migration, migration_sql] (mut tx Transaction) ! {
		// Execute migration SQL
		tx.exec(migration_sql)!

		// Record migration
		tx.exec_params('
			INSERT INTO schema_migrations (version, name)
			VALUES ($1, $2)
		', [migration.version, migration.name])!
	})!

	println('Migrated:  ${migration.version}_${migration.name}')
}

// Rollback the last migration
pub fn (mut m Migrator) rollback() ! {
	applied := m.get_applied_migrations()!

	if applied.len == 0 {
		println('No migrations to rollback')
		return
	}

	// Get the last applied version
	last_version := applied[applied.len - 1]

	// Find the migration
	all_migrations := m.find_migrations()!
	mut migration := Migration{}
	mut found := false

	for mig in all_migrations {
		if mig.version == last_version {
			migration = mig
			found = true
			break
		}
	}

	if !found {
		return error('migration file not found for version ${last_version}')
	}

	m.migrate_down(migration)!
	println('Rollback completed successfully')
}

// Run a single migration down
pub fn (mut m Migrator) migrate_down(migration Migration) ! {
	if migration.down_file == '' {
		return error('no down file for migration ${migration.version}')
	}

	println('Reverting: ${migration.version}_${migration.name}')

	// Read SQL file
	rollback_sql := os.read_file(migration.down_file)!

	// Run in transaction
	m.db.transaction(fn [migration, rollback_sql] (mut tx Transaction) ! {
		// Execute rollback SQL
		tx.exec(rollback_sql)!

		// Remove migration record
		tx.exec_params('
			DELETE FROM schema_migrations
			WHERE version = $1
		', [migration.version])!
	})!

	println('Reverted:  ${migration.version}_${migration.name}')
}

// Get migration status (all migrations with applied status)
pub fn (mut m Migrator) status() ![]MigrationStatus {
	all_migrations := m.find_migrations()!
	applied_versions := m.get_applied_migrations()!

	// Get applied timestamps
	rows := m.db.exec('SELECT version, name, applied_at FROM schema_migrations ORDER BY version')!
	mut applied_map := map[string]string{}
	for row in rows {
		if row.vals.len >= 3 {
			if version := row.vals[0] {
				if applied_at := row.vals[2] {
					applied_map[version] = applied_at
				}
			}
		}
	}

	mut status := []MigrationStatus{}
	for migration in all_migrations {
		applied := migration.version in applied_versions
		applied_at := applied_map[migration.version] or { '' }

		status << MigrationStatus{
			version: migration.version
			name: migration.name
			applied: applied
			applied_at: applied_at
		}
	}

	return status
}

// Generate a new migration file (timestamp-based like Sequel)
pub fn generate_migration(migrations_dir string, name string) ! {
	// Ensure directory exists
	if !os.exists(migrations_dir) {
		os.mkdir_all(migrations_dir)!
	}

	// Generate timestamp version (YYYYMMDDHHmmss)
	now := time.now()
	version := now.custom_format('YYYYMMDDHHmmss')

	// Create filenames
	up_file := os.join_path(migrations_dir, '${version}_${name}.up.sql')
	down_file := os.join_path(migrations_dir, '${version}_${name}.down.sql')

	// Create up file with template
	up_content := '-- Migration: ${name}
-- Created: ${now.format_ss()}

-- Add your UP migration SQL here

'
	os.write_file(up_file, up_content)!

	// Create down file with template
	down_content := '-- Migration: ${name}
-- Created: ${now.format_ss()}

-- Add your DOWN migration SQL here (reverse of UP)

'
	os.write_file(down_file, down_content)!

	println('Created migration files:')
	println('  ${up_file}')
	println('  ${down_file}')
}
