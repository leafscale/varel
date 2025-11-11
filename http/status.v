/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/status.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: HTTP status code constants and helpers (leverages V's Status enum)

******************************************************************************/

module http

import net.http as vhttp

// Re-export V's Status enum for convenience
pub type Status = vhttp.Status

// Status helpers
pub fn status_text(status Status) string {
	return vhttp.status_from_int(int(status)).str()
}

pub fn status_from_int(code int) Status {
	return vhttp.status_from_int(code)
}

// Common status code constants for convenience
pub const status_ok = vhttp.Status.ok
pub const status_created = vhttp.Status.created
pub const status_accepted = vhttp.Status.accepted
pub const status_no_content = vhttp.Status.no_content
pub const status_moved_permanently = vhttp.Status.moved_permanently
pub const status_found = vhttp.Status.found
pub const status_see_other = vhttp.Status.see_other
pub const status_not_modified = vhttp.Status.not_modified
pub const status_temporary_redirect = vhttp.Status.temporary_redirect
pub const status_permanent_redirect = vhttp.Status.permanent_redirect
pub const status_bad_request = vhttp.Status.bad_request
pub const status_unauthorized = vhttp.Status.unauthorized
pub const status_forbidden = vhttp.Status.forbidden
pub const status_not_found = vhttp.Status.not_found
pub const status_method_not_allowed = vhttp.Status.method_not_allowed
pub const status_conflict = vhttp.Status.conflict
pub const status_unprocessable_entity = vhttp.Status.unprocessable_entity
pub const status_internal_server_error = vhttp.Status.internal_server_error
pub const status_not_implemented = vhttp.Status.not_implemented
pub const status_bad_gateway = vhttp.Status.bad_gateway
pub const status_service_unavailable = vhttp.Status.service_unavailable
