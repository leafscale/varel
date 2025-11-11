/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: examples/hello_world.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Simple Hello World example with App framework

******************************************************************************/

module main

import app
import http
import middleware

fn main() {
	// Create new application
	mut a := app.new('Hello World')

	// Add global middleware
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{})
	a.use_middleware(logger)

	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	a.use_middleware(recovery)

	mut request_id := middleware.new_request_id_middleware(middleware.RequestIDConfig{})
	a.use_middleware(request_id)

	// Register routes
	a.get('/', home_handler) or { panic(err) }
	a.get('/hello/:name', hello_handler) or { panic(err) }
	a.get('/json', json_handler) or { panic(err) }
	a.post('/form', form_handler) or { panic(err) }

	// API group with CORS
	mut api := a.group('/api')

	mut cors_mw := middleware.new_cors_middleware(middleware.CORSConfig{})
	api.use_middleware(cors_mw)

	api.get('/users', api_users_handler) or { panic(err) }

	// Start server
	a.listen(':8080')
}

// Home handler
fn home_handler(mut ctx http.Context) http.Response {
	return ctx.html(200, '<h1>Welcome to Varel!</h1><p>Request ID: ${ctx.get('request_id')}</p>')
}

// Hello with parameter
fn hello_handler(mut ctx http.Context) http.Response {
	name := ctx.param('name')
	return ctx.text(200, 'Hello, ${name}!')
}

// JSON response example
struct User {
	id    int
	name  string
	email string
}

fn json_handler(mut ctx http.Context) http.Response {
	user := User{
		id: 1
		name: 'John Doe'
		email: 'john@example.com'
	}
	return ctx.json_response(200, user)
}

// Form handling example
fn form_handler(mut ctx http.Context) http.Response {
	name := ctx.form('name')
	email := ctx.form('email')

	if name == '' || email == '' {
		return ctx.bad_request('Name and email are required')
	}

	return ctx.text(200, 'Form submitted: ${name} (${email})')
}

// API users endpoint
fn api_users_handler(mut ctx http.Context) http.Response {
	users := [
		User{id: 1, name: 'Alice', email: 'alice@example.com'},
		User{id: 2, name: 'Bob', email: 'bob@example.com'},
	]
	return ctx.json_response(200, users)
}
