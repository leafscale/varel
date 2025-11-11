/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/cli/generate.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Code generation commands (scaffold, controller, model)

******************************************************************************/

module cli

import os
import time
import leafscale.veemarker as vm

// PostgreSQL reserved keywords that cannot be used as unquoted table names
// See: https://www.postgresql.org/docs/current/sql-keywords-appendix.html
const postgres_reserved_keywords = [
	'all', 'analyse', 'analyze', 'and', 'any', 'array', 'as', 'asc', 'asymmetric',
	'authorization', 'binary', 'both', 'case', 'cast', 'check', 'collate', 'collation',
	'column', 'concurrently', 'constraint', 'create', 'cross', 'current_catalog',
	'current_date', 'current_role', 'current_schema', 'current_time', 'current_timestamp',
	'current_user', 'default', 'deferrable', 'desc', 'distinct', 'do', 'else', 'end',
	'except', 'false', 'fetch', 'for', 'foreign', 'freeze', 'from', 'full', 'grant',
	'group', 'having', 'ilike', 'in', 'initially', 'inner', 'intersect', 'into', 'is',
	'isnull', 'join', 'lateral', 'leading', 'left', 'like', 'limit', 'localtime',
	'localtimestamp', 'natural', 'not', 'notnull', 'null', 'offset', 'on', 'only', 'or',
	'order', 'outer', 'overlaps', 'placing', 'primary', 'references', 'returning', 'right',
	'select', 'session_user', 'similar', 'some', 'symmetric', 'table', 'tablesample',
	'then', 'to', 'trailing', 'true', 'union', 'unique', 'user', 'using', 'variadic',
	'verbose', 'when', 'where', 'window', 'with'
]

// Common problematic table names that should be pluralized
const problematic_table_names = {
	'user': 'users',
	'group': 'groups',
	'order': 'orders',
	'table': 'tables',
	'column': 'columns',
	'constraint': 'constraints',
	'index': 'indexes',
	'key': 'keys',
	'primary': 'primaries',
	'foreign': 'foreigns',
	'references': 'references_table',
	'role': 'roles',
	'grant': 'grants'
}

// FieldDef represents a field definition from command line
struct FieldDef {
	name       string
	field_type string // string, int, f64, bool, text
	required   bool = true
	indexed    bool
}

// validate_resource_name checks if a resource name is a PostgreSQL reserved keyword
fn validate_resource_name(name string) ! {
	name_lower := name.to_lower()

	// Check if it's a reserved keyword
	if name_lower in cli.postgres_reserved_keywords {
		if suggested := cli.problematic_table_names[name_lower] {
			return error('❌ Error: "${name}" is a PostgreSQL reserved keyword and cannot be used as a table name.\n\n' +
				'Suggestion: Use "${suggested.title()}" instead.\n' +
				'Example: varel generate scaffold ${suggested.title()} ...\n\n' +
				'Why: PostgreSQL reserves "${name}" as a SQL keyword. Using it as a table name\n' +
				'requires quoting everywhere, which is error-prone and not recommended.\n\n' +
				'See: https://www.postgresql.org/docs/current/sql-keywords-appendix.html')
		}
		return error('❌ Error: "${name}" is a PostgreSQL reserved keyword and cannot be used as a table name.\n\n' +
			'Please choose a different name or add a suffix (e.g., "${name}_record").\n\n' +
			'See: https://www.postgresql.org/docs/current/sql-keywords-appendix.html')
	}
}

