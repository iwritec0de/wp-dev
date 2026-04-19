# Changelog

## [1.4.0] - 2026-04-03
### Added
- `wp-testing` skill — PHPUnit + WordPress test suite patterns (plugin testing, REST API, WooCommerce, mocking, anti-patterns)
  - `reference/phpunit-wordpress.md` — bootstrap setup, factory methods, REST endpoint testing, hook testing, HTTP mocking, wp-env
- `wp-debugging` skill — systematic WordPress debugging (WSOD, plugin conflicts, REST API errors, WooCommerce, WP_DEBUG, Query Monitor, WP-CLI)
- `verification` skill — evidence-based completion gate (phpunit, phpcs, php -l, wp eval, cache clearing)
- Added explicit skill loads to all 7 commands

## [1.3.0] - 2026-03-31
### Added
- `/wp-test` command — run PHPUnit, Jest, or wp-scripts tests
- `wordpress-i18n` skill — comprehensive internationalization and localization guide (text domain, POT/PO/MO, JS translations, RTL, translator comments, common mistakes)
- AJAX handler patterns in wordpress-patterns skill (admin + public endpoints, security checklist)
- Child theme section in wp-theme-developer agent (structure, enqueuing, theme.json inheritance)
- WP-CLI section in wordpress-engineer skill (custom commands, development commands)
- TypeScript type checking (`tsc --noEmit`) in JS quality gate checks
- JWT token and PEM private key detection in pre-edit.sh secret scanning
- ESLint auto-fix pass in post-edit.sh for JS/TS files (alongside Prettier)
- Expanded i18n rules in wordpress-standards skill

## [1.2.0] - 2026-03-29
### Added
- Integrated quality gate into wordpress-dev (no separate quality-gate plugin needed for WP projects)
  - `hooks/checks/php.sh` — php -l, phpcs/WPCS, phpunit
  - `hooks/checks/javascript.sh` — eslint, prettier
  - `hooks/on-stop.sh` rewritten to orchestrate all checks
- `hooks/wp-phpdoc-check.sh` — PHPDoc verification checklist (Stop hook)
- Converted Stop prompt hook to command hook (fixes "No assistant message" errors)

## [1.1.0] - 2026-03-29
### Added
- `wp-theme-developer` agent — block theme, classic theme, and hybrid theme development with migration strategy
- `wp-gutenberg-block-developer` agent — custom blocks, block.json, edit/save components, Interactivity API
- PHP 7.4+ enforcement across all example code (return types, typed properties, deprecation table)
- Comprehensive PHPDoc standards in wordpress-standards skill (file headers, function/class/hook DocBlocks, dynamic hooks)
- Large plugin directory structure (PSR-4, domain-organized includes/)
- PHPDoc checks added to wp-security-auditor agent (I5, I6)
- Stop hook extended to verify PHPDoc completeness

### Changed
- All PHP code examples updated with return type declarations
- All closures updated with parameter types and return types
- Plugin header examples updated to `Requires PHP: 7.4`
- wp-scaffold command rules updated for PHP 7.4+ and short array syntax

## [1.0.0] - 2026-03-08
### Added
- Initial release — extracted from claude-framework
