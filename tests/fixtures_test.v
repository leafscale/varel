/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: tests/fixtures_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Test fixture helpers tests

******************************************************************************/

module main

import leafscale.varel.testing

// Test unique fixtures
fn test_unique_email() {
	email1 := testing.unique_email()
	email2 := testing.unique_email()

	// Basic validation
	assert email1.contains('@example.com'), 'Email should contain domain'
	assert email2.contains('@example.com'), 'Email should contain domain'
}

fn test_unique_string() {
	str1 := testing.unique_string('test')
	str2 := testing.unique_string('test')

	assert str1.starts_with('test_'), 'String should start with prefix'
	assert str2.starts_with('test_'), 'String should start with prefix'
}

fn test_random_string() {
	s1 := testing.random_string(10)
	s2 := testing.random_string(10)

	assert s1.len == 10, 'Should be 10 characters'
	assert s2.len == 10, 'Should be 10 characters'
}

// Test user fixture builder
fn test_user_fixture_builder() {
	mut fixture := testing.build_user_fixture()
	fixture = fixture.with_username('testuser')
	fixture = fixture.with_email('test@example.com')
	fixture = fixture.with_password('secret123')

	assert fixture.username == 'testuser'
	assert fixture.email == 'test@example.com'
	assert fixture.password == 'secret123'
}

fn test_user_fixture_defaults() {
	fixture := testing.build_user_fixture()

	assert fixture.username != '', 'Should have default username'
	assert fixture.email.contains('@'), 'Should have valid email format'
	assert fixture.password == 'test123456', 'Should have default password'
}
