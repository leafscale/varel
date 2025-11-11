# Testing Module

This directory contains the **Varel testing utilities module** (`leafscale.varel.testing`).

## Purpose

This is a V module that provides testing helpers, assertions, and utilities for testing Varel applications and the Varel framework itself.

Following the V language convention (similar to V's own `cmd/tools/modules/testing/`), this module provides reusable testing infrastructure.

## Module Contents

- **`types.v`** - Test types and structures (TestResponse, TestApp)
- **`assertions.v`** - Assertion helpers for HTTP responses
  - `assert_ok()`, `assert_created()`, `assert_not_found()`, etc.
  - `assert_redirects_to()`, `assert_contains()`, etc.
- **`fixtures.v`** - Test fixture helpers
  - `unique_email()`, `unique_string()`, `random_string()`
  - Fixture builders for common test data
- **`test_app.v.disabled`** - HTTP test client (future feature)
- **`auth_helpers.v.disabled`** - Authentication test helpers (future feature)

## Usage

Import this module in your test files:

```v
import leafscale.varel.testing

fn test_example() {
    // Use testing utilities
    email := testing.unique_email()
    assert email.contains('@example.com')
}
```

## Examples

See the `tests/` directory for examples of using this module:
- `tests/fixtures_test.v` - Examples of fixture helpers
- `tests/controller_test.v` - Examples of TestApp usage

## V Convention

This follows the standard V testing pattern:
- **`testing/`** directory = Testing utilities module (reusable code)
- **`tests/`** directory = Actual test files (`*_test.v` files)

This is the same pattern used in the V compiler itself (`cmd/tools/modules/testing/`).
