module staticfs

// Test: Detect HTML MIME type
fn test_detect_html() {
	assert detect_content_type('index.html') == 'text/html; charset=utf-8'
	assert detect_content_type('page.htm') == 'text/html; charset=utf-8'
	assert detect_content_type('/path/to/file.html') == 'text/html; charset=utf-8'
}

// Test: Detect CSS MIME type
fn test_detect_css() {
	assert detect_content_type('style.css') == 'text/css; charset=utf-8'
	assert detect_content_type('/assets/main.css') == 'text/css; charset=utf-8'
}

// Test: Detect JavaScript MIME type
fn test_detect_javascript() {
	assert detect_content_type('app.js') == 'application/javascript; charset=utf-8'
	assert detect_content_type('module.mjs') == 'application/javascript; charset=utf-8'
}

// Test: Detect JSON MIME type
fn test_detect_json() {
	assert detect_content_type('data.json') == 'application/json; charset=utf-8'
}

// Test: Detect image MIME types
fn test_detect_images() {
	assert detect_content_type('photo.jpg') == 'image/jpeg'
	assert detect_content_type('photo.jpeg') == 'image/jpeg'
	assert detect_content_type('logo.png') == 'image/png'
	assert detect_content_type('icon.gif') == 'image/gif'
	assert detect_content_type('vector.svg') == 'image/svg+xml'
	assert detect_content_type('favicon.ico') == 'image/x-icon'
	assert detect_content_type('image.webp') == 'image/webp'
	assert detect_content_type('bitmap.bmp') == 'image/bmp'
}

// Test: Detect font MIME types
fn test_detect_fonts() {
	assert detect_content_type('font.woff') == 'font/woff'
	assert detect_content_type('font.woff2') == 'font/woff2'
	assert detect_content_type('font.ttf') == 'font/ttf'
	assert detect_content_type('font.otf') == 'font/otf'
	assert detect_content_type('font.eot') == 'application/vnd.ms-fontobject'
}

// Test: Detect audio MIME types
fn test_detect_audio() {
	assert detect_content_type('song.mp3') == 'audio/mpeg'
	assert detect_content_type('sound.wav') == 'audio/wav'
	assert detect_content_type('music.ogg') == 'audio/ogg'
	assert detect_content_type('audio.m4a') == 'audio/mp4'
	assert detect_content_type('lossless.flac') == 'audio/flac'
}

// Test: Detect video MIME types
fn test_detect_video() {
	assert detect_content_type('movie.mp4') == 'video/mp4'
	assert detect_content_type('clip.webm') == 'video/webm'
	assert detect_content_type('video.ogv') == 'video/ogg'
	assert detect_content_type('file.avi') == 'video/x-msvideo'
	assert detect_content_type('quicktime.mov') == 'video/quicktime'
}

// Test: Detect document MIME types
fn test_detect_documents() {
	assert detect_content_type('document.pdf') == 'application/pdf'
	assert detect_content_type('archive.zip') == 'application/zip'
	assert detect_content_type('backup.tar') == 'application/x-tar'
	assert detect_content_type('compressed.gz') == 'application/gzip'
	assert detect_content_type('file.7z') == 'application/x-7z-compressed'
	assert detect_content_type('archive.rar') == 'application/vnd.rar'
}

// Test: Detect Office document MIME types
fn test_detect_office_documents() {
	assert detect_content_type('report.doc') == 'application/msword'
	assert detect_content_type('report.docx') == 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
	assert detect_content_type('spreadsheet.xls') == 'application/vnd.ms-excel'
	assert detect_content_type('spreadsheet.xlsx') == 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
	assert detect_content_type('presentation.ppt') == 'application/vnd.ms-powerpoint'
	assert detect_content_type('presentation.pptx') == 'application/vnd.openxmlformats-officedocument.presentationml.presentation'
}

// Test: Detect text MIME types
fn test_detect_text() {
	assert detect_content_type('file.txt') == 'text/plain; charset=utf-8'
	assert detect_content_type('data.csv') == 'text/csv; charset=utf-8'
	assert detect_content_type('README.md') == 'text/markdown; charset=utf-8'
	assert detect_content_type('data.xml') == 'application/xml; charset=utf-8'
}

