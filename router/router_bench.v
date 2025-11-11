/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/router/router_bench.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Performance benchmarks for Varel routing system

******************************************************************************/

module router

import benchmark
import http

// Benchmark handler
fn bench_handler(mut ctx http.Context) http.Response {
	mut resp := http.new_response()
	resp.status_code = 200
	return resp.text('ok')
}

// Benchmark static route lookup
fn bench_static_routes() {
	mut tree := new_radix_tree()

	// Register routes
	tree.insert('/', bench_handler) or { panic(err) }
	tree.insert('/posts', bench_handler) or { panic(err) }
	tree.insert('/users', bench_handler) or { panic(err) }
	tree.insert('/about', bench_handler) or { panic(err) }
	tree.insert('/contact', bench_handler) or { panic(err) }

	mut bmark := benchmark.new_benchmark()
	bmark.set_total_expected_steps(100000)

	for _ in 0 .. 100000 {
		_ := tree.lookup('/posts')
	}

	bmark.stop()
	ms := bmark.total_duration() / 1000000 // Convert ns to ms
	println('Static routes (100k lookups): ${ms}ms')
}

// Benchmark parameter route lookup
fn bench_param_routes() {
	mut tree := new_radix_tree()

	tree.insert('/posts/:id', bench_handler) or { panic(err) }
	tree.insert('/users/:user_id/posts/:post_id', bench_handler) or { panic(err) }

	mut bmark := benchmark.new_benchmark()
	bmark.set_total_expected_steps(100000)

	for _ in 0 .. 100000 {
		_ := tree.lookup('/posts/123')
	}

	bmark.stop()
	ms := bmark.total_duration() / 1000000 // Convert ns to ms
	println('Parameter routes (100k lookups): ${ms}ms')
}

// Benchmark many routes
fn bench_many_routes() {
	mut tree := new_radix_tree()

	// Register 1000 routes
	for i in 0 .. 1000 {
		tree.insert('/route${i}', bench_handler) or { panic(err) }
	}

	mut bmark := benchmark.new_benchmark()
	bmark.set_total_expected_steps(10000)

	for _ in 0 .. 10000 {
		_ := tree.lookup('/route500')
	}

	bmark.stop()
	ms := bmark.total_duration() / 1000000 // Convert ns to ms
	println('Many routes (1000 routes, 10k lookups): ${ms}ms')
}

// Run all benchmarks
pub fn run_benchmarks() {
	println('=== Varel Router Benchmarks ===\n')
	bench_static_routes()
	bench_param_routes()
	bench_many_routes()
	println('\nBenchmarks complete!')
}
