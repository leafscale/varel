module main

import app
import http

fn main() {
	mut my_app := app.new('test-server')

	// Simple route
	my_app.get('/', fn (mut ctx http.Context) http.Response {
		return ctx.text('Hello from multi-worker server!')
	}) or { panic(err) }

	my_app.get('/hello/:name', fn (mut ctx http.Context) http.Response {
		name := ctx.param('name') or { 'World' }
		return ctx.text('Hello, ${name}!')
	}) or { panic(err) }

	// Start server (will spawn workers)
	my_app.listen(':8080')
}