// Test: Detect other MIME types
fn test_detect_other() {
	assert detect_content_type('module.wasm') == 'application/wasm'
}

// Test: Unknown extension returns octet-stream
fn test_detect_unknown() {
	assert detect_content_type('file.unknown') == 'application/octet-stream'
	assert detect_content_type('file.xyz') == 'application/octet-stream'
	assert detect_content_type('noextension') == 'application/octet-stream'
}

// Test: Case insensitive extension
fn test_detect_case_insensitive() {
	assert detect_content_type('FILE.HTML') == 'text/html; charset=utf-8'
	assert detect_content_type('IMAGE.PNG') == 'image/png'
	assert detect_content_type('STYLE.CSS') == 'text/css; charset=utf-8'
	assert detect_content_type('Script.JS') == 'application/javascript; charset=utf-8'
}

// Test: Full path with extension
fn test_detect_full_path() {
	assert detect_content_type('/var/www/public/assets/style.css') == 'text/css; charset=utf-8'
	assert detect_content_type('/home/user/images/photo.jpg') == 'image/jpeg'
	assert detect_content_type('C:\\Users\\user\\Documents\\file.pdf') == 'application/pdf'
}

// Test: Multiple dots in filename
fn test_detect_multiple_dots() {
	assert detect_content_type('file.min.js') == 'application/javascript; charset=utf-8'
	assert detect_content_type('style.min.css') == 'text/css; charset=utf-8'
	assert detect_content_type('archive.tar.gz') == 'application/gzip'
	assert detect_content_type('backup.2024.zip') == 'application/zip'
}

// Test: Empty filename
fn test_detect_empty_filename() {
	result := detect_content_type('')
	assert result == 'application/octet-stream'
}

// Test: Just extension (no filename) - treated as hidden files
fn test_detect_just_extension() {
	// Files starting with dot and no name are hidden files, not extensions
	assert detect_content_type('.html') == 'application/octet-stream'
	assert detect_content_type('.css') == 'application/octet-stream'
	assert detect_content_type('.js') == 'application/octet-stream'
}

// Test: Hidden files (starting with dot)
fn test_detect_hidden_files() {
	assert detect_content_type('.gitignore') == 'application/octet-stream'
	assert detect_content_type('.env') == 'application/octet-stream'
	assert detect_content_type('.config.json') == 'application/json; charset=utf-8'
}

// Test: Common web assets
fn test_detect_common_web_assets() {
	// Common CSS files
	assert detect_content_type('bootstrap.css') == 'text/css; charset=utf-8'
	assert detect_content_type('tailwind.css') == 'text/css; charset=utf-8'

	// Common JS files
	assert detect_content_type('jquery.js') == 'application/javascript; charset=utf-8'
	assert detect_content_type('vue.js') == 'application/javascript; charset=utf-8'
	assert detect_content_type('react.js') == 'application/javascript; charset=utf-8'

	// Common fonts
	assert detect_content_type('roboto.woff2') == 'font/woff2'
	assert detect_content_type('opensans.ttf') == 'font/ttf'

	// Common images
	assert detect_content_type('logo.svg') == 'image/svg+xml'
	assert detect_content_type('hero.webp') == 'image/webp'
}

// Test: All text types have charset=utf-8
fn test_text_types_have_charset() {
	text_files := ['file.html', 'file.css', 'file.js', 'file.json', 'file.txt', 'file.csv', 'file.md']

	for file in text_files {
		mime := detect_content_type(file)
		assert mime.contains('charset=utf-8'), 'Expected ${file} to have charset=utf-8, got ${mime}'
	}
}

// Test: Binary types don't have charset
fn test_binary_types_no_charset() {
	binary_files := ['file.jpg', 'file.png', 'file.gif', 'file.mp3', 'file.mp4', 'file.pdf', 'file.zip']

	for file in binary_files {
		mime := detect_content_type(file)
		assert !mime.contains('charset'), 'Expected ${file} not to have charset, got ${mime}'
	}
}
