module main

import app
import http
import middleware
import os

fn main() {
	mut web_app := app.new('Production Features Demo')

	// Load config
	web_app.config_file('config/app.toml')

	// ======================
	// 1. COMPRESSION
	// ======================
	// Compress responses for better performance
	mut compression := middleware.new_compression_middleware(middleware.CompressionConfig{})
	web_app.use_middleware(compression)
	// Or use fast compression: middleware.new_compression_middleware(middleware.CompressionConfig{level: 1})
	// Or best compression: middleware.new_compression_middleware(middleware.CompressionConfig{level: 9})

	// ======================
	// 2. RATE LIMITING
	// ======================
	// Global rate limit: 100 requests per minute per IP
	mut rate_limit := middleware.new_rate_limit_middleware(middleware.RateLimitConfig{})
	web_app.use_middleware(rate_limit)

	// Or stricter: 10 req/min
	// mut rate_limit_strict := middleware.new_rate_limit_middleware(middleware.RateLimitConfig{requests_per_minute: 10})
	// web_app.use_middleware(rate_limit_strict)

	// Or per-hour: 1000 req/hour
	// mut rate_limit_hourly := middleware.new_rate_limit_middleware(middleware.RateLimitConfig{requests_per_minute: 1000, window_duration_secs: 3600})
	// web_app.use_middleware(rate_limit_hourly)

	// ======================
	// 3. CSRF PROTECTION
	// ======================
	// Protect against CSRF attacks
	csrf_secret := os.getenv('CSRF_SECRET') or { 'change-me-in-production-min-32-chars-long' }
	mut csrf_mw := middleware.new_csrf_middleware(middleware.CSRFConfig{
		secret: csrf_secret
		cookie_secure: false // Set true in production with HTTPS
	})
	web_app.use_middleware(csrf_mw)

	// ======================
	// 4. FILE UPLOADS
	// ======================
	// Configure upload directory
	upload_dir := './uploads'
	if !os.exists(upload_dir) {
		os.mkdir_all(upload_dir) or { panic(err) }
	}

	// Routes
	web_app.get('/', index)!
	web_app.get('/upload', upload_form)!
	web_app.post('/upload', handle_upload)!
	web_app.get('/download/:filename', download_file)!

	// API routes with stricter rate limiting
	api := web_app.group('/api')
	mut api_rate_limit := middleware.new_rate_limit_middleware(middleware.RateLimitConfig{
		requests_per_minute: 10
	})
	api.use_middleware(api_rate_limit)
	api.get('/data', api_data)!

	// Listen
	web_app.listen(':8080')
}

