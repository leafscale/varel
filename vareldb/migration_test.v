module vareldb

import os

// Note: setup_test_db() is defined in test_helpers.v

// Helper to create test migrations directory
fn setup_test_migrations() !string {
	test_dir := os.join_path(os.temp_dir(), 'varel_test_migrations_${os.getpid()}')
	os.mkdir_all(test_dir) or {}
	return test_dir
}

// Helper to clean up test migrations
fn cleanup_test_migrations(dir string) {
	os.rmdir_all(dir) or {}
}

// Helper to create a test migration file
fn create_test_migration(dir string, version string, name string, up_sql string, down_sql string) ! {
	up_file := os.join_path(dir, '${version}_${name}.up.sql')
	down_file := os.join_path(dir, '${version}_${name}.down.sql')

	os.write_file(up_file, up_sql)!
	os.write_file(down_file, down_sql)!
}

// Test: Create migrator
fn test_new_migrator() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_new_migrator: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	migrations_dir := '/tmp/migrations'
	migrator := new_migrator(mut db, migrations_dir)

	assert migrator.migrations_dir == migrations_dir
}

// Test: Ensure schema table creation
fn test_ensure_schema_table() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_ensure_schema_table: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	mut migrator := new_migrator(mut db, '/tmp/migrations')

	// Create schema table
	migrator.ensure_schema_table() or {
		assert false, 'Failed to ensure schema table: ${err}'
		return
	}

	// Verify table exists
	count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'schema_migrations'") or {
		assert false, 'Failed to query table count: ${err}'
		return
	}

	assert count == 1
}

// Test: Find migrations in directory
fn test_find_migrations() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_find_migrations: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create test migration files
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE users (id INT);', 'DROP TABLE users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250102120000', 'create_products',
		'CREATE TABLE products (id INT);', 'DROP TABLE products;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)

	// Find migrations
	migrations := migrator.find_migrations() or {
		assert false, 'Failed to find migrations: ${err}'
		return
	}

	assert migrations.len == 2
	assert migrations[0].version == '20250101120000'
	assert migrations[0].name == 'create_users'
	assert migrations[1].version == '20250102120000'
	assert migrations[1].name == 'create_products'
}

// Test: Find migrations with nonexistent directory
fn test_find_migrations_nonexistent_dir() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_find_migrations_nonexistent_dir: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	mut migrator := new_migrator(mut db, '/nonexistent/migrations')

	// Should error
	migrations := migrator.find_migrations() or {
		assert err.msg().contains('not found')
		return
	}

	assert false, 'Should fail with nonexistent directory'
}

// Test: Get applied migrations (empty)
fn test_get_applied_migrations_empty() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_get_applied_migrations_empty: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	mut migrator := new_migrator(mut db, '/tmp/migrations')

	// Get applied migrations (should be empty)
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}

	assert applied.len == 0
}

// Test: Get applied migrations (with data)
fn test_get_applied_migrations_with_data() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_get_applied_migrations_with_data: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	mut migrator := new_migrator(mut db, '/tmp/migrations')
	migrator.ensure_schema_table() or {
		assert false, 'Failed to ensure schema table: ${err}'
		return
	}

	// Insert some migration records
	db.exec_params("INSERT INTO schema_migrations (version, name) VALUES ($1, $2)",
		['20250101120000', 'create_users']) or {
		assert false, 'Failed to insert migration record: ${err}'
		return
	}

	db.exec_params("INSERT INTO schema_migrations (version, name) VALUES ($1, $2)",
		['20250102120000', 'create_products']) or {
		assert false, 'Failed to insert migration record: ${err}'
		return
	}

	// Get applied migrations
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}

	assert applied.len == 2
	assert applied[0] == '20250101120000'
	assert applied[1] == '20250102120000'
}

// Test: Get pending migrations
fn test_get_pending_migrations() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_get_pending_migrations: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create 3 migration files
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE users (id INT);', 'DROP TABLE users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250102120000', 'create_products',
		'CREATE TABLE products (id INT);', 'DROP TABLE products;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250103120000', 'create_orders',
		'CREATE TABLE orders (id INT);', 'DROP TABLE orders;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)
	migrator.ensure_schema_table() or {
		assert false, 'Failed to ensure schema table: ${err}'
		return
	}

	// Mark first migration as applied
	db.exec_params("INSERT INTO schema_migrations (version, name) VALUES ($1, $2)",
		['20250101120000', 'create_users']) or {
		assert false, 'Failed to insert migration record: ${err}'
		return
	}

	// Get pending migrations (should be 2)
	pending := migrator.get_pending_migrations() or {
		assert false, 'Failed to get pending migrations: ${err}'
		return
	}

	assert pending.len == 2
	assert pending[0].version == '20250102120000'
	assert pending[1].version == '20250103120000'
}

// Test: Migrate up single migration
fn test_migrate_up() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_migrate_up: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create migration
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE test_migration_users (id SERIAL PRIMARY KEY, name VARCHAR(100));',
		'DROP TABLE test_migration_users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)
	migrator.ensure_schema_table() or {
		assert false, 'Failed to ensure schema table: ${err}'
		return
	}

	// Find migration
	migrations := migrator.find_migrations() or {
		assert false, 'Failed to find migrations: ${err}'
		return
	}

	// Migrate up
	migrator.migrate_up(migrations[0]) or {
		assert false, 'Failed to migrate up: ${err}'
		return
	}

	// Verify table was created
	count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'test_migration_users'") or {
		assert false, 'Failed to query table count: ${err}'
		return
	}
	assert count == 1

	// Verify migration was recorded
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}
	assert applied.len == 1
	assert applied[0] == '20250101120000'
}

