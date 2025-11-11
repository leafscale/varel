/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/path_parser.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Path parsing and validation utilities for routing

******************************************************************************/

module router

// PathSegment represents a parsed segment of a route path
pub struct PathSegment {
pub:
	value      string   // The segment value (without : or * prefix)
	node_type  NodeType // Type of segment
	param_name string   // Parameter name for param/catchall segments
}

// normalize_path normalizes a route path for consistent matching
// - Ensures path starts with /
// - Removes trailing slashes (except for root)
// - Collapses consecutive slashes
pub fn normalize_path(path string) string {
	if path == '' || path == '/' {
		return '/'
	}

	mut normalized := path.trim_space()

	// Ensure starts with /
	if !normalized.starts_with('/') {
		normalized = '/' + normalized
	}

	// Collapse consecutive slashes
	for normalized.contains('//') {
		normalized = normalized.replace('//', '/')
	}

	// Remove trailing slash (except for root)
	if normalized.len > 1 && normalized.ends_with('/') {
		normalized = normalized[..normalized.len - 1]
	}

	return normalized
}

// validate_path validates a route path and returns an error if invalid
pub fn validate_path(path string) ! {
	if path == '' {
		return error('path cannot be empty')
	}

	// Check for spaces before normalization
	if path.contains(' ') {
		return error('path cannot contain spaces')
	}

	normalized := normalize_path(path)

	if normalized == '' {
		return error('path cannot be empty after normalization')
	}

	// Check for catchall in middle of path
	// Catchall must be the last segment (can have text after * for param name)
	if normalized.contains('/*') {
		catchall_pos := normalized.index('/*') or { -1 }
		if catchall_pos != -1 {
			// Check if there's a '/' after the catchall
			remainder := normalized[catchall_pos + 1..]
			if remainder.contains('/') {
				return error('catch-all routes (*) are only allowed at the end of the path')
			}
		}
	}

	// Validate parameter names
	segments := normalized.split('/')
	for segment in segments {
		if segment.starts_with(':') {
			if segment.len == 1 {
				return error('parameter name cannot be empty')
			}
			// Check parameter name is valid identifier
			param_name := segment[1..]
			if !is_valid_identifier(param_name) {
				return error('invalid parameter name: ${param_name}')
			}
		} else if segment.starts_with('*') {
			if segment.len == 1 {
				return error('catch-all parameter name cannot be empty')
			}
			// Check parameter name is valid identifier
			param_name := segment[1..]
			if !is_valid_identifier(param_name) {
				return error('invalid catch-all parameter name: ${param_name}')
			}
		}
	}
}

// is_valid_identifier checks if a string is a valid identifier (for parameter names)
fn is_valid_identifier(name string) bool {
	if name.len == 0 {
		return false
	}

	// First character must be letter or underscore
	first := name[0]
	if !((first >= `a` && first <= `z`) || (first >= `A` && first <= `Z`) || first == `_`) {
		return false
	}

	// Remaining characters can be letters, digits, or underscores
	for i := 1; i < name.len; i++ {
		c := name[i]
		if !((c >= `a` && c <= `z`) || (c >= `A` && c <= `Z`) || (c >= `0` && c <= `9`)
			|| c == `_`) {
			return false
		}
	}

	return true
}

// parse_segment parses a single path segment and determines its type
pub fn parse_segment(segment string) PathSegment {
	if segment.len == 0 {
		return PathSegment{
			value: ''
			node_type: .static
			param_name: ''
		}
	}

	// Check for parameter segment (:param)
	if segment.starts_with(':') {
		param_name := segment[1..]
		return PathSegment{
			value: segment
			node_type: .param
			param_name: param_name
		}
	}

	// Check for catch-all segment (*path)
	if segment.starts_with('*') {
		param_name := segment[1..]
		return PathSegment{
			value: segment
			node_type: .catchall
			param_name: param_name
		}
	}

	// Static segment
	return PathSegment{
		value: segment
		node_type: .static
		param_name: ''
	}
}

// parse_path parses a route path into segments
pub fn parse_path(path string) []PathSegment {
	normalized := normalize_path(path)

	if normalized == '/' {
		return [
			PathSegment{
				value: '/'
				node_type: .static
				param_name: ''
			},
		]
	}

	segments := normalized.split('/')
	mut result := []PathSegment{}

	for segment in segments {
		if segment.len == 0 {
			continue // Skip empty segments
		}
		result << parse_segment(segment)
	}

	return result
}