// cmd_generate_scaffold generates a full CRUD resource
pub fn cmd_generate_scaffold(args []string) ! {
	if args.len < 2 {
		eprintln('Error: Resource name and fields required')
		eprintln('Usage: varel generate scaffold <ResourceName> <field:type> [field:type...] [--prefix <prefix>]')
		eprintln('Example: varel generate scaffold Product name:string price:decimal description:text')
		eprintln('Example with prefix: varel generate scaffold User email:string --prefix /admin')
		return error('Missing arguments')
	}

	resource_name := args[0]

	// Validate resource name before proceeding
	validate_resource_name(resource_name)!

	// Parse flags and field arguments
	mut field_args := []string{}
	mut route_prefix := '' // Default: no prefix

	// Process args to extract fields and --prefix flag
	mut skip_next := false
	for i := 1; i < args.len; i++ {
		if skip_next {
			skip_next = false
			continue
		}

		arg := args[i]
		if arg == '--prefix' || arg == '--route-prefix' {
			// Next arg should be the prefix value
			if i + 1 < args.len {
				route_prefix = args[i + 1]
				// Ensure prefix starts with /
				if !route_prefix.starts_with('/') {
					route_prefix = '/' + route_prefix
				}
				// Skip next arg (the prefix value)
				skip_next = true
			} else {
				return error('--prefix flag requires a value')
			}
		} else {
			// It's a field definition
			field_args << arg
		}
	}

	// Parse field definitions
	fields := parse_fields(field_args)!

	// Generate resource names
	names := generate_resource_names(resource_name)

	// Get template directory
	template_dir := find_template_dir()!
	scaffold_dir := os.join_path(template_dir, 'scaffold')

	// Create VeeMarker data
	data := create_scaffold_data(names, fields, route_prefix)

	println('Generating scaffold for ${resource_name}...')
	println('')

	// Generate controller
	generate_file_from_template(
		scaffold_dir,
		'controllers/controller.v.vtpl',
		'controllers/${names.singular_lower}.v',
		data
	)!

	// Generate model
	generate_file_from_template(
		scaffold_dir,
		'models/model.v.vtpl',
		'models/${names.singular_lower}.v',
		data
	)!

	// Generate migration
	now := time.now()
	timestamp := '${now.year}${now.month:02d}${now.day:02d}${now.hour:02d}${now.minute:02d}${now.second:02d}'
	migration_up := 'db/migrations/${timestamp}_create_${names.singular_lower}.up.sql'
	migration_down := 'db/migrations/${timestamp}_create_${names.singular_lower}.down.sql'

	generate_file_from_template(
		scaffold_dir,
		'migrations/migration.up.sql.vtpl',
		migration_up,
		data
	)!
	generate_file_from_template(
		scaffold_dir,
		'migrations/migration.down.sql.vtpl',
		migration_down,
		data
	)!

	// Create views directory
	views_dir := 'views/${names.singular_lower}'
	if !os.exists(views_dir) {
		os.mkdir_all(views_dir)!
	}

	// Generate views
	generate_file_from_template(
		scaffold_dir,
		'views/index.vtpl',
		'${views_dir}/index.vtpl',
		data
	)!
	generate_file_from_template(
		scaffold_dir,
		'views/show.vtpl',
		'${views_dir}/show.vtpl',
		data
	)!
	generate_file_from_template(
		scaffold_dir,
		'views/new.vtpl',
		'${views_dir}/new.vtpl',
		data
	)!
	generate_file_from_template(
		scaffold_dir,
		'views/edit.vtpl',
		'${views_dir}/edit.vtpl',
		data
	)!

	// Generate test
	test_dir := 'tests/controllers'
	if !os.exists(test_dir) {
		os.mkdir_all(test_dir)!
	}
	generate_file_from_template(
		scaffold_dir,
		'tests/controller_test.v.vtpl',
		'${test_dir}/${names.singular_lower}_test.v',
		data
	)!

	println('')
	println('✓ Scaffold generated successfully!')
	println('')
	println('Next steps:')
	println('  1. Run migration: varel db migrate')
	println('  2. Add routes to main.v:')
	println('     mut ${names.singular_lower}_ctrl := controllers.new_${names.singular_lower}_controller(db)')
	println('     ${names.singular_lower}_ctrl.register_routes(mut app)!')
	println('  3. Run tests: v test tests/controllers/${names.singular_lower}_test.v')
	println('  4. Start server: v run main.v')
	println('')
}

// parse_fields parses field definitions from command line arguments
fn parse_fields(field_args []string) ![]FieldDef {
	mut fields := []FieldDef{}

	for arg in field_args {
		parts := arg.split(':')
		if parts.len != 2 {
			return error('Invalid field definition: ${arg}. Expected format: name:type')
		}

		field_name := parts[0]
		field_type := parts[1]

		// Validate field type
		valid_types := ['string', 'int', 'integer', 'f64', 'float', 'decimal', 'bool', 'boolean', 'text']
		if field_type !in valid_types {
			return error('Invalid field type: ${field_type}. Valid types: ${valid_types.join(', ')}')
		}

		// Normalize type
		mut normalized_type := field_type
		if field_type == 'integer' {
			normalized_type = 'int'
		} else if field_type in ['float', 'decimal'] {
			normalized_type = 'f64'
		} else if field_type == 'boolean' {
			normalized_type = 'bool'
		}

		fields << FieldDef{
			name: field_name
			field_type: normalized_type
		}
	}

	return fields
}

