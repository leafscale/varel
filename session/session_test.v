module session

import time

// Test: Create new session
fn test_new_session() {
	sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	assert sess.id.len == 64 // 32 bytes hex = 64 chars
	assert sess.data.len == 0
	assert sess.user_id == none
	assert sess.modified == false
	assert sess.is_authenticated() == false
}

// Test: Generate session ID
fn test_generate_session_id() {
	id1 := generate_session_id() or {
		assert false, 'Failed to generate ID 1: ${err}'
		return
	}

	id2 := generate_session_id() or {
		assert false, 'Failed to generate ID 2: ${err}'
		return
	}

	// Should be 64 characters (32 bytes hex)
	assert id1.len == 64
	assert id2.len == 64

	// Should be different (random)
	assert id1 != id2

	// Should be hex characters
	for c in id1 {
		assert (c >= `0` && c <= `9`) || (c >= `a` && c <= `f`)
	}
}

// Test: Session get/set
fn test_session_get_set() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Set values
	sess.set('username', 'alice')
	sess.set('email', 'alice@example.com')

	assert sess.modified == true

	// Get values
	username := sess.get('username') or { '' }
	assert username == 'alice'

	email := sess.get('email') or { '' }
	assert email == 'alice@example.com'

	// Get non-existent key
	missing := sess.get('nonexistent') or { 'default' }
	assert missing == 'default'
}

// Test: Session delete
fn test_session_delete() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Set and delete
	sess.set('temp', 'value')
	assert sess.get('temp') or { '' } == 'value'

	sess.delete('temp')
	assert sess.modified == true

	// Should be gone
	deleted := sess.get('temp') or { 'none' }
	assert deleted == 'none'
}

// Test: Session clear
fn test_session_clear() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Add data and user
	sess.set('key1', 'value1')
	sess.set('key2', 'value2')
	sess.set_user(123)

	assert sess.data.len == 2
	assert sess.is_authenticated() == true

	// Clear
	sess.clear()

	assert sess.data.len == 0
	assert sess.user_id == none
	assert sess.is_authenticated() == false
	assert sess.modified == true
}

// Test: Session expiration
fn test_session_expiration() {
	// Create session with 1 second expiry
	sess := new_session(1) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Should not be expired yet
	assert sess.is_expired() == false

	// Wait for expiration
	time.sleep(2 * time.second)

	// Should be expired now
	assert sess.is_expired() == true
}

// Test: Regenerate session ID
fn test_regenerate_id() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	original_id := sess.id

	// Regenerate
	sess.regenerate_id() or {
		assert false, 'Failed to regenerate ID: ${err}'
		return
	}

	// ID should be different
	assert sess.id != original_id
	assert sess.id.len == 64
	assert sess.modified == true
}

// Test: Set and clear user
fn test_set_clear_user() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Initially no user
	assert sess.is_authenticated() == false
	assert sess.user_id == none

	// Set user
	sess.set_user(456)

	assert sess.is_authenticated() == true
	assert sess.user_id or { 0 } == 456
	assert sess.modified == true

	// Clear user
	sess.modified = false // Reset to test
	sess.clear_user()

	assert sess.is_authenticated() == false
	assert sess.user_id == none
	assert sess.modified == true
}

// Test: Session modified flag
fn test_modified_flag() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Initially not modified
	assert sess.modified == false

	// Set marks as modified
	sess.set('key', 'value')
	assert sess.modified == true

	// Reset
	sess.modified = false

	// Delete marks as modified
	sess.delete('key')
	assert sess.modified == true

	// Reset
	sess.modified = false

	// Clear marks as modified
	sess.clear()
	assert sess.modified == true

	// Reset
	sess.modified = false

	// Set user marks as modified
	sess.set_user(789)
	assert sess.modified == true

	// Reset
	sess.modified = false

	// Clear user marks as modified
	sess.clear_user()
	assert sess.modified == true

	// Reset
	sess.modified = false

	// Regenerate ID marks as modified
	sess.regenerate_id() or {
		assert false, 'Failed to regenerate ID: ${err}'
		return
	}
	assert sess.modified == true
}

// Test: Session with empty values
fn test_session_empty_values() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Set empty string
	sess.set('empty', '')

	// Should store empty string
	value := sess.get('empty') or { 'default' }
	assert value == ''
}

// Test: Session with special characters
fn test_session_special_characters() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Set values with special characters
	sess.set('special', 'value with spaces and "quotes"')
	sess.set('newlines', 'line1\nline2\nline3')
	sess.set('unicode', '世界 🌍 Καλημέρα')

	// Get values
	assert sess.get('special') or { '' } == 'value with spaces and "quotes"'
	assert sess.get('newlines') or { '' } == 'line1\nline2\nline3'
	assert sess.get('unicode') or { '' } == '世界 🌍 Καλημέρα'
}

// Test: Session creation time
fn test_session_creation_time() {
	before := time.now()

	sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	after := time.now()

	// Created time should be between before and after
	assert sess.created_at >= before
	assert sess.created_at <= after
}

// Test: Session expiration time
fn test_session_expiration_time() {
	max_age := 7200 // 2 hours

	sess := new_session(max_age) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Expiration should be max_age seconds after creation
	expected_expires := sess.created_at.add_seconds(max_age)
	actual_expires := sess.expires_at

	// Allow 1 second tolerance
	diff := actual_expires.unix() - expected_expires.unix()
	assert diff >= -1 && diff <= 1
}

// Test: Session not expired within max_age
fn test_session_not_expired_within_max_age() {
	sess := new_session(10) or { // 10 seconds
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Wait a bit but not past expiration
	time.sleep(1 * time.second)

	// Should not be expired
	assert sess.is_expired() == false
}

// Test: Multiple session IDs are unique
fn test_multiple_session_ids_unique() {
	mut ids := []string{}

	// Generate 100 session IDs
	for _ in 0 .. 100 {
		id := generate_session_id() or {
			assert false, 'Failed to generate ID: ${err}'
			return
		}
		ids << id
	}

	// All should be unique
	for i in 0 .. ids.len {
		for j in i + 1 .. ids.len {
			assert ids[i] != ids[j], 'Duplicate session ID found'
		}
	}
}

// Test: Session ID regeneration preserves data
fn test_regenerate_id_preserves_data() {
	mut sess := new_session(3600) or {
		assert false, 'Failed to create session: ${err}'
		return
	}

	// Add data
	sess.set('username', 'bob')
	sess.set('role', 'admin')
	sess.set_user(999)

	original_id := sess.id

	// Regenerate ID
	sess.regenerate_id() or {
		assert false, 'Failed to regenerate ID: ${err}'
		return
	}

	// ID changed
	assert sess.id != original_id

	// Data preserved
	assert sess.get('username') or { '' } == 'bob'
	assert sess.get('role') or { '' } == 'admin'
	assert sess.user_id or { 0 } == 999
	assert sess.is_authenticated() == true
}

// Test: Session data isolation
fn test_session_data_isolation() {
	mut sess1 := new_session(3600) or {
		assert false, 'Failed to create session 1: ${err}'
		return
	}

	mut sess2 := new_session(3600) or {
		assert false, 'Failed to create session 2: ${err}'
		return
	}

	// Set different data
	sess1.set('name', 'alice')
	sess2.set('name', 'bob')

	// Should be isolated
	assert sess1.get('name') or { '' } == 'alice'
	assert sess2.get('name') or { '' } == 'bob'

	// Modify one doesn't affect other
	sess1.set('name', 'charlie')
	assert sess1.get('name') or { '' } == 'charlie'
	assert sess2.get('name') or { '' } == 'bob'
}
