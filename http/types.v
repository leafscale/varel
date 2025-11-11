/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/types.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Core HTTP types for Varel web framework

******************************************************************************/

module http

// Cookie represents an HTTP cookie
pub struct Cookie {
pub:
	name      string
	value     string
	path      string = '/'
	domain    string
	expires   string
	max_age   int
	secure    bool
	http_only bool
	same_site string
}

// FormFile represents an uploaded file
pub struct FormFile {
pub:
	name         string
	filename     string
	content_type string
	data         []u8
}
