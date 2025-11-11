module vareldb

// Note: Test helper functions (setup_test_db, etc.) are in test_helpers.v

// Test: Connect to database
fn test_connect() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_connect: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	assert db.config.database == 'varel_test'
	assert db.config.host == 'localhost'
	assert db.config.port == 5432
}

// Test: Connect with invalid credentials
fn test_connect_invalid_credentials() {
	db := connect(Config{
		host:     'localhost'
		port:     5432
		database: 'nonexistent_db'
		user:     'invalid_user'
		password: 'wrong_password'
	}) or {
		// Expected to fail
		assert err.msg().contains('password') || err.msg().contains('authentication')
			|| err.msg().contains('database') || err.msg().contains('does not exist')
		return
	}

	// Should not reach here
	assert false, 'Connection should have failed with invalid credentials'
}

// Test: Execute simple query
fn test_exec() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_exec: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE test_users (id SERIAL PRIMARY KEY, name VARCHAR(100))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Insert data
	db.exec("INSERT INTO test_users (name) VALUES ('Alice'), ('Bob'), ('Charlie')") or {
		assert false, 'Failed to insert data: ${err}'
		return
	}

	// Query data
	rows := db.exec('SELECT * FROM test_users ORDER BY id') or {
		assert false, 'Failed to query data: ${err}'
		return
	}

	assert rows.len == 3
	assert to_string(rows[0].vals[1], '') == 'Alice'
	assert to_string(rows[1].vals[1], '') == 'Bob'
	assert to_string(rows[2].vals[1], '') == 'Charlie'
}

// Test: Execute query with parameters
fn test_exec_params() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_exec_params: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE products (id SERIAL PRIMARY KEY, name VARCHAR(100), price DECIMAL(10,2))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Insert with parameters
	db.exec_params('INSERT INTO products (name, price) VALUES ($1, $2)', ['Laptop', '999.99']) or {
		assert false, 'Failed to insert with params: ${err}'
		return
	}

	// Query with parameters
	rows := db.exec_params('SELECT * FROM products WHERE name = $1', ['Laptop']) or {
		assert false, 'Failed to query with params: ${err}'
		return
	}

	assert rows.len == 1
	assert to_string(rows[0].vals[1], '') == 'Laptop'
	assert to_string(rows[0].vals[2], '') == '999.99'
}

// Test: Execute query returning one row
fn test_exec_one() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_exec_one: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE settings (key VARCHAR(50) PRIMARY KEY, value TEXT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Insert data
	db.exec("INSERT INTO settings (key, value) VALUES ('app_name', 'Varel')") or {
		assert false, 'Failed to insert data: ${err}'
		return
	}

	// Query one row
	row := db.exec_one("SELECT * FROM settings WHERE key = 'app_name'") or {
		assert false, 'Failed to query one row: ${err}'
		return
	}

	assert to_string(row.vals[0], '') == 'app_name'
	assert to_string(row.vals[1], '') == 'Varel'
}

// Test: Execute one with no rows returns error
fn test_exec_one_no_rows() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_exec_one_no_rows: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create empty table
	db.exec('CREATE TABLE empty_table (id INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Query should fail with no rows
	row := db.exec_one('SELECT * FROM empty_table') or {
		assert err.msg().contains('no rows')
		return
	}

	// Should not reach here
	assert false, 'exec_one should fail when no rows returned'
}

// Test: Execute one with parameters
fn test_exec_one_params() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_exec_one_params: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE users (id SERIAL PRIMARY KEY, email VARCHAR(100))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Insert data
	db.exec("INSERT INTO users (email) VALUES ('alice@example.com')") or {
		assert false, 'Failed to insert data: ${err}'
		return
	}

	// Query one row with params
	row := db.exec_one_params('SELECT * FROM users WHERE email = $1', ['alice@example.com']) or {
		assert false, 'Failed to query with params: ${err}'
		return
	}

	assert to_string(row.vals[1], '') == 'alice@example.com'
}

