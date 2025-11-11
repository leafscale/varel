/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/templates/renderer_test.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Tests for VeeMarker template renderer

******************************************************************************/

module templates

import os
import leafscale.veemarker as vm

// Test template rendering with basic variable interpolation
fn test_render_basic_template() {
	// Create temporary test directory
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	// Create a simple template
	template_content := '<h1>Hello \${name}!</h1>'
	template_file := os.join_path(test_dir, 'test.vtpl')
	os.write_file(template_file, template_content)!

	// Create renderer
	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Render template
	mut data := map[string]vm.Any{}
	data['name'] = vm.Any('World')

	result := renderer.render('test.vtpl', data)!

	assert result.contains('Hello World!')
}

// Test template rendering with conditionals
fn test_render_with_conditionals() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	// Template with conditional
	template_content := '<#if show_message>Message: \${message}</#if>'
	template_file := os.join_path(test_dir, 'conditional.vtpl')
	os.write_file(template_file, template_content)!

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Test with condition true
	mut data := map[string]vm.Any{}
	data['show_message'] = vm.Any(true)
	data['message'] = vm.Any('Hello')

	result := renderer.render('conditional.vtpl', data)!
	assert result.contains('Message: Hello')

	// Test with condition false
	data['show_message'] = vm.Any(false)
	result2 := renderer.render('conditional.vtpl', data)!
	assert !result2.contains('Message:')
}

// Test template rendering with layout
fn test_render_with_layout() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	// Create layout template
	layout_content := '<html><body>\${content}</body></html>'
	layout_file := os.join_path(test_dir, 'layout.vtpl')
	os.write_file(layout_file, layout_content)!

	// Create content template
	content_template := '<h1>Page Content</h1>'
	content_file := os.join_path(test_dir, 'page.vtpl')
	os.write_file(content_file, content_template)!

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
		layout: 'layout.vtpl'
	})!

	// Render with layout
	data := map[string]vm.Any{}
	result := renderer.render_with_layout('page.vtpl', data)!

	assert result.contains('<html>')
	assert result.contains('<h1>Page Content</h1>')
	assert result.contains('</html>')
}

// Test render_string method
fn test_render_string() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Render inline template string
	template_str := 'Hello \${name}!'
	mut data := map[string]vm.Any{}
	data['name'] = vm.Any('Varel')

	result := renderer.render_string(template_str, data)!
	assert result == 'Hello Varel!'
}

// Test error handling for missing template
fn test_missing_template_error() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Try to render non-existent template
	data := map[string]vm.Any{}
	result := renderer.render('nonexistent.vtpl', data) or {
		// Expected error
		assert err.msg().contains('nonexistent') || err.msg().contains('not found') || err.msg().len > 0
		return
	}

	// Should not reach here
	assert false, 'Expected error for missing template'
}

// Test automatic .vtpl extension addition
fn test_auto_vtpl_extension() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	// Create template
	template_content := 'Test content'
	template_file := os.join_path(test_dir, 'test.vtpl')
	os.write_file(template_file, template_content)!

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Render without .vtpl extension - should auto-add it
	data := map[string]vm.Any{}
	result := renderer.render('test', data)!
	assert result == 'Test content'
}

// Test helper functions
fn test_string_to_any() {
	val := string_to_any('test')
	assert val == vm.Any('test')
}

fn test_int_to_any() {
	val := int_to_any(42)
	assert val == vm.Any(42)
}

fn test_bool_to_any() {
	val := bool_to_any(true)
	assert val == vm.Any(true)
}

// Test to_veemarker_data conversion
fn test_to_veemarker_data() {
	input := {
		'key1': 'value1'
		'key2': 'value2'
	}

	result := to_veemarker_data(input)

	assert result['key1'] == vm.Any('value1')
	assert result['key2'] == vm.Any('value2')
	assert result.len == 2
}

// Test error templates
fn test_render_error_404() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Render 404 error page
	result := renderer.render_error_404('/missing/page', 'Page not found')!

	assert result.contains('404')
	assert result.contains('Page Not Found')
	assert result.contains('/missing/page')
}

fn test_render_error_500() {
	test_dir := os.join_path(os.temp_dir(), 'varel_template_test_${os.getpid()}')
	os.mkdir_all(test_dir)!
	defer {
		os.rmdir_all(test_dir) or {}
	}

	mut renderer := new_renderer(RendererConfig{
		template_dir: test_dir
		dev_mode: true
	})!

	// Render 500 error page
	result := renderer.render_error_500('Internal error occurred', 'Stack trace here', '/api/data')!

	assert result.contains('500') || result.contains('Internal Server Error')
	assert result.contains('Internal error occurred')
}

// Test renderer creation with invalid directory
fn test_invalid_template_directory() {
	result := new_renderer(RendererConfig{
		template_dir: '/nonexistent/directory'
		dev_mode: true
	}) or {
		// Expected error
		assert err.msg().contains('not found') || err.msg().contains('nonexistent')
		return
	}

	// Should not reach here
	assert false, 'Expected error for invalid template directory'
}