// ResourceNames holds all variations of the resource name
// NOTE: Varel uses names exactly as provided by the user (no pluralization)
// - If you provide "Product", you get: struct Product, table product, routes /product/*
// - If you provide "Products", you get: struct Products, table products, routes /products/*
// - Convention: Use singular names unless dealing with PostgreSQL reserved keywords
struct ResourceNames {
	singular       string // Exact name as provided (e.g., "Product" or "Products")
	singular_lower string // Lowercase version (e.g., "product" or "products")
	table_name     string // Table name (lowercase of input)
}

// generate_resource_names creates name variations from user input (no pluralization)
fn generate_resource_names(resource_name string) ResourceNames {
	resource_name_lower := resource_name.to_lower()

	return ResourceNames{
		singular: resource_name
		singular_lower: resource_name_lower
		table_name: resource_name_lower
	}
}

// create_scaffold_data creates VeeMarker data map for scaffolding
fn create_scaffold_data(names ResourceNames, fields []FieldDef, route_prefix string) map[string]vm.Any {
	mut data := map[string]vm.Any{}

	// Resource names (exact as user specified - no pluralization)
	data['RESOURCE_NAME'] = vm.Any(names.singular)
	data['RESOURCE_NAME_LOWER'] = vm.Any(names.singular_lower)
	data['TABLE_NAME'] = vm.Any(names.table_name)
	data['TIMESTAMP'] = vm.Any(time.now().format_rfc3339())

	// Route prefix (e.g., '/admin', or empty string)
	data['ROUTE_PREFIX'] = vm.Any(route_prefix)

	// Primary field (first string field or first field)
	mut primary_field := 'id'
	for field in fields {
		if field.field_type == 'string' {
			primary_field = field.name
			break
		}
	}
	data['PRIMARY_FIELD'] = vm.Any(primary_field)

	// Fields array
	mut field_list := []vm.Any{}
	for i, field in fields {
		mut field_map := map[string]vm.Any{}
		field_map['name'] = vm.Any(field.name)
		field_map['name_title'] = vm.Any(field.name.replace('_', ' ').title())
		field_map['type'] = vm.Any(field.field_type)
		field_map['v_type'] = vm.Any(get_v_type(field.field_type))
		field_map['sql_type'] = vm.Any(get_sql_type(field.field_type))
		field_map['required'] = vm.Any(field.required)
		field_map['indexed'] = vm.Any(field.indexed)
		field_map['comment'] = vm.Any('${field.name} field')
		field_map['description'] = vm.Any('')
		field_map['index'] = vm.Any(i)  // Add loop index for templates

		field_list << vm.Any(field_map)
	}
	data['FIELDS'] = vm.Any(field_list)
	data['FIELDS_SIZE'] = vm.Any(fields.len)  // Add size for calculations

	return data
}

// get_v_type returns V type for field type
fn get_v_type(field_type string) string {
	return match field_type {
		'int' { 'int' }
		'f64' { 'f64' }
		'bool' { 'bool' }
		'text' { 'string' }
		else { 'string' }
	}
}

// get_sql_type returns SQL type for field type
fn get_sql_type(field_type string) string {
	return match field_type {
		'int' { 'INTEGER' }
		'f64' { 'DECIMAL(10, 2)' }
		'bool' { 'BOOLEAN' }
		'text' { 'TEXT' }
		else { 'VARCHAR(255)' }
	}
}

// generate_file_from_template renders and writes a template file
fn generate_file_from_template(template_dir string, template_path string, output_path string, data map[string]vm.Any) ! {
	// Create engine
	mut engine := vm.new_engine(vm.EngineConfig{
		template_dir: template_dir
		dev_mode: true
	})

	// Render template
	full_template_path := os.join_path(template_dir, template_path)
	template_content := os.read_file(full_template_path)!
	rendered := engine.render_string(template_content, data)!

	// Ensure output directory exists
	output_dir := os.dir(output_path)
	if !os.exists(output_dir) {
		os.mkdir_all(output_dir)!
	}

	// Write file
	os.write_file(output_path, rendered)!

	println('  Created ${output_path}')
}

// find_template_dir finds the project templates directory
fn find_template_dir() !string {
	varel_exe := os.executable()
	varel_dir := os.dir(varel_exe)
	template_dir := os.join_path(varel_dir, 'project_templates')

	if os.exists(template_dir) {
		return template_dir
	}

	// Try source directory
	cwd := os.getwd()
	possible_paths := [
		os.join_path(varel_dir, '..', 'project_templates'),
		os.join_path(cwd, 'project_templates'),
		'/home/ctusa/repos/varel/project_templates', // Development path
	]

	for path in possible_paths {
		if os.exists(path) {
			return path
		}
	}

	return error('Project templates directory not found')
}

