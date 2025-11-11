module vareldb

import db.pg

// Transaction wrapper (Sequel-inspired pattern)
pub struct Transaction {
mut:
	conn   &pg.DB
	active bool
}

// Execute a query within the transaction
pub fn (mut tx Transaction) exec(query string) ![]pg.Row {
	if !tx.active {
		return error('transaction is not active')
	}
	return tx.conn.exec(query)
}

// Execute a query with parameters within the transaction
pub fn (mut tx Transaction) exec_params(query string, params []string) ![]pg.Row {
	if !tx.active {
		return error('transaction is not active')
	}
	return tx.conn.exec_param_many(query, params)
}

// Execute a query and return first row
pub fn (mut tx Transaction) exec_one(query string) !pg.Row {
	rows := tx.exec(query)!
	if rows.len == 0 {
		return error('no rows returned')
	}
	return rows[0]
}

// Execute a query with params and return first row
pub fn (mut tx Transaction) exec_one_params(query string, params []string) !pg.Row {
	rows := tx.exec_params(query, params)!
	if rows.len == 0 {
		return error('no rows returned')
	}
	return rows[0]
}

// Create a savepoint (nested transaction support)
pub fn (mut tx Transaction) savepoint(name string) ! {
	if !tx.active {
		return error('transaction is not active')
	}
	tx.conn.savepoint(name)!
}

// Rollback to a savepoint
pub fn (mut tx Transaction) rollback_to(name string) ! {
	if !tx.active {
		return error('transaction is not active')
	}
	tx.conn.rollback_to(name)!
}

// Manually commit the transaction (usually auto-committed)
pub fn (mut tx Transaction) commit() ! {
	if !tx.active {
		return error('transaction is not active')
	}
	tx.conn.commit()!
	tx.active = false
}

// Manually rollback the transaction (usually auto-rolled back on error)
pub fn (mut tx Transaction) rollback() ! {
	if !tx.active {
		return error('transaction is not active')
	}
	tx.conn.rollback()!
	tx.active = false
}
