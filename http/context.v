/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/context.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Context type unifying Request and Response for handlers

******************************************************************************/

module http

import net.http as vhttp
import session
import templates
import leafscale.veemarker as vm
import vareldb

// HandlerFunc is the function signature for route handlers
// Takes a mutable Context and returns a Response
pub type HandlerFunc = fn (mut ctx Context) Response

// Context unifies Request and Response for handlers
pub struct Context {
pub mut:
	req      Request
	resp     Response
	params   map[string]string // Route parameters from router
	values   map[string]string // Middleware data storage
	session  &session.Session = unsafe { nil }     // Session data (set by session middleware)
	renderer &templates.Renderer = unsafe { nil }  // Template renderer (optional)
	db       &vareldb.DB = unsafe { nil }          // Database connection (worker-specific)
}

// Create context from V request
pub fn new_context(raw &vhttp.Request) Context {
	return Context{
		req: new_request(raw)
		resp: new_response()
		params: {}
		values: {}
	}
}

// Create context with template renderer
pub fn new_context_with_renderer(raw &vhttp.Request, renderer &templates.Renderer) Context {
	mut ctx := new_context(raw)
	ctx.renderer = renderer
	return ctx
}

// Create context with template renderer and database connection
pub fn new_context_with_db(raw &vhttp.Request, renderer &templates.Renderer, db &vareldb.DB) Context {
	mut ctx := new_context(raw)
	ctx.renderer = renderer
	ctx.db = db
	return ctx
}

// Request convenience methods
pub fn (ctx &Context) query(key string) string {
	return ctx.req.query_param(key)
}

pub fn (ctx &Context) query_all(key string) []string {
	return ctx.req.query_params(key)
}

pub fn (ctx &Context) has_query(key string) bool {
	return ctx.req.has_query(key)
}

pub fn (mut ctx Context) form(key string) string {
	return ctx.req.form_value(key)
}

pub fn (mut ctx Context) form_all(key string) []string {
	return ctx.req.form_values(key)
}

pub fn (ctx &Context) param(key string) string {
	return ctx.params[key] or { '' }
}

pub fn (ctx &Context) has_param(key string) bool {
	return key in ctx.params
}

pub fn (ctx &Context) header(key string) string {
	return ctx.req.header(key)
}

pub fn (ctx &Context) cookie(name string) string {
	return ctx.req.cookie(name)
}

pub fn (ctx &Context) has_cookie(name string) bool {
	return ctx.req.has_cookie(name)
}

pub fn (ctx &Context) json[T]() !T {
	return ctx.req.json[T]()
}

pub fn (ctx &Context) is_json() bool {
	return ctx.req.is_json()
}

pub fn (ctx &Context) method() string {
	return ctx.req.method
}

pub fn (ctx &Context) path() string {
	return ctx.req.path
}

pub fn (ctx &Context) is_get() bool {
	return ctx.req.is_get()
}

pub fn (ctx &Context) is_post() bool {
	return ctx.req.is_post()
}

pub fn (ctx &Context) is_put() bool {
	return ctx.req.is_put()
}

pub fn (ctx &Context) is_delete() bool {
	return ctx.req.is_delete()
}

// Response convenience methods
pub fn (mut ctx Context) status(code int) Response {
	mut resp := ctx.resp
	return resp.status(code)
}

pub fn (mut ctx Context) text(status_code int, body string) Response {
	mut resp := new_response()
	resp.status_code = status_code
	return resp.text(body)
}

pub fn (mut ctx Context) html(status_code int, body string) Response {
	mut resp := new_response()
	resp.status_code = status_code
	return resp.html(body)
}

pub fn (mut ctx Context) json_response[T](status_code int, data T) Response {
	mut resp := new_response()
	resp.status_code = status_code
	return resp.json(data)
}

pub fn (mut ctx Context) redirect(url string, status_code int) Response {
	mut resp := new_response()
	resp.status_code = status_code
	return resp.location(url)
}

pub fn (mut ctx Context) redirect_temporary(url string) Response {
	return ctx.redirect(url, 302)
}

pub fn (mut ctx Context) redirect_permanent(url string) Response {
	return ctx.redirect(url, 301)
}

pub fn (mut ctx Context) no_content() Response {
	mut resp := new_response()
	return resp.no_content()
}

pub fn (mut ctx Context) ok(body string) Response {
	return ctx.text(200, body)
}

pub fn (mut ctx Context) created[T](data T) Response {
	mut resp := new_response()
	resp.status_code = 201
	return resp.json(data)
}

