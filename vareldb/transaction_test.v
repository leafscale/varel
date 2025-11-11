module vareldb

// Test: Basic transaction commit
fn test_transaction_commit() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_commit: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE accounts (id SERIAL PRIMARY KEY, balance DECIMAL(10,2))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with auto-commit
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec("INSERT INTO accounts (balance) VALUES (100.00)")!
		tx.exec("INSERT INTO accounts (balance) VALUES (200.00)")!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	// Verify data was committed
	count := db.query_int('SELECT COUNT(*) FROM accounts') or {
		assert false, 'Failed to count rows: ${err}'
		return
	}

	assert count == 2
}

// Test: Transaction rollback on error
fn test_transaction_rollback() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_rollback: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE orders (id SERIAL PRIMARY KEY, amount DECIMAL(10,2) NOT NULL)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction that fails (will auto-rollback)
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec("INSERT INTO orders (amount) VALUES (50.00)")!
		// This will fail (NULL not allowed)
		tx.exec("INSERT INTO orders (amount) VALUES (NULL)")!
	}) or {
		// Expected to fail
		assert err.msg().contains('null') || err.msg().contains('NULL') || err.msg().contains('violates')
	}

	// Verify no data was committed (rollback worked)
	count := db.query_int('SELECT COUNT(*) FROM orders') or {
		assert false, 'Failed to count rows: ${err}'
		return
	}

	assert count == 0
}

// Test: Transaction exec with parameters
fn test_transaction_exec_params() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_exec_params: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE items (id SERIAL PRIMARY KEY, name VARCHAR(100), qty INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with parameterized queries
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec_params('INSERT INTO items (name, qty) VALUES ($1, $2)', ['Widget', '10'])!
		tx.exec_params('INSERT INTO items (name, qty) VALUES ($1, $2)', ['Gadget', '20'])!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	// Verify data
	rows := db.exec('SELECT * FROM items ORDER BY id') or {
		assert false, 'Failed to query: ${err}'
		return
	}

	assert rows.len == 2
	assert to_string(rows[0].vals[1], '') == 'Widget'
	assert to_string(rows[1].vals[1], '') == 'Gadget'
}

// Test: Transaction exec_one
fn test_transaction_exec_one() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_exec_one: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE settings (key VARCHAR(50), value TEXT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with exec_one
	mut result_value := ''
	db.transaction(fn [mut db, mut result_value] (mut tx Transaction) ! {
		tx.exec("INSERT INTO settings (key, value) VALUES ('version', '1.0')")!
		row := tx.exec_one("SELECT value FROM settings WHERE key = 'version'")!
		result_value = to_string(row.vals[0], '')
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	assert result_value == '1.0'
}

// Test: Transaction exec_one_params
fn test_transaction_exec_one_params() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_exec_one_params: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE config (name VARCHAR(50), val INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with exec_one_params
	mut result := 0
	db.transaction(fn [mut db, mut result] (mut tx Transaction) ! {
		tx.exec_params('INSERT INTO config (name, val) VALUES ($1, $2)', ['max_users', '100'])!
		row := tx.exec_one_params('SELECT val FROM config WHERE name = $1', ['max_users'])!
		result = to_int(row.vals[0])!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	assert result == 100
}

// Test: Transaction savepoint
fn test_transaction_savepoint() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_savepoint: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE logs (id SERIAL PRIMARY KEY, message TEXT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with savepoint and rollback to savepoint
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec("INSERT INTO logs (message) VALUES ('First')")!

		// Create savepoint
		tx.savepoint('sp1')!

		tx.exec("INSERT INTO logs (message) VALUES ('Second')")!

		// Rollback to savepoint (removes 'Second')
		tx.rollback_to('sp1')!

		tx.exec("INSERT INTO logs (message) VALUES ('Third')")!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	// Verify only 'First' and 'Third' exist (not 'Second')
	rows := db.exec('SELECT message FROM logs ORDER BY id') or {
		assert false, 'Failed to query: ${err}'
		return
	}

	assert rows.len == 2
	assert to_string(rows[0].vals[0], '') == 'First'
	assert to_string(rows[1].vals[0], '') == 'Third'
}

// Test: Manual transaction commit
fn test_transaction_manual_commit() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_manual_commit: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE tasks (id SERIAL PRIMARY KEY, title VARCHAR(100))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with manual commit
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec("INSERT INTO tasks (title) VALUES ('Task 1')")!
		// Manually commit (transaction won't auto-commit)
		tx.commit()!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	// Verify data committed
	count := db.query_int('SELECT COUNT(*) FROM tasks') or {
		assert false, 'Failed to count: ${err}'
		return
	}

	assert count == 1
}

// Test: Manual transaction rollback
fn test_transaction_manual_rollback() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_manual_rollback: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE events (id SERIAL PRIMARY KEY, name VARCHAR(100))') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with manual rollback
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec("INSERT INTO events (name) VALUES ('Event 1')")!
		// Manually rollback
		tx.rollback()!
	}) or {
		assert false, 'Transaction should succeed with manual rollback: ${err}'
		return
	}

	// Verify no data committed
	count := db.query_int('SELECT COUNT(*) FROM events') or {
		assert false, 'Failed to count: ${err}'
		return
	}

	assert count == 0
}

