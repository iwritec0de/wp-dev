---
description: "Run PHPUnit, Jest, or wp-scripts test for the current WordPress project"
allowed-tools: ["Bash", "Read", "Glob"]
---

# /wp-test

Run the test suite for the current WordPress project. Auto-detects the test framework and runner.

## Skills

Load the `wp-testing` skill for PHPUnit patterns, WordPress test factories, and testing methodology.

## Usage

Parse the user's arguments:

- `php` or `phpunit` — Run PHPUnit tests
- `js` or `jest` — Run JavaScript tests (Jest or wp-scripts)
- `all` — Run both PHP and JS tests
- No arguments — Auto-detect and run whatever is configured

## Detection Logic

### PHPUnit
1. Check for `vendor/bin/phpunit`
2. Check for `phpunit.xml` or `phpunit.xml.dist`
3. If both exist, run: `vendor/bin/phpunit`
4. If only the binary exists, warn about missing config
5. If neither exists, suggest: `composer require --dev phpunit/phpunit`

### Jest / wp-scripts
1. Check for `node_modules/.bin/jest` or `node_modules/.bin/wp-scripts`
2. Check `package.json` for `test` script
3. Prefer `npx wp-scripts test-unit-js` for Gutenberg block projects (if `@wordpress/scripts` is a dependency)
4. Fall back to `npx jest` if jest is available
5. If neither exists, suggest: `npm install --save-dev @wordpress/scripts`

## Execution

Run the detected test command via Bash. Show the full output to the user.

### Common Options
- `--coverage` — Add code coverage flag (`--coverage` for PHPUnit, `--coverage` for Jest)
- `--filter <pattern>` — Filter tests by name (PHPUnit `--filter`, Jest pattern arg)

### Output
After tests complete, summarize:
- Total tests run
- Passed / Failed / Skipped counts
- If failures exist, show the failing test names and file locations

## Rules
- Never modify test files — this command is read-only + execute
- If tests fail, suggest fixes but don't auto-apply
- Always use project-local binaries (`vendor/bin/`, `node_modules/.bin/`) over global
