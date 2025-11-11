module main

import app
import http
import os

fn main() {
	mut my_app := app.new('multi-worker-test')

	// Simple routes to test multi-worker server
	my_app.get('/', fn (mut ctx http.Context) http.Response {
		pid := os.getpid()
		return ctx.html(200, '<h1>Multi-Worker Test Server</h1>
			<p>Worker PID: ${pid}</p>
			<p><a href="/hello/world">Test /hello/:name route</a></p>
			<p><a href="/json">Test JSON response</a></p>')
	}) or { panic(err) }

	my_app.get('/hello/:name', fn (mut ctx http.Context) http.Response {
		name := ctx.param('name')
		pid := os.getpid()
		return ctx.ok('Hello, ${name}! (Worker PID: ${pid})')
	}) or { panic(err) }

	my_app.get('/json', fn (mut ctx http.Context) http.Response {
		pid := os.getpid()
		return ctx.ok('{"message":"Hello from multi-worker server","worker_pid":"${pid}"}')
	}) or { panic(err) }

	// Start multi-worker server
	println('Starting multi-worker test server...')
	println('Visit http://localhost:8080/')
	println('Press Ctrl+C to gracefully shutdown')
	println('')

	my_app.listen(':8080')
}