pub fn (mut ctx Context) not_found(message string) Response {
	// If renderer available, use error template
	if ctx.renderer != unsafe { nil } {
		html := ctx.renderer.render_error_404(ctx.path(), message) or {
			// Fallback to plain text if template fails
			return ctx.text(404, message)
		}
		return ctx.html(404, html)
	}
	return ctx.text(404, message)
}

pub fn (mut ctx Context) bad_request(message string) Response {
	return ctx.text(400, message)
}

pub fn (mut ctx Context) unauthorized(message string) Response {
	return ctx.text(401, message)
}

pub fn (mut ctx Context) forbidden(message string) Response {
	return ctx.text(403, message)
}

pub fn (mut ctx Context) internal_error(message string) Response {
	// If renderer available, use error template
	if ctx.renderer != unsafe { nil } {
		html := ctx.renderer.render_error_500(message, '', ctx.path()) or {
			// Fallback to plain text if template fails
			return ctx.text(500, message)
		}
		return ctx.html(500, html)
	}
	return ctx.text(500, message)
}

// Set response cookie
pub fn (mut ctx Context) set_cookie(cookie Cookie) {
	ctx.resp.cookies << cookie
}

// Middleware data storage
pub fn (mut ctx Context) set(key string, value string) {
	ctx.values[key] = value
}

pub fn (ctx &Context) get(key string) string {
	return ctx.values[key] or { '' }
}

pub fn (ctx &Context) has(key string) bool {
	return key in ctx.values
}

// Session helper methods (require session middleware)
pub fn (ctx &Context) has_session() bool {
	return ctx.session != unsafe { nil }
}

pub fn (ctx &Context) session_get(key string) ?string {
	if !ctx.has_session() {
		return none
	}
	return ctx.session.get(key)
}

pub fn (mut ctx Context) session_set(key string, value string) {
	if ctx.has_session() {
		ctx.session.set(key, value)
	}
}

pub fn (mut ctx Context) session_delete(key string) {
	if ctx.has_session() {
		ctx.session.delete(key)
	}
}

pub fn (mut ctx Context) session_clear() {
	if ctx.has_session() {
		ctx.session.clear()
	}
}

pub fn (ctx &Context) is_authenticated() bool {
	if !ctx.has_session() {
		return false
	}
	return ctx.session.is_authenticated()
}

pub fn (ctx &Context) user_id() ?int {
	if !ctx.has_session() {
		return none
	}
	return ctx.session.user_id
}

pub fn (mut ctx Context) set_user(user_id int) {
	if ctx.has_session() {
		ctx.session.set_user(user_id)
	}
}

pub fn (mut ctx Context) regenerate_session() ! {
	if ctx.has_session() {
		ctx.session.regenerate_id()!
	} else {
		return error('no session to regenerate')
	}
}

// Authentication helper methods (require auth middleware)

// Get current authenticated user's ID
pub fn (ctx &Context) current_user_id() ?int {
	id_str := ctx.get('current_user_id')
	if id_str == '' {
		return none
	}
	return id_str.int()
}

// Get current authenticated user's username
pub fn (ctx &Context) current_username() string {
	return ctx.get('current_user_username')
}

// Get current authenticated user's email
pub fn (ctx &Context) current_email() string {
	return ctx.get('current_user_email')
}

// Check if current user is authenticated (alternative to is_authenticated)
pub fn (ctx &Context) has_current_user() bool {
	return ctx.get('current_user_id') != ''
}

// Template rendering methods (require templates configured in app)

// render renders a template file with layout and returns HTML response
pub fn (mut ctx Context) render(template_path string, data map[string]string) Response {
	if ctx.renderer == unsafe { nil } {
		return ctx.internal_error('Template renderer not configured')
	}

	// Convert string map to veemarker.Any map
	veemarker_data := templates.to_veemarker_data(data)

	// Render template with layout (Rails convention)
	html := ctx.renderer.render_with_layout(template_path, veemarker_data) or {
		eprintln('Template render error: ${err}')
		return ctx.internal_error('Failed to render template: ${template_path}')
	}

	return ctx.html(200, html)
}

// render_with_status renders a template with custom status code
pub fn (mut ctx Context) render_with_status(status_code int, template_path string, data map[string]string) Response {
	if ctx.renderer == unsafe { nil } {
		return ctx.internal_error('Template renderer not configured')
	}

	// Convert string map to veemarker.Any map
	veemarker_data := templates.to_veemarker_data(data)

	// Render template
	html := ctx.renderer.render(template_path, veemarker_data) or {
		eprintln('Template render error: ${err}')
		return ctx.internal_error('Failed to render template: ${template_path}')
	}

	return ctx.html(status_code, html)
}