// Test: Query integer value
fn test_query_int() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_query_int: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Query count
	count := db.query_int('SELECT 42') or {
		assert false, 'Failed to query int: ${err}'
		return
	}

	assert count == 42
}

// Test: Query string value
fn test_query_string() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_query_string: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Query string
	result := db.query_string("SELECT 'Hello Varel'") or {
		assert false, 'Failed to query string: ${err}'
		return
	}

	assert result == 'Hello Varel'
}

// Test: Type conversion - to_int
fn test_to_int() {
	// Valid integer
	val := to_int(?string('123')) or {
		assert false, 'to_int failed on valid input'
		return
	}
	assert val == 123

	// NULL value
	to_int(?string(none)) or {
		assert err.msg().contains('NULL')
		return
	}
	assert false, 'to_int should fail on NULL'
}

// Test: Type conversion - to_i64
fn test_to_i64() {
	// Valid i64
	val := to_i64(?string('9223372036854775807')) or {
		assert false, 'to_i64 failed on valid input'
		return
	}
	assert val == 9223372036854775807

	// NULL value
	to_i64(?string(none)) or {
		assert err.msg().contains('NULL')
		return
	}
	assert false, 'to_i64 should fail on NULL'
}

// Test: Type conversion - to_f64
fn test_to_f64() {
	// Valid f64
	val := to_f64(?string('123.45')) or {
		assert false, 'to_f64 failed on valid input'
		return
	}
	assert val == 123.45

	// NULL value
	to_f64(?string(none)) or {
		assert err.msg().contains('NULL')
		return
	}
	assert false, 'to_f64 should fail on NULL'
}

// Test: Type conversion - to_bool
fn test_to_bool() {
	// Test various truthy values
	assert to_bool(?string('t')) or { false } == true
	assert to_bool(?string('true')) or { false } == true
	assert to_bool(?string('TRUE')) or { false } == true
	assert to_bool(?string('1')) or { false } == true
	assert to_bool(?string('yes')) or { false } == true
	assert to_bool(?string('YES')) or { false } == true

	// Test falsy values
	assert to_bool(?string('f')) or { true } == false
	assert to_bool(?string('false')) or { true } == false
	assert to_bool(?string('0')) or { true } == false
	assert to_bool(?string('no')) or { true } == false

	// NULL value
	to_bool(?string(none)) or {
		assert err.msg().contains('NULL')
		return
	}
	assert false, 'to_bool should fail on NULL'
}

// Test: Type conversion - to_string
fn test_to_string() {
	// Valid string
	val := to_string(?string('hello'), 'default')
	assert val == 'hello'

	// NULL value with default
	val_null := to_string(?string(none), 'default_value')
	assert val_null == 'default_value'

	// Empty string (not NULL)
	val_empty := to_string(?string(''), 'default')
	assert val_empty == ''
}

// Test: Type conversion - is_null
fn test_is_null() {
	// NULL value
	assert is_null(?string(none)) == true

	// Non-NULL value
	assert is_null(?string('value')) == false

	// Empty string (not NULL)
	assert is_null(?string('')) == false
}

// Test: Database close
fn test_close() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_close: ${err}')
		return
	}

	// Close should succeed
	db.close() or {
		assert false, 'Failed to close database: ${err}'
	}
}

// Test: Multiple sequential queries
fn test_multiple_queries() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_multiple_queries: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create table
	db.exec('CREATE TABLE counters (id SERIAL PRIMARY KEY, count INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Multiple inserts
	for i in 1 .. 6 {
		db.exec_params('INSERT INTO counters (count) VALUES ($1)', [i.str()]) or {
			assert false, 'Failed to insert: ${err}'
			return
		}
	}

	// Query total
	total := db.query_int('SELECT SUM(count) FROM counters') or {
		assert false, 'Failed to query sum: ${err}'
		return
	}

	assert total == 15 // 1+2+3+4+5
}
