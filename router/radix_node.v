/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/radix_node.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Radix tree node structure and operations for efficient routing

******************************************************************************/

module router

// RadixNode represents a node in the radix tree
pub struct RadixNode {
pub mut:
	path       string        // Path segment for this node
	node_type  NodeType      // Type of node (static, param, catchall)
	children   []&RadixNode  // Child nodes
	indices    string        // First character of each child's path (for fast lookup)
	handler_id int           // Handler ID if this is a leaf (-1 if not a leaf)
	priority   u32           // Priority for child ordering (higher = checked first)
	param_name string        // Parameter name for param nodes (e.g., "id" for /:id)
}

// new_radix_node creates a new radix tree node
pub fn new_radix_node(path string, node_type NodeType) &RadixNode {
	return &RadixNode{
		path: path
		node_type: node_type
		children: []
		indices: ''
		handler_id: -1
		priority: 0
		param_name: ''
	}
}

// increment_priority increases the priority of this node
pub fn (mut node RadixNode) increment_priority() {
	node.priority++
}

// add_child adds a child node and updates indices
pub fn (mut node RadixNode) add_child(child &RadixNode) {
	node.children << child
	if child.path.len > 0 {
		node.indices += child.path[0].ascii_str()
	}
}

// get_child_index returns the index of the child that matches the first character
// Returns -1 if no child matches
pub fn (node &RadixNode) get_child_index(c u8) int {
	for i := 0; i < node.indices.len; i++ {
		if node.indices[i] == c {
			return i
		}
	}
	return -1
}

// insert_child inserts a child at the specified position, maintaining priority order
pub fn (mut node RadixNode) insert_child(pos int, child &RadixNode) {
	node.children.insert(pos, child)
	if child.path.len > 0 {
		first_char := child.path[0].ascii_str()
		node.indices = node.indices[..pos] + first_char + node.indices[pos..]
	}
}

// sort_children sorts children by priority (highest first)
pub fn (mut node RadixNode) sort_children() {
	// Bubble sort by priority (children arrays are typically small)
	for i := 0; i < node.children.len; i++ {
		for j := i + 1; j < node.children.len; j++ {
			if node.children[j].priority > node.children[i].priority {
				// Swap children
				temp := node.children[i]
				node.children[i] = node.children[j]
				node.children[j] = temp

				// Swap indices
				temp_idx := node.indices[i]
				mut indices_arr := node.indices.bytes()
				indices_arr[i] = node.indices[j]
				indices_arr[j] = temp_idx
				node.indices = indices_arr.bytestr()
			}
		}
	}
}

// split_at splits this node at the given position
// Returns a new node containing the suffix after the split point
pub fn (mut node RadixNode) split_at(pos int) &RadixNode {
	// Create new node with the suffix
	new_node := &RadixNode{
		path: node.path[pos..]
		node_type: node.node_type
		children: node.children
		indices: node.indices
		handler_id: node.handler_id
		priority: node.priority
		param_name: node.param_name
	}

	// Update this node to only contain the prefix
	node.path = node.path[..pos]
	node.children = []
	node.indices = ''
	node.handler_id = -1
	node.param_name = ''

	// Add the new node as a child
	node.add_child(new_node)

	return new_node
}

// find_longest_common_prefix finds the length of the longest common prefix
// between this node's path and the given path
pub fn (node &RadixNode) find_longest_common_prefix(path string) int {
	mut max_len := 0
	min_len := if node.path.len < path.len { node.path.len } else { path.len }

	for i := 0; i < min_len; i++ {
		if node.path[i] != path[i] {
			break
		}
		max_len = i + 1
	}

	return max_len
}
