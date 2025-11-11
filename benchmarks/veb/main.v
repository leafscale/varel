module main

import veb
import json

struct App {
	veb.Context
}

pub fn (mut app App) index() veb.Result {
	return app.text('Hello, World!')
}

['/hello/:name']
pub fn (mut app App) hello(name string) veb.Result {
	return app.text('Hello, ${name}!')
}

['/json']
pub fn (mut app App) json_response() veb.Result {
	data := {
		'message': 'Hello, World!'
		'timestamp': '2025-10-16T00:00:00Z'
		'status': 'ok'
	}
	return app.json(data)
}

['/echo'; post]
pub fn (mut app App) echo() veb.Result {
	body := app.req.data
	return app.text(body)
}

fn main() {
	println('Veb benchmark server starting on :8082')
	veb.run[App](8082)
}
