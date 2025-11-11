# Test Data Directory

This directory contains test fixtures and data files used by the test suite.

## Purpose

Following V language conventions, the `testdata/` directory is used for:
- Sample data files for testing
- Test fixtures that tests can read
- Mock data for integration tests
- Any files that tests need to access but aren't test code themselves

## V Convention

The V test framework automatically **ignores** the `testdata/` directory when scanning for tests to run. This means:
- You can put `.v` files here and they won't be compiled as tests
- Test files can read files from this directory
- It's the standard location for test fixtures in V projects

## Usage

From your test files, access files in this directory:

```v
import os

fn test_load_fixture() {
    fixture_path := os.join_path(@VMODROOT, 'tests', 'testdata', 'sample.json')
    content := os.read_file(fixture_path) or { panic(err) }
    // ... test with the fixture data
}
```

## Examples of What Goes Here

- JSON test data files
- Sample configuration files
- Mock templates
- Test databases (SQLite files)
- Sample images or uploads
- Any files your tests need to read

## What Doesn't Go Here

- Actual test code (`*_test.v` files) - Those go in `tests/`
- Testing utilities - Those go in `testing/` module
- Production code - That goes in framework modules
