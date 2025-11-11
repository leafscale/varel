/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/static/mime.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: MIME type detection based on file extension

******************************************************************************/

module staticfs

import os

// mime_types maps file extensions to MIME types
const mime_types = {
	// Text
	'.html': 'text/html; charset=utf-8'
	'.htm':  'text/html; charset=utf-8'
	'.css':  'text/css; charset=utf-8'
	'.js':   'application/javascript; charset=utf-8'
	'.mjs':  'application/javascript; charset=utf-8'
	'.json': 'application/json; charset=utf-8'
	'.xml':  'application/xml; charset=utf-8'
	'.txt':  'text/plain; charset=utf-8'
	'.csv':  'text/csv; charset=utf-8'
	'.md':   'text/markdown; charset=utf-8'

	// Images
	'.jpg':  'image/jpeg'
	'.jpeg': 'image/jpeg'
	'.png':  'image/png'
	'.gif':  'image/gif'
	'.svg':  'image/svg+xml'
	'.ico':  'image/x-icon'
	'.webp': 'image/webp'
	'.bmp':  'image/bmp'

	// Fonts
	'.woff':  'font/woff'
	'.woff2': 'font/woff2'
	'.ttf':   'font/ttf'
	'.otf':   'font/otf'
	'.eot':   'application/vnd.ms-fontobject'

	// Audio
	'.mp3':  'audio/mpeg'
	'.wav':  'audio/wav'
	'.ogg':  'audio/ogg'
	'.m4a':  'audio/mp4'
	'.flac': 'audio/flac'

	// Video
	'.mp4':  'video/mp4'
	'.webm': 'video/webm'
	'.ogv':  'video/ogg'
	'.avi':  'video/x-msvideo'
	'.mov':  'video/quicktime'

	// Documents
	'.pdf':  'application/pdf'
	'.zip':  'application/zip'
	'.tar':  'application/x-tar'
	'.gz':   'application/gzip'
	'.7z':   'application/x-7z-compressed'
	'.rar':  'application/vnd.rar'
	'.doc':  'application/msword'
	'.docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
	'.xls':  'application/vnd.ms-excel'
	'.xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
	'.ppt':  'application/vnd.ms-powerpoint'
	'.pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation'

	// Other
	'.wasm': 'application/wasm'
}

// detect_content_type returns the MIME type for a file based on its extension
pub fn detect_content_type(file_path string) string {
	ext := os.file_ext(file_path).to_lower()

	// Look up in mime_types map
	if mime_type := mime_types[ext] {
		return mime_type
	}

	// Default to octet-stream for unknown types
	return 'application/octet-stream'
}
