/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/radix_tree.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Radix tree implementation for high-performance routing with
             O(k) complexity where k = path depth

******************************************************************************/

module router

// RadixTree is a radix tree for storing and matching routes
pub struct RadixTree {
pub mut:
	root     &RadixNode   // Root node of the tree
	handlers []HandlerFunc // Handler function registry
}

// new_radix_tree creates a new empty radix tree
pub fn new_radix_tree() &RadixTree {
	return &RadixTree{
		root: new_radix_node('', .static)
		handlers: []
	}
}

// insert adds a route to the radix tree
pub fn (mut tree RadixTree) insert(path string, handler HandlerFunc) ! {
	// Validate path
	validate_path(path)!

	// Normalize path
	normalized := normalize_path(path)

	// Register handler and get ID
	handler_id := tree.handlers.len
	tree.handlers << handler

	// Insert into tree
	tree.insert_node(normalized, handler_id)!
}

// insert_node recursively inserts a path into the tree starting from root
fn (mut tree RadixTree) insert_node(path string, handler_id int) ! {
	// Special case: root path
	if path == '/' {
		if tree.root.handler_id != -1 {
			return error('route already exists: ${path}')
		}
		tree.root.handler_id = handler_id
		tree.root.path = '/'
		return
	}

	mut current := tree.root
	mut remaining_path := path

	// Start from root and walk down the tree
	for {
		// Find the longest matching child
		mut child_idx := -1
		mut longest_prefix_len := 0

		for i, child in current.children {
			prefix_len := child.find_longest_common_prefix(remaining_path)
			if prefix_len > longest_prefix_len {
				longest_prefix_len = prefix_len
				child_idx = i
			}
		}

		// No matching child found - add new child
		if child_idx == -1 {
			new_node := tree.create_node_from_path(remaining_path, handler_id)!
			current.add_child(new_node)
			current.increment_priority()
			return
		}

		// Found a matching child
		mut child := current.children[child_idx]
		prefix_len := longest_prefix_len

		// Check if we need to split the child node
		if prefix_len < child.path.len {
			// Split the child node
			child.split_at(prefix_len)
		}

		// Move to the child node
		current = child
		remaining_path = remaining_path[prefix_len..]

		// If no remaining path, this node is our target
		if remaining_path.len == 0 {
			if current.handler_id != -1 {
				return error('route already exists: ${path}')
			}
			current.handler_id = handler_id
			return
		}
	}
}

// create_node_from_path creates a chain of nodes from a path
fn (mut tree RadixTree) create_node_from_path(path string, handler_id int) !&RadixNode {
	if path.len == 0 {
		return error('cannot create node from empty path')
	}

	// Parse the path to determine node types
	mut current_path := path
	mut root_node := &RadixNode(unsafe { nil })
	mut current_node := &RadixNode(unsafe { nil })

	// Process path character by character
	mut i := 0
	for i < current_path.len {
		c := current_path[i]

		match c {
			`:` {
				// Parameter node
				// Find end of parameter name (next / or end of string)
				mut param_end := i + 1
				for param_end < current_path.len && current_path[param_end] != `/` {
					param_end++
				}

				param_name := current_path[i + 1..param_end]
				mut node := &RadixNode{
					path: current_path[i..param_end]
					node_type: .param
					children: []
					indices: ''
					handler_id: -1
					priority: 0
					param_name: param_name
				}

				if root_node == unsafe { nil } {
					root_node = node
					current_node = node
				} else {
					current_node.add_child(node)
					current_node = node
				}

				i = param_end
			}
			`*` {
				// Catch-all node (must be last)
				param_name := current_path[i + 1..]
				node := &RadixNode{
					path: current_path[i..]
					node_type: .catchall
					children: []
					indices: ''
					handler_id: handler_id // Catch-all is always a leaf
					priority: 0
					param_name: param_name
				}

				if root_node == unsafe { nil } {
					return node
				} else {
					current_node.add_child(node)
					return root_node
				}
			}
			else {
				// Static node - collect until we hit : or * or end
				mut static_end := i
				for static_end < current_path.len && current_path[static_end] != `:`
					&& current_path[static_end] != `*` {
					static_end++
				}

				mut node := &RadixNode{
					path: current_path[i..static_end]
					node_type: .static
					children: []
					indices: ''
					handler_id: if static_end == current_path.len { handler_id } else { -1 }
					priority: 0
					param_name: ''
				}

				if root_node == unsafe { nil } {
					root_node = node
					current_node = node
				} else {
					current_node.add_child(node)
					current_node = node
				}

				i = static_end
			}
		}
	}

	// Set handler on the last node
	if current_node != unsafe { nil } && current_node.handler_id == -1 {
		current_node.handler_id = handler_id
	}

	return root_node
}

// lookup searches for a route match in the tree
pub fn (tree &RadixTree) lookup(path string) RouteMatch {
	normalized := normalize_path(path)

	mut params := map[string]string{}
	handler_id := tree.lookup_node(tree.root, normalized, mut params)

	return RouteMatch{
		handler_id: handler_id
		params: params
		matched: handler_id != -1
	}
}

// lookup_node recursively searches for a route match
fn (tree &RadixTree) lookup_node(node &RadixNode, path string, mut params map[string]string) int {
	// If we've consumed the entire path, check if this node has a handler
	if path.len == 0 || path == '/' {
		return node.handler_id
	}

	// Try to match children - static first, then params, then catchall
	// This ensures proper priority: static > param > catchall

	// 1. Try static children first
	for child in node.children {
		if child.node_type == .static {
			if path.starts_with(child.path) {
				remaining := path[child.path.len..]
				result := tree.lookup_node(child, remaining, mut params)
				if result != -1 {
					return result
				}
			}
		}
	}

	// 2. Try parameter children
	for child in node.children {
		if child.node_type == .param {
			// Parameter match - extract parameter value until next /
			mut param_end := 0
			for param_end < path.len && path[param_end] != `/` {
				param_end++
			}

			if param_end > 0 {
				param_value := path[..param_end]
				params[child.param_name] = param_value

				remaining := path[param_end..]
				result := tree.lookup_node(child, remaining, mut params)
				if result != -1 {
					return result
				}

				// Backtrack - remove the parameter if match failed
				params.delete(child.param_name)
			}
		}
	}

	// 3. Try catchall children last
	for child in node.children {
		if child.node_type == .catchall {
			// Catch-all match - consume rest of path
			params[child.param_name] = path
			return child.handler_id
		}
	}

	return -1
}
