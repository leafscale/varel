/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/templates/renderer.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: VeeMarker template renderer integration

******************************************************************************/

module templates

import leafscale.veemarker as vm
import os

// Renderer wraps VeeMarker engine for template rendering
@[heap]
pub struct Renderer {
pub mut:
	engine vm.Engine
	config RendererConfig
}

// RendererConfig configures the template renderer
pub struct RendererConfig {
pub:
	template_dir string = 'views'           // Directory containing templates
	dev_mode     bool   = true              // Enable dev mode (no caching)
	layout       string = 'layouts/application.vtpl' // Default layout template
}

// new_renderer creates a new template renderer
pub fn new_renderer(config RendererConfig) !&Renderer {
	// Verify template directory exists
	if !os.exists(config.template_dir) {
		return error('Template directory not found: ${config.template_dir}')
	}

	// Create VeeMarker engine
	engine := vm.new_engine(vm.EngineConfig{
		template_dir: config.template_dir
		dev_mode: config.dev_mode
	})

	return &Renderer{
		engine: engine
		config: config
	}
}

// render renders a template file with data
pub fn (mut r Renderer) render(template_path string, data map[string]vm.Any) !string {
	// Ensure .vtpl extension
	mut path := template_path
	if !path.ends_with('.vtpl') {
		path += '.vtpl'
	}

	// Render template
	result := r.engine.render(path, data)!
	return result
}

// render_string renders a template string with data
pub fn (mut r Renderer) render_string(template string, data map[string]vm.Any) !string {
	result := r.engine.render_string(template, data)!
	return result
}

// render_with_layout renders a template wrapped in a layout
pub fn (mut r Renderer) render_with_layout(template_path string, data map[string]vm.Any) !string {
	// Render the content template first
	content := r.render(template_path, data)!

	// Add content to data for layout
	mut layout_data := data.clone()
	layout_data['content'] = vm.Any(content)

	// Render layout with content embedded
	result := r.render(r.config.layout, layout_data)!
	return result
}

// to_veemarker_data converts a string map to VeeMarker Any map
pub fn to_veemarker_data(data map[string]string) map[string]vm.Any {
	mut result := map[string]vm.Any{}
	for key, value in data {
		result[key] = vm.Any(value)
	}
	return result
}

// Helper functions for common data types

// string_to_any converts string to VeeMarker Any
pub fn string_to_any(val string) vm.Any {
	return vm.Any(val)
}

// int_to_any converts int to VeeMarker Any
pub fn int_to_any(val int) vm.Any {
	return vm.Any(val)
}

// bool_to_any converts bool to VeeMarker Any
pub fn bool_to_any(val bool) vm.Any {
	return vm.Any(val)
}

// map_to_any converts map to VeeMarker Any
pub fn map_to_any(val map[string]vm.Any) vm.Any {
	return vm.Any(val)
}

// list_to_any converts array to VeeMarker Any
pub fn list_to_any(val []vm.Any) vm.Any {
	return vm.Any(val)
}

// render_error_404 renders the 404 error page
pub fn (mut r Renderer) render_error_404(path string, message string) !string {
	// Find error template directory relative to framework
	error_template_dir := os.join_path(os.dir(@FILE), 'errors')

	mut error_engine := vm.new_engine(vm.EngineConfig{
		template_dir: error_template_dir
		dev_mode: r.config.dev_mode
	})

	mut data := map[string]vm.Any{}
	data['path'] = vm.Any(path)
	if message != '' {
		data['message'] = vm.Any(message)
	}

	template_content := os.read_file(os.join_path(error_template_dir, '404.vtpl'))!
	result := error_engine.render_string(template_content, data)!
	return result
}

// render_error_500 renders the 500 error page
pub fn (mut r Renderer) render_error_500(error_msg string, stack_trace string, request_path string) !string {
	// Find error template directory relative to framework
	error_template_dir := os.join_path(os.dir(@FILE), 'errors')

	mut error_engine := vm.new_engine(vm.EngineConfig{
		template_dir: error_template_dir
		dev_mode: r.config.dev_mode
	})

	mut data := map[string]vm.Any{}
	data['dev_mode'] = vm.Any(r.config.dev_mode)

	if error_msg != '' {
		data['message'] = vm.Any(error_msg)  // User-friendly message
		data['error'] = vm.Any(error_msg)    // Detailed error for dev mode
	}
	if stack_trace != '' {
		data['stack_trace'] = vm.Any(stack_trace)
	}
	if request_path != '' {
		data['request_path'] = vm.Any(request_path)
	}

	template_content := os.read_file(os.join_path(error_template_dir, '500.vtpl'))!
	result := error_engine.render_string(template_content, data)!
	return result
}