// Index page
fn index(mut ctx http.Context) http.Response {
	html := '<!DOCTYPE html>
<html>
<head>
	<title>Production Features Demo</title>
	<style>
		body { font-family: Arial; max-width: 800px; margin: 50px auto; padding: 20px; }
		h1 { color: #333; }
		.feature { background: #f5f5f5; padding: 15px; margin: 10px 0; border-radius: 5px; }
		a { color: #0066cc; text-decoration: none; }
		a:hover { text-decoration: underline; }
	</style>
</head>
<body>
	<h1>🚀 Varel Production Features Demo</h1>

	<div class="feature">
		<h2>✅ Features Enabled:</h2>
		<ul>
			<li><strong>Response Compression (gzip)</strong> - All responses compressed</li>
			<li><strong>Rate Limiting</strong> - 100 requests/min globally, 10 req/min on /api/*</li>
			<li><strong>CSRF Protection</strong> - All POST/PUT/DELETE requests protected</li>
			<li><strong>File Uploads</strong> - Multipart form-data support</li>
		</ul>
	</div>

	<div class="feature">
		<h2>🧪 Try It Out:</h2>
		<ul>
			<li><a href="/upload">File Upload Form</a> - Upload files with CSRF protection</li>
			<li><a href="/api/data">API Endpoint</a> - Rate limited to 10 req/min</li>
		</ul>
	</div>

	<div class="feature">
		<h2>📊 Check Headers:</h2>
		<p>Open browser DevTools > Network tab to see:</p>
		<ul>
			<li><code>Content-Encoding: gzip</code> - Response compressed</li>
			<li><code>Vary: Accept-Encoding</code> - Compression negotiation</li>
			<li><code>Set-Cookie: _csrf</code> - CSRF token cookie</li>
		</ul>
	</div>
</body>
</html>'

	return ctx.html(200, html)
}

// Upload form with CSRF protection
fn upload_form(mut ctx http.Context) http.Response {
	csrf_token := ctx.get('csrf_token')

	html := '<!DOCTYPE html>
<html>
<head>
	<title>File Upload Demo</title>
	<style>
		body { font-family: Arial; max-width: 600px; margin: 50px auto; padding: 20px; }
		form { background: #f9f9f9; padding: 30px; border-radius: 8px; }
		input[type="file"] { margin: 20px 0; padding: 10px; }
		button { background: #0066cc; color: white; padding: 12px 24px; border: none; border-radius: 4px; cursor: pointer; font-size: 16px; }
		button:hover { background: #0052a3; }
		.info { background: #e3f2fd; padding: 15px; margin-bottom: 20px; border-radius: 4px; border-left: 4px solid #2196F3; }
		a { color: #0066cc; }
	</style>
</head>
<body>
	<h1>📤 File Upload Demo</h1>

	<div class="info">
		<strong>CSRF Protected:</strong> This form is protected against Cross-Site Request Forgery attacks.
		The CSRF token is automatically included in the form.
	</div>

	<form action="/upload" method="POST" enctype="multipart/form-data">
		${middleware.csrf_field_html(csrf_token)}

		<label for="file">Choose file to upload:</label><br>
		<input type="file" id="file" name="file" required><br>

		<label for="description">Description (optional):</label><br>
		<input type="text" id="description" name="description" style="width: 100%; padding: 8px; margin: 10px 0;"><br>

		<button type="submit">Upload File</button>
	</form>

	<p><a href="/">← Back to home</a></p>
</body>
</html>'

	return ctx.html(200, html)
}

// Handle file upload
fn handle_upload(mut ctx http.Context) http.Response {
	// Parse multipart form
	upload_config := http.UploadConfig{
		max_file_size: 10 * 1024 * 1024 // 10MB max
		allowed_types: [
			'image/jpeg',
			'image/png',
			'image/gif',
			'application/pdf',
			'text/plain',
		]
		temp_dir: './uploads/temp'
		keep_extensions: true
	}

	form := ctx.parse_multipart_form(upload_config) or {
		return ctx.bad_request('Failed to parse upload: ${err}')
	}

	// Get uploaded file
	files := form.files['file'] or {
		http.cleanup_multipart_form(&form)
		return ctx.bad_request('No file uploaded')
	}

	if files.len == 0 {
		http.cleanup_multipart_form(&form)
		return ctx.bad_request('No file uploaded')
	}

	uploaded_file := files[0]

	// Get description
	description := form.fields['description'] or { [] }
	desc_text := if description.len > 0 { description[0] } else { 'No description' }

	// Save file permanently
	safe_filename := '${uploaded_file.filename}'
	dest_path := os.join_path('./uploads', safe_filename)

	http.save_uploaded_file(&uploaded_file, dest_path) or {
		http.cleanup_multipart_form(&form)
		return ctx.internal_error('Failed to save file: ${err}')
	}

	// Clean up temp files
	http.cleanup_multipart_form(&form)

	// Success response
	html := '<!DOCTYPE html>
<html>
<head>
	<title>Upload Successful</title>
	<style>
		body { font-family: Arial; max-width: 600px; margin: 50px auto; padding: 20px; }
		.success { background: #4caf50; color: white; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
		.details { background: #f9f9f9; padding: 20px; border-radius: 8px; }
		a { color: #0066cc; }
	</style>
</head>
<body>
	<div class="success">
		<h1>✅ Upload Successful!</h1>
	</div>

	<div class="details">
		<h2>File Details:</h2>
		<ul>
			<li><strong>Filename:</strong> ${uploaded_file.filename}</li>
			<li><strong>Size:</strong> ${uploaded_file.size} bytes</li>
			<li><strong>Type:</strong> ${uploaded_file.content_type}</li>
			<li><strong>Description:</strong> ${desc_text}</li>
			<li><strong>Saved to:</strong> ${dest_path}</li>
		</ul>
	</div>

	<p>
		<a href="/upload">Upload another file</a> |
		<a href="/">Back to home</a>
	</p>
</body>
</html>'

	return ctx.html(200, html)
}

// Download file
fn download_file(mut ctx http.Context) http.Response {
	filename := ctx.param('filename')
	file_path := os.join_path('./uploads', filename)

	// Check if file exists
	if !os.exists(file_path) {
		return ctx.not_found('File not found')
	}

	// Read file
	file_data := os.read_bytes(file_path) or {
		return ctx.internal_error('Failed to read file')
	}

	// Return file
	return ctx.html(200, file_data.bytestr())
		.header('Content-Type', 'application/octet-stream')
		.header('Content-Disposition', 'attachment; filename="${filename}"')
}

// API endpoint (rate limited)
fn api_data(mut ctx http.Context) http.Response {
	data := {
		'message': 'This endpoint is rate limited to 10 requests per minute'
		'compression': 'Responses are automatically gzip compressed'
		'timestamp': '${time.now()}'
	}

	return ctx.json_response(200, data)
}
