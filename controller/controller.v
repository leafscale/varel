/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/controller/controller.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Base controller for MVC pattern

******************************************************************************/

module controller

import http

// Controller is the base struct that all controllers can embed
// It provides a common type for controller pattern (currently empty)
pub struct Controller {
}

// Convenience methods for common responses - these are just helpers
// Controllers receive Context directly in their action methods

// html renders HTML response
pub fn (c &Controller) html(mut ctx http.Context, status int, body string) http.Response {
	return ctx.html(status, body)
}

// text renders plain text response
pub fn (c &Controller) text(mut ctx http.Context, status int, body string) http.Response {
	return ctx.text(status, body)
}

// json renders JSON response
pub fn (c &Controller) json[T](mut ctx http.Context, status int, data T) http.Response {
	return ctx.json_response(status, data)
}

// redirect returns a redirect response
pub fn (c &Controller) redirect(mut ctx http.Context, url string, status int) http.Response {
	return ctx.redirect(url, status)
}

// redirect_temporary returns a 302 redirect
pub fn (c &Controller) redirect_temporary(mut ctx http.Context, url string) http.Response {
	return ctx.redirect_temporary(url)
}

// redirect_permanent returns a 301 redirect
pub fn (c &Controller) redirect_permanent(mut ctx http.Context, url string) http.Response {
	return ctx.redirect_permanent(url)
}

// param gets a route parameter
pub fn (c &Controller) param(ctx &http.Context, name string) string {
	return ctx.param(name)
}

// query gets a query string parameter
pub fn (c &Controller) query(ctx &http.Context, name string) string {
	return ctx.query(name)
}

// form gets a form value
pub fn (c &Controller) form(mut ctx http.Context, name string) string {
	return ctx.form(name)
}

// not_found returns 404 response
pub fn (c &Controller) not_found(mut ctx http.Context, message string) http.Response {
	return ctx.not_found(message)
}

// internal_error returns 500 response
pub fn (c &Controller) internal_error(mut ctx http.Context, message string) http.Response {
	return ctx.internal_error(message)
}

// bad_request returns 400 response
pub fn (c &Controller) bad_request(mut ctx http.Context, message string) http.Response {
	return ctx.bad_request(message)
}

// unauthorized returns 401 response
pub fn (c &Controller) unauthorized(mut ctx http.Context, message string) http.Response {
	return ctx.unauthorized(message)
}

// forbidden returns 403 response
pub fn (c &Controller) forbidden(mut ctx http.Context, message string) http.Response {
	return ctx.forbidden(message)
}