// cmd_generate_controller generates a standalone controller
pub fn cmd_generate_controller(args []string) ! {
	if args.len < 1 {
		return error('Controller name required')
	}

	controller_name := args[0]

	// Parse optional actions
	actions := if args.len > 1 {
		args[1..]
	} else {
		// Default CRUD actions
		['index', 'show', 'new', 'create', 'edit', 'update', 'destroy']
	}

	// Generate resource names
	names := generate_resource_names(controller_name)

	// Get template directory
	template_dir := find_template_dir()!
	scaffold_dir := os.join_path(template_dir, 'scaffold')

	println('Generating controller for ${controller_name}...')
	println('')

	// Create minimal data for controller template
	mut data := map[string]vm.Any{}
	data['RESOURCE_NAME'] = vm.Any(names.singular)
	data['RESOURCE_NAME_LOWER'] = vm.Any(names.singular_lower)
	data['TABLE_NAME'] = vm.Any(names.table_name)
	data['TIMESTAMP'] = vm.Any(time.now().format_rfc3339())

	// Add empty fields array (controller doesn't need field details)
	data['FIELDS'] = vm.Any([]vm.Any{})
	data['FIELDS_SIZE'] = vm.Any(0)
	data['PRIMARY_FIELD'] = vm.Any('name')

	// Add actions
	mut action_list := []vm.Any{}
	for action in actions {
		action_list << vm.Any(action)
	}
	data['ACTIONS'] = vm.Any(action_list)

	// Generate controller
	generate_file_from_template(
		scaffold_dir,
		'controllers/controller.v.vtpl',
		'controllers/${names.singular_lower}.v',
		data
	)!

	println('')
	println('✓ Controller generated successfully!')
	println('')
	println('Next steps:')
	println('  1. Add routes to main.v:')
	println('     mut ${names.singular_lower}_ctrl := controllers.new_${names.singular_lower}_controller(db)')
	println('     ${names.singular_lower}_ctrl.register_routes(mut app)!')
	println('  2. Implement controller methods in controllers/${names.singular_lower}.v')
	println('')
}

// cmd_generate_model generates a standalone model
pub fn cmd_generate_model(args []string) ! {
	if args.len < 2 {
		return error('Model name and fields required')
	}

	model_name := args[0]

	// Validate model name before proceeding
	validate_resource_name(model_name)!

	field_args := args[1..]

	// Parse field definitions
	fields := parse_fields(field_args)!

	// Generate resource names
	names := generate_resource_names(model_name)

	// Get template directory
	template_dir := find_template_dir()!
	scaffold_dir := os.join_path(template_dir, 'scaffold')

	println('Generating model for ${model_name}...')
	println('')

	// Create scaffold data (no route prefix for model-only generation)
	data := create_scaffold_data(names, fields, '')

	// Generate model
	generate_file_from_template(
		scaffold_dir,
		'models/model.v.vtpl',
		'models/${names.singular_lower}.v',
		data
	)!

	// Ask if user wants migration
	print('Generate migration? (Y/n) ')
	answer := os.input('')

	if answer.to_lower() != 'n' {
		// Generate migration
		now := time.now()
		timestamp := '${now.year}${now.month:02d}${now.day:02d}${now.hour:02d}${now.minute:02d}${now.second:02d}'
		migration_up := 'db/migrations/${timestamp}_create_${names.singular_lower}.up.sql'
		migration_down := 'db/migrations/${timestamp}_create_${names.singular_lower}.down.sql'

		generate_file_from_template(
			scaffold_dir,
			'migrations/migration.up.sql.vtpl',
			migration_up,
			data
		)!
		generate_file_from_template(
			scaffold_dir,
			'migrations/migration.down.sql.vtpl',
			migration_down,
			data
		)!
	}

	println('')
	println('✓ Model generated successfully!')
	println('')
	println('Next steps:')
	if answer.to_lower() != 'n' {
		println('  1. Run migration: varel db migrate')
		println('  2. Use model in your controllers')
	} else {
		println('  1. Create migration manually if needed: varel generate migration create_${names.singular_lower}')
		println('  2. Use model in your controllers')
	}
	println('')
}
