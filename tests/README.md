# Varel Framework Tests

This directory contains **test files for the Varel framework itself**.

## Purpose

These are the actual test files that validate Varel's functionality. Following V language conventions, test files:
- Have a `_test.v` suffix
- Contain test functions with a `test_` prefix
- Use `module main` for external testing

## Test Files

- **`integration_test.v`** - Basic integration tests for the App framework
  - Tests app creation, middleware registration, route registration
  - Smoke tests to verify compilation and structure

- **`controller_test.v`** - Example controller tests using TestApp
  - Demonstrates testing HTTP routes
  - Shows assertion usage with testing module

- **`fixtures_test.v`** - Tests for the fixture helpers
  - Validates unique email/string generators
  - Tests fixture builders

## Manual Tests

The `manual/` subdirectory contains manual test files for development and debugging:
- `test_auth_simple.v` - Simple authentication test
- `test_auth.v` - Authentication system test
- `test_import.v` - Import verification
- `test_varel_import.v` - Varel import test

These are not run automatically by `v test .` and are for manual testing during development.

## Running Tests

```bash
# Run all tests in this directory
v test tests/

# Run specific test file
v test tests/integration_test.v

# Run tests with stats
v -stats test tests/

# Run all framework tests from root
v test .
```

## V Convention

This follows the standard V testing pattern:
- **`tests/`** directory = Actual test files (`*_test.v`)
- **`testing/`** directory = Testing utilities module (imported by test files)
- **`tests/testdata/`** directory = Test fixtures and data (V test framework ignores this)

## Using Testing Utilities

Test files import the Varel testing module:

```v
import leafscale.varel.testing

fn test_response_assertions() {
    resp := testing.TestResponse{
        status: 200
        body: 'Hello, World!'
    }

    resp.assert_ok()
    resp.assert_body_contains('Hello')
}
```

See `testing/README.md` for available testing utilities.