// render_string renders a template string and returns HTML response
pub fn (mut ctx Context) render_string(template string, data map[string]string) Response {
	if ctx.renderer == unsafe { nil } {
		return ctx.internal_error('Template renderer not configured')
	}

	// Convert string map to veemarker.Any map
	veemarker_data := templates.to_veemarker_data(data)

	// Render template string
	html := ctx.renderer.render_string(template, veemarker_data) or {
		eprintln('Template render error: ${err}')
		return ctx.internal_error('Failed to render template string')
	}

	return ctx.html(200, html)
}

// render_data renders a template with structured data (arrays, objects, etc.) using layouts
// This method accepts map[string]vm.Any to support passing complex data to templates
// Like ctx.render(), this uses render_with_layout() to support layout templates
pub fn (mut ctx Context) render_data(template_path string, data map[string]vm.Any) Response {
	if ctx.renderer == unsafe { nil } {
		return ctx.internal_error('Template renderer not configured')
	}

	// Auto-inject helper variables into template data
	mut template_data := data.clone()

	// Inject base_url (scheme://host) - available in all templates
	host := ctx.header('Host')
	scheme := ctx.header('X-Forwarded-Proto')
	if scheme != '' {
		template_data['base_url'] = vm.Any('${scheme}://${host}')
	} else {
		template_data['base_url'] = vm.Any('http://${host}')
	}

	// Render template with layout support (uses render_with_layout like ctx.render())
	html := ctx.renderer.render_with_layout(template_path, template_data) or {
		eprintln('Template render error: ${err}')
		return ctx.internal_error('Failed to render template: ${template_path}')
	}

	return ctx.html(200, html)
}

// render_alpine renders a template with Alpine.js-friendly data preparation
// Automatically converts map[string]vm.Any data and injects Alpine.js utilities
// This is the recommended method for rendering templates that use Alpine.js
//
// Example usage in controllers:
//   return ctx.render_alpine('products/show', {
//       'product': vm.to_map(product)
//   })
//
// The method automatically:
// - Passes data through to VeeMarker (use ?alpine_json, ?js_string, ?html in templates)
// - Injects '_alpine_version' for debugging/feature detection
// - Uses render_with_layout for consistent layout handling
pub fn (mut ctx Context) render_alpine(template_path string, data map[string]vm.Any) Response {
	if ctx.renderer == unsafe { nil } {
		return ctx.internal_error('Template renderer not configured')
	}

	// Clone data to avoid modifying original
	mut alpine_data := data.clone()

	// Inject Alpine.js version info (useful for debugging and feature detection)
	alpine_data['_alpine_version'] = vm.Any('3.14.1')

	// Note: We don't auto-convert structs here because:
	// 1. Controllers should explicitly use vm.to_map() for clarity
	// 2. Not all data needs to be exposed to Alpine.js
	// 3. Explicit conversion is more predictable and debuggable

	// Render template with layout (Rails convention)
	html := ctx.renderer.render_with_layout(template_path, alpine_data) or {
		eprintln('Template render error: ${err}')
		return ctx.internal_error('Failed to render template: ${template_path}')
	}

	return ctx.html(200, html)
}

// Template helper methods

// url_for generates a URL for a given path with optional query parameters
// Example: ctx.url_for('/users/123') -> '/users/123'
// Example: ctx.url_for('/search', {'q': 'varel', 'page': '2'}) -> '/search?q=varel&page=2'
pub fn (ctx &Context) url_for(path string, query_params ...map[string]string) string {
	mut url := path

	// Add query parameters if provided
	if query_params.len > 0 {
		params := query_params[0].clone()
		if params.len > 0 {
			mut query_parts := []string{}
			for key, value in params {
				query_parts << '${key}=${value}'
			}
			url += '?' + query_parts.join('&')
		}
	}

	return url
}

// asset_path generates a path to a static asset in the public directory
// Example: ctx.asset_path('css/main.css') -> '/public/css/main.css'
// Example: ctx.asset_path('images/logo.png') -> '/public/images/logo.png'
pub fn (ctx &Context) asset_path(file_path string) string {
	// Remove leading slash if present
	mut path := file_path
	if path.starts_with('/') {
		path = path[1..]
	}

	return '/public/${path}'
}

// full_url generates a complete URL including scheme, host, and path
// Example: ctx.full_url('/users/123') -> 'http://localhost:8080/users/123'
pub fn (ctx &Context) full_url(path string) string {
	// Get host from Host header
	host := ctx.header('Host')

	// Get scheme from X-Forwarded-Proto header or default to http
	scheme := ctx.header('X-Forwarded-Proto')
	if scheme != '' {
		return '${scheme}://${host}${path}'
	}

	// Fallback: assume http
	return 'http://${host}${path}'
}
