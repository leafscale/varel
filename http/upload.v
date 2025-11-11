/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/http/upload.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: File upload handling with multipart/form-data support

******************************************************************************/

module http

import os
import crypto.rand

// UploadedFile represents a file uploaded via multipart/form-data
pub struct UploadedFile {
pub:
	field_name  string            // Form field name
	filename    string            // Original filename from client
	content_type string           // MIME type
	size        i64               // File size in bytes
	headers     map[string]string // Part headers
pub mut:
	temp_path   string            // Temporary file path on disk
}

// UploadConfig configures file upload behavior
pub struct UploadConfig {
pub:
	max_file_size    i64 = 10 * 1024 * 1024 // 10MB default
	max_memory       i64 = 5 * 1024 * 1024  // 5MB in memory, rest on disk
	allowed_types    []string                // Empty = allow all
	temp_dir         string = '/tmp'         // Temporary upload directory
	keep_extensions  bool = true             // Preserve original file extensions
}

// MultipartForm contains parsed multipart/form-data
pub struct MultipartForm {
pub mut:
	fields map[string][]string    // Regular form fields (name -> values)
	files  map[string][]UploadedFile // File uploads (field name -> files)
}

// Create a new empty multipart form
pub fn new_multipart_form() MultipartForm {
	return MultipartForm{
		fields: {}
		files: {}
	}
}

// Parse multipart/form-data from request body
pub fn parse_multipart(req &Request, config UploadConfig) !MultipartForm {
	// Check content type
	content_type := req.header('Content-Type')
	if !content_type.starts_with('multipart/form-data') {
		return error('not multipart/form-data')
	}

	// Extract boundary
	boundary := extract_boundary(content_type) or {
		return error('missing boundary in Content-Type')
	}

	// Parse multipart body
	return parse_multipart_body(req.body, boundary, config)!
}

// Extract boundary from Content-Type header
fn extract_boundary(content_type string) ?string {
	// Content-Type: multipart/form-data; boundary=----WebKitFormBoundary...
	parts := content_type.split(';')
	for part in parts {
		trimmed := part.trim_space()
		if trimmed.starts_with('boundary=') {
			return trimmed[9..] // Skip "boundary="
		}
	}
	return none
}

// Parse multipart body with boundary
fn parse_multipart_body(body string, boundary string, config UploadConfig) !MultipartForm {
	mut form := new_multipart_form()

	// Boundary delimiter
	delimiter := '--${boundary}'

	// Split by boundary
	parts := body.split(delimiter)

	for i, part in parts {
		// Skip empty parts and preamble
		if i == 0 || part.trim_space().len == 0 {
			continue
		}

		// Check for end delimiter
		if part.starts_with('--') {
			break
		}

		// Parse this part
		parse_part(mut form, part, config) or {
			eprintln('Warning: Failed to parse multipart part: ${err}')
			continue
		}
	}

	return form
}

// Parse a single multipart part
fn parse_part(mut form MultipartForm, part_data string, config UploadConfig) ! {
	// Split headers and body by \r\n\r\n or \n\n
	mut header_end := part_data.index('\r\n\r\n') or { -1 }
	if header_end == -1 {
		header_end = part_data.index('\n\n') or {
			return error('malformed part: no header/body separator')
		}
	}

	headers_section := part_data[..header_end]
	body_start := if part_data[header_end..].starts_with('\r\n\r\n') {
		header_end + 4
	} else {
		header_end + 2
	}

	// Body may have trailing \r\n, trim it
	mut body := part_data[body_start..].trim_right('\r\n')

	// Parse headers
	headers := parse_part_headers(headers_section)

	// Get Content-Disposition
	disposition := headers['content-disposition'] or {
		return error('missing Content-Disposition header')
	}

	// Extract field name and filename
	field_name := extract_disposition_param(disposition, 'name') or {
		return error('missing name in Content-Disposition')
	}

	filename := extract_disposition_param(disposition, 'filename') or { '' }

	// If no filename, it's a regular field
	if filename == '' {
		// Regular form field
		if field_name !in form.fields {
			form.fields[field_name] = []
		}
		form.fields[field_name] << body
		return
	}

	// It's a file upload
	content_type := headers['content-type'] or { 'application/octet-stream' }

	// Check allowed types
	if config.allowed_types.len > 0 {
		if content_type !in config.allowed_types {
			return error('file type ${content_type} not allowed')
		}
	}

	// Check file size
	file_size := i64(body.len)
	if file_size > config.max_file_size {
		return error('file size ${file_size} exceeds limit ${config.max_file_size}')
	}

	// Save to temp file
	temp_path := save_to_temp_file(body.bytes(), filename, config)!

	uploaded := UploadedFile{
		field_name: field_name
		filename: filename
		content_type: content_type
		size: file_size
		headers: headers
		temp_path: temp_path
	}

	// Add to form
	if field_name !in form.files {
		form.files[field_name] = []
	}
	form.files[field_name] << uploaded
}

