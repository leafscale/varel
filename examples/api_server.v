/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: examples/api_server.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Comprehensive API server example demonstrating Varel features

******************************************************************************/

@[has_globals]
module main

import app
import http
import middleware

// User model
struct User {
pub mut:
	id    int    @[json: 'id']
	name  string @[json: 'name']
	email string @[json: 'email']
}

// In-memory database simulation
__global (
	users   []User
	next_id int
)

fn main() {
	// Initialize some test data
	users = [
		User{id: 1, name: 'Alice Smith', email: 'alice@example.com'},
		User{id: 2, name: 'Bob Jones', email: 'bob@example.com'},
		User{id: 3, name: 'Carol White', email: 'carol@example.com'},
	]
	next_id = 4

	// Create application
	mut a := app.new('Varel API Server')

	// Global middleware
	mut logger := middleware.new_logger_middleware(middleware.LoggerConfig{})
	a.use_middleware(logger)

	mut recovery := middleware.new_recovery_middleware(middleware.RecoveryConfig{})
	a.use_middleware(recovery)

	mut request_id := middleware.new_request_id_middleware(middleware.RequestIDConfig{})
	a.use_middleware(request_id)

	mut health_check := middleware.new_health_check_middleware(middleware.HealthCheckConfig{})
	a.use_middleware(health_check) // /health and /ready endpoints

	// Root endpoint
	a.get('/', root_handler) or { panic(err) }

	// API v1 routes with CORS
	mut api := a.group('/api/v1')

	mut cors_mw := middleware.new_cors_middleware(middleware.CORSConfig{})
	api.use_middleware(cors_mw)

	// User CRUD endpoints
	api.get('/users', list_users) or { panic(err) }
	api.get('/users/:id', get_user) or { panic(err) }
	api.post('/users', create_user) or { panic(err) }
	api.put('/users/:id', update_user) or { panic(err) }
	api.delete('/users/:id', delete_user) or { panic(err) }

	// Search endpoint
	api.get('/search', search_users) or { panic(err) }

	// Start server
	println('API Server Features:')
	println('  • RESTful user CRUD operations')
	println('  • Health checks: /health, /ready')
	println('  • CORS enabled for /api/v1/*')
	println('  • Request logging with IDs')
	println('  • Panic recovery middleware')
	println('  • Graceful shutdown (Ctrl+C)')
	println('')

	a.listen(':8080')
}

// Root handler - API documentation
fn root_handler(mut ctx http.Context) http.Response {
	return ctx.html(200, '<!DOCTYPE html>
<html>
<head>
    <title>Varel API Server</title>
    <style>
        body { font-family: sans-serif; max-width: 800px; margin: 40px auto; padding: 20px; }
        h1 { color: #667eea; }
        code { background: #f4f4f4; padding: 2px 6px; border-radius: 3px; }
        .endpoint { background: #f9f9f9; padding: 15px; margin: 10px 0; border-left: 4px solid #667eea; }
        .method { font-weight: bold; color: #667eea; }
    </style>
</head>
<body>
    <h1>Varel API Server</h1>
    <p>A RESTful API built with the Varel web framework.</p>

    <h2>Endpoints</h2>

    <div class="endpoint">
        <span class="method">GET</span> <code>/health</code><br>
        Liveness check - returns server health status
    </div>

    <div class="endpoint">
        <span class="method">GET</span> <code>/ready</code><br>
        Readiness check - returns server readiness status
    </div>

    <div class="endpoint">
        <span class="method">GET</span> <code>/api/v1/users</code><br>
        List all users
    </div>

    <div class="endpoint">
        <span class="method">GET</span> <code>/api/v1/users/:id</code><br>
        Get a specific user by ID
    </div>

    <div class="endpoint">
        <span class="method">POST</span> <code>/api/v1/users</code><br>
        Create a new user (JSON body: {"name": "...", "email": "..."})
    </div>

    <div class="endpoint">
        <span class="method">PUT</span> <code>/api/v1/users/:id</code><br>
        Update a user (JSON body: {"name": "...", "email": "..."})
    </div>

    <div class="endpoint">
        <span class="method">DELETE</span> <code>/api/v1/users/:id</code><br>
        Delete a user
    </div>

    <div class="endpoint">
        <span class="method">GET</span> <code>/api/v1/search?q=...</code><br>
        Search users by name or email
    </div>

    <h2>Try it</h2>
    <pre>
# List users
curl http://localhost:8080/api/v1/users

# Get user by ID
curl http://localhost:8080/api/v1/users/1

# Create user
curl -X POST http://localhost:8080/api/v1/users \\
  -H "Content-Type: application/json" \\
  -d \'{"name":"David Lee","email":"david@example.com"}\'

# Health check
curl http://localhost:8080/health
    </pre>
</body>
</html>')
}

// List all users
fn list_users(mut ctx http.Context) http.Response {
	return ctx.json_response(200, users)
}

// Get user by ID
fn get_user(mut ctx http.Context) http.Response {
	id := ctx.param('id').int()

	for user in users {
		if user.id == id {
			return ctx.json_response(200, user)
		}
	}

	return ctx.json_response(404, {
		'error': 'User not found'
	})
}

// Create new user
fn create_user(mut ctx http.Context) http.Response {
	name := ctx.form('name')
	email := ctx.form('email')

	if name == '' || email == '' {
		return ctx.json_response(400, {
			'error': 'Name and email are required'
		})
	}

	new_user := User{
		id: next_id
		name: name
		email: email
	}
	next_id++
	users << new_user

	return ctx.json_response(201, new_user)
}

// Update user
fn update_user(mut ctx http.Context) http.Response {
	id := ctx.param('id').int()
	name := ctx.form('name')
	email := ctx.form('email')

	for i, user in users {
		if user.id == id {
			if name != '' {
				users[i].name = name
			}
			if email != '' {
				users[i].email = email
			}
			return ctx.json_response(200, users[i])
		}
	}

	return ctx.json_response(404, {
		'error': 'User not found'
	})
}

// Delete user
fn delete_user(mut ctx http.Context) http.Response {
	id := ctx.param('id').int()

	for i, user in users {
		if user.id == id {
			users.delete(i)
			return ctx.text(204, '')
		}
	}

	return ctx.json_response(404, {
		'error': 'User not found'
	})
}

// Search users
fn search_users(mut ctx http.Context) http.Response {
	query := ctx.query('q')

	if query == '' {
		return ctx.json_response(400, {
			'error': 'Query parameter "q" is required'
		})
	}

	mut results := []User{}
	for user in users {
		if user.name.to_lower().contains(query.to_lower()) ||
		   user.email.to_lower().contains(query.to_lower()) {
			results << user
		}
	}

	return ctx.json_response(200, results)
}