// Test: Transaction on inactive transaction fails
fn test_transaction_inactive_fails() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_inactive_fails: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE inactive_test (id INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Try to execute on inactive transaction
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.commit()! // Deactivates transaction

		// Should fail now
		tx.exec('INSERT INTO inactive_test (id) VALUES (1)') or {
			assert err.msg().contains('not active')
			return
		}
		assert false, 'exec should fail on inactive transaction'
	}) or {
		// Expected to fail
		return
	}

	assert false, 'Transaction should have failed with inactive transaction error'
}

// Test: Nested transactions with multiple savepoints
fn test_transaction_nested_savepoints() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_nested_savepoints: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create test table
	db.exec('CREATE TABLE nested (id SERIAL PRIMARY KEY, level INT)') or {
		assert false, 'Failed to create table: ${err}'
		return
	}

	// Transaction with nested savepoints
	db.transaction(fn [mut db] (mut tx Transaction) ! {
		tx.exec('INSERT INTO nested (level) VALUES (1)')!
		tx.savepoint('level1')!

		tx.exec('INSERT INTO nested (level) VALUES (2)')!
		tx.savepoint('level2')!

		tx.exec('INSERT INTO nested (level) VALUES (3)')!

		// Rollback level 3
		tx.rollback_to('level2')!

		tx.exec('INSERT INTO nested (level) VALUES (4)')!

		// Rollback level 2 and 4
		tx.rollback_to('level1')!

		tx.exec('INSERT INTO nested (level) VALUES (5)')!
	}) or {
		assert false, 'Transaction failed: ${err}'
		return
	}

	// Should only have level 1 and 5
	rows := db.exec('SELECT level FROM nested ORDER BY id') or {
		assert false, 'Failed to query: ${err}'
		return
	}

	assert rows.len == 2
	assert to_int(rows[0].vals[0])! == 1
	assert to_int(rows[1].vals[0])! == 5
}

// Test: Complex transaction with multiple operations
fn test_transaction_complex() {
	mut db := setup_test_db() or {
		eprintln('Skipping test_transaction_complex: ${err}')
		return
	}
	defer {
		db.close() or {}
	}

	// Create tables
	db.exec('CREATE TABLE customers (id SERIAL PRIMARY KEY, name VARCHAR(100), balance DECIMAL(10,2))') or {
		assert false, 'Failed to create customers table: ${err}'
		return
	}
	db.exec('CREATE TABLE transactions_log (id SERIAL PRIMARY KEY, customer_id INT, amount DECIMAL(10,2))') or {
		assert false, 'Failed to create transactions table: ${err}'
		return
	}

	// Complex transaction: create customer and record transaction
	mut customer_id := 0
	db.transaction(fn [mut db, mut customer_id] (mut tx Transaction) ! {
		// Insert customer
		row := tx.exec_one("INSERT INTO customers (name, balance) VALUES ('John Doe', 1000.00) RETURNING id")!
		customer_id = to_int(row.vals[0])!

		// Record transaction
		tx.exec_params('INSERT INTO transactions_log (customer_id, amount) VALUES ($1, $2)',
			[customer_id.str(), '1000.00'])!

		// Update balance
		tx.exec_params('UPDATE customers SET balance = balance + $1 WHERE id = $2',
			['500.00', customer_id.str()])!
	}) or {
		assert false, 'Complex transaction failed: ${err}'
		return
	}

	// Verify customer balance
	balance_rows := db.exec('SELECT balance FROM customers WHERE id = ${customer_id}') or {
		assert false, 'Failed to query balance: ${err}'
		return
	}

	assert balance_rows.len > 0
	balance_str := to_string(balance_rows[0].vals[0], '')
	assert balance_str == '1500.00'

	// Verify transaction log
	log_rows := db.exec('SELECT COUNT(*) FROM transactions_log WHERE customer_id = ${customer_id}') or {
		assert false, 'Failed to count logs: ${err}'
		return
	}

	assert log_rows.len > 0
	count := to_int(log_rows[0].vals[0])!
	assert count == 1
}