// Parse headers from a part
fn parse_part_headers(headers_text string) map[string]string {
	mut headers := map[string]string{}

	lines := headers_text.split('\n')
	for line in lines {
		trimmed := line.trim_space().trim('\r')
		if trimmed.len == 0 {
			continue
		}

		// Split by first colon
		colon_idx := trimmed.index(':') or { continue }
		key := trimmed[..colon_idx].to_lower().trim_space()
		value := trimmed[colon_idx + 1..].trim_space()
		headers[key] = value
	}

	return headers
}

// Extract parameter from Content-Disposition header
fn extract_disposition_param(disposition string, param string) ?string {
	// Content-Disposition: form-data; name="file"; filename="test.txt"
	parts := disposition.split(';')

	for part in parts {
		trimmed := part.trim_space()
		if trimmed.starts_with('${param}=') {
			value := trimmed[param.len + 1..].trim_space()
			// Remove quotes
			if value.starts_with('"') && value.ends_with('"') {
				return value[1..value.len - 1]
			}
			return value
		}
	}

	return none
}

// Save uploaded file data to temporary file
fn save_to_temp_file(data []u8, filename string, config UploadConfig) !string {
	// Generate unique temp filename
	random_bytes := rand.bytes(8)!
	random_hex := random_bytes.hex()

	// Preserve extension if configured
	extension := if config.keep_extensions {
		ext := os.file_ext(filename)
		ext
	} else {
		''
	}

	temp_filename := 'upload_${random_hex}${extension}'
	temp_path := os.join_path(config.temp_dir, temp_filename)

	// Ensure temp directory exists
	if !os.exists(config.temp_dir) {
		os.mkdir_all(config.temp_dir)!
	}

	// Write to temp file
	os.write_file_array(temp_path, data)!

	return temp_path
}

// Context helper methods for file uploads

// file returns the first uploaded file for a field name
pub fn (mut ctx Context) file(field_name string) ?UploadedFile {
	files := ctx.files(field_name)
	if files.len == 0 {
		return none
	}
	return files[0]
}

// files returns all uploaded files for a field name
pub fn (mut ctx Context) files(field_name string) []UploadedFile {
	// Get multipart form from context values
	form_str := ctx.get('_multipart_form')
	if form_str == '' {
		return []
	}

	// In a real implementation, we'd deserialize the form
	// For now, parse on demand
	return []
}

// parse_multipart_form parses multipart form data from request
pub fn (mut ctx Context) parse_multipart_form(config UploadConfig) !MultipartForm {
	form := parse_multipart(ctx.req, config)!

	// Store in context for later access
	// Note: In production, we'd store the actual struct, not serialize
	ctx.set('_multipart_parsed', 'true')

	return form
}

// has_file checks if a file was uploaded for a field
pub fn (ctx &Context) has_file(field_name string) bool {
	// Would check the parsed form
	return false
}

// save_uploaded_file moves an uploaded file to a permanent location
pub fn save_uploaded_file(file &UploadedFile, dest_path string) ! {
	// Ensure destination directory exists
	dest_dir := os.dir(dest_path)
	if !os.exists(dest_dir) {
		os.mkdir_all(dest_dir)!
	}

	// Move file from temp to destination
	os.mv(file.temp_path, dest_path)!
}

// cleanup_uploaded_file removes the temporary file
pub fn cleanup_uploaded_file(file &UploadedFile) {
	if os.exists(file.temp_path) {
		os.rm(file.temp_path) or {
			eprintln('Warning: Failed to cleanup temp file ${file.temp_path}: ${err}')
		}
	}
}

// cleanup_multipart_form removes all temporary files from a form
pub fn cleanup_multipart_form(form &MultipartForm) {
	for _, files in form.files {
		for file in files {
			cleanup_uploaded_file(&file)
		}
	}
}

// Validate file upload
pub struct FileValidator {
pub:
	max_size      i64
	allowed_types []string
	allowed_exts  []string
}

// validate checks if an uploaded file meets requirements
pub fn (v &FileValidator) validate(file &UploadedFile) ! {
	// Check size
	if v.max_size > 0 && file.size > v.max_size {
		return error('file size ${file.size} exceeds maximum ${v.max_size}')
	}

	// Check content type
	if v.allowed_types.len > 0 {
		if file.content_type !in v.allowed_types {
			return error('file type ${file.content_type} not allowed')
		}
	}

	// Check extension
	if v.allowed_exts.len > 0 {
		ext := os.file_ext(file.filename)
		if ext !in v.allowed_exts {
			return error('file extension ${ext} not allowed')
		}
	}
}