// Test: Migrate all pending
fn test_migrate() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_migrate: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create 2 migrations
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE mig_users (id INT);', 'DROP TABLE mig_users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250102120000', 'create_products',
		'CREATE TABLE mig_products (id INT);', 'DROP TABLE mig_products;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)

	// Run all migrations
	migrator.migrate() or {
		assert false, 'Failed to migrate: ${err}'
		return
	}

	// Verify both tables created
	users_count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'mig_users'") or {
		assert false, 'Failed to query users table: ${err}'
		return
	}
	assert users_count == 1

	products_count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'mig_products'") or {
		assert false, 'Failed to query products table: ${err}'
		return
	}
	assert products_count == 1

	// Verify both migrations recorded
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}
	assert applied.len == 2
}

// Test: Rollback migration
fn test_rollback() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_rollback: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create migration
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE rollback_users (id INT);', 'DROP TABLE rollback_users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)

	// Run migration
	migrator.migrate() or {
		assert false, 'Failed to migrate: ${err}'
		return
	}

	// Verify table exists
	before_count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'rollback_users'") or {
		assert false, 'Failed to query table: ${err}'
		return
	}
	assert before_count == 1

	// Rollback
	migrator.rollback() or {
		assert false, 'Failed to rollback: ${err}'
		return
	}

	// Verify table dropped
	after_count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'rollback_users'") or {
		assert false, 'Failed to query table: ${err}'
		return
	}
	assert after_count == 0

	// Verify migration record removed
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}
	assert applied.len == 0
}

// Test: Migration status
fn test_migration_status() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_migration_status: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create 3 migrations
	create_test_migration(migrations_dir, '20250101120000', 'create_users',
		'CREATE TABLE status_users (id INT);', 'DROP TABLE status_users;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250102120000', 'create_products',
		'CREATE TABLE status_products (id INT);', 'DROP TABLE status_products;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	create_test_migration(migrations_dir, '20250103120000', 'create_orders',
		'CREATE TABLE status_orders (id INT);', 'DROP TABLE status_orders;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)
	migrator.ensure_schema_table() or {
		assert false, 'Failed to ensure schema table: ${err}'
		return
	}

	// Apply first two migrations manually
	db.exec('CREATE TABLE status_users (id INT)') or {}
	db.exec_params("INSERT INTO schema_migrations (version, name) VALUES ($1, $2)",
		['20250101120000', 'create_users']) or {}

	db.exec('CREATE TABLE status_products (id INT)') or {}
	db.exec_params("INSERT INTO schema_migrations (version, name) VALUES ($1, $2)",
		['20250102120000', 'create_products']) or {}

	// Get status
	status := migrator.status() or {
		assert false, 'Failed to get status: ${err}'
		return
	}

	assert status.len == 3
	assert status[0].version == '20250101120000'
	assert status[0].applied == true
	assert status[1].version == '20250102120000'
	assert status[1].applied == true
	assert status[2].version == '20250103120000'
	assert status[2].applied == false
}

// Test: Generate migration files
fn test_generate_migration() {
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Generate migration
	generate_migration(migrations_dir, 'add_email_to_users') or {
		assert false, 'Failed to generate migration: ${err}'
		return
	}

	// Find generated files
	files := os.ls(migrations_dir) or {
		assert false, 'Failed to list files: ${err}'
		return
	}

	// Should have 2 files (up and down)
	assert files.len == 2

	// Check file names contain the migration name
	mut up_found := false
	mut down_found := false
	for file in files {
		if file.contains('add_email_to_users.up.sql') {
			up_found = true
		}
		if file.contains('add_email_to_users.down.sql') {
			down_found = true
		}
	}

	assert up_found == true
	assert down_found == true
}

// Test: Migration with SQL error rolls back
fn test_migration_sql_error_rolls_back() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_migration_sql_error_rolls_back: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test migrations directory
	migrations_dir := setup_test_migrations() or {
		assert false, 'Failed to create migrations dir: ${err}'
		return
	}
	defer {
		cleanup_test_migrations(migrations_dir)
	}

	// Create migration with invalid SQL
	create_test_migration(migrations_dir, '20250101120000', 'bad_migration',
		'CREATE TABLE error_test (id INT); INVALID SQL HERE;',
		'DROP TABLE error_test;') or {
		assert false, 'Failed to create migration: ${err}'
		return
	}

	mut migrator := new_migrator(mut db, migrations_dir)

	// Migration should fail
	migrator.migrate() or {
		// Expected to fail
		assert err.msg().contains('syntax') || err.msg().contains('ERROR') || err.msg().contains('INVALID')
	}

	// Verify table was NOT created (transaction rolled back)
	count := db.query_int("SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'error_test'") or {
		assert false, 'Failed to query table: ${err}'
		return
	}
	assert count == 0

	// Verify migration was NOT recorded
	applied := migrator.get_applied_migrations() or {
		assert false, 'Failed to get applied migrations: ${err}'
		return
	}
	assert applied.len == 0
}
