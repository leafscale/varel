/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/cookies.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Cookie helpers (leverages V's cookie parsing)

******************************************************************************/

module http

// Parse cookies from request header
// Simple parser for Cookie header format: "name1=value1; name2=value2"
pub fn parse_cookies(header_value string) map[string]string {
	mut result := map[string]string{}

	if header_value == '' {
		return result
	}

	// Split by semicolon to get individual cookies
	cookie_parts := header_value.split(';')

	for part in cookie_parts {
		trimmed := part.trim_space()
		if trimmed == '' {
			continue
		}

		// Split by = to get name and value
		if idx := trimmed.index('=') {
			name := trimmed[..idx].trim_space()
			value := trimmed[idx + 1..].trim_space()
			if name != '' {
				result[name] = value
			}
		}
	}

	return result
}

// Cookie builder helpers
pub fn cookie(name string, value string) Cookie {
	return Cookie{
		name: name
		value: value
	}
}

pub fn (c Cookie) with_path(p string) Cookie {
	return Cookie{
		...c
		path: p
	}
}

pub fn (c Cookie) with_domain(d string) Cookie {
	return Cookie{
		...c
		domain: d
	}
}

pub fn (c Cookie) with_max_age(seconds int) Cookie {
	return Cookie{
		...c
		max_age: seconds
	}
}

pub fn (c Cookie) with_expires(expires string) Cookie {
	return Cookie{
		...c
		expires: expires
	}
}

pub fn (c Cookie) make_secure() Cookie {
	return Cookie{
		...c
		secure: true
	}
}

pub fn (c Cookie) make_http_only() Cookie {
	return Cookie{
		...c
		http_only: true
	}
}

pub fn (c Cookie) with_same_site(same_site string) Cookie {
	return Cookie{
		...c
		same_site: same_site
	}
}

// Common same-site values
pub const same_site_strict = 'Strict'
pub const same_site_lax = 'Lax'
pub const same_site_none = 'None'
