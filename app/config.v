/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/app/config.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Configuration management with TOML support

******************************************************************************/

module app

import os
import time
import toml

// Config holds all application configuration
pub struct Config {
pub mut:
	app    AppConfig
	server ServerConfig
	logging LoggingConfig
	static StaticConfig
}

pub struct AppConfig {
pub mut:
	name string = 'Varel App'
	env  string = 'development' // development, production, test
}

pub struct ServerConfig {
pub mut:
	addr               string = ':8080'
	read_timeout_secs  int = 30 // Timeout in seconds (TOML-compatible)
	write_timeout_secs int = 30 // Timeout in seconds (TOML-compatible)
	max_read           int = 5_000_000  // Max request size (5MB default, for file uploads)
	max_write          int = 16_384     // Max response size (16KB default)
}

// Helper methods for time.Duration conversion
pub fn (sc ServerConfig) read_timeout() time.Duration {
	return sc.read_timeout_secs * time.second
}

pub fn (sc ServerConfig) write_timeout() time.Duration {
	return sc.write_timeout_secs * time.second
}

pub struct LoggingConfig {
pub mut:
	level  string = 'info'  // debug, info, warn, error
	format string = 'dev'   // dev, json
}

pub struct StaticConfig {
pub mut:
	enabled      bool = true
	path         string = '/assets'
	root         string = './public'
	max_age      int = 3600
	enable_etag  bool = true
	enable_index bool = true
}

// default_config returns default configuration
pub fn default_config() Config {
	return Config{
		app: AppConfig{}
		server: ServerConfig{}
		logging: LoggingConfig{}
		static: StaticConfig{}
	}
}

// load_config loads configuration from a TOML file
pub fn load_config(path string) !Config {
	// Check if file exists
	if !os.exists(path) {
		return error('Config file not found: ${path}')
	}

	// Read TOML file
	toml_content := os.read_file(path)!

	// Decode TOML into Config struct
	mut config := toml.decode[Config](toml_content)!

	// Apply environment variable overrides (env vars take precedence)
	apply_env_overrides(mut config)

	return config
}

// apply_env_overrides applies environment variable overrides
fn apply_env_overrides(mut config Config) {
	// Server address
	addr := os.getenv('VAREL_ADDR')
	if addr != '' {
		config.server.addr = addr
	}

	// Environment
	env := os.getenv('VAREL_ENV')
	if env != '' {
		config.app.env = env
	}

	// Log level
	level := os.getenv('VAREL_LOG_LEVEL')
	if level != '' {
		config.logging.level = level
	}
}
