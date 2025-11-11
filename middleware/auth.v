/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/middleware/auth.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Authentication middleware

******************************************************************************/

module middleware

import vareldb

// AuthMiddleware configuration
pub struct AuthMiddleware {
	db           &vareldb.DB
	login_url    string = '/login'
	redirect_url string = '/dashboard'
}

// new_auth creates authentication middleware
pub fn new_auth(database &vareldb.DB) AuthMiddleware {
	return AuthMiddleware{
		db: database
	}
}

// new_auth_with_urls creates authentication middleware with custom URLs
pub fn new_auth_with_urls(database &vareldb.DB, login_url string, redirect_url string) AuthMiddleware {
	return AuthMiddleware{
		db: database
		login_url: login_url
		redirect_url: redirect_url
	}
}

// NOTE: Authentication middleware in v0.2.0+ must implement IMiddleware interface
// See session middleware for struct-based authentication patterns
// The closure-based auth helpers (require_auth, require_guest, optional_auth) were removed
// as they used the deprecated Middleware type
