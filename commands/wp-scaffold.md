---
description: "Scaffold WordPress plugin, theme, block, CPT, taxonomy, REST endpoint, widget, shortcode, or WooCommerce boilerplate"
allowed-tools: ["Write", "Edit", "Bash", "Read", "Glob"]
---

# /wp-scaffold

Generate WordPress component boilerplate that follows WPCS and includes proper security patterns.

Load the `wordpress-engineer`, `wordpress-standards`, and `wordpress-security` skills for coding conventions, security patterns, and architecture guidance.

## Usage

Parse the user's arguments to determine what to scaffold:

- `plugin <slug>` — Full plugin boilerplate
- `theme <slug>` — Full theme boilerplate
- `block <slug>` — Gutenberg block (block.json, edit.js, save.js, render.php)
- `cpt <name>` — Custom Post Type registration
- `taxonomy <name>` — Custom Taxonomy registration
- `rest <route>` — REST API endpoint
- `widget <name>` — Widget class
- `shortcode <name>` — Shortcode handler
- `woo-product-tab` — WooCommerce product data tab
- `perf-monitor` — Performance monitoring mu-plugin (REST API diagnostics)

## Arguments

The user provides arguments after `/wp-scaffold`. For example: `/wp-scaffold plugin my-cool-plugin`

If no arguments are given, ask the user what they want to scaffold using AskUserQuestion.

## Scaffold Specifications

### Plugin (`plugin <slug>`)
Create the following files:
1. `<slug>/<slug>.php` — Main plugin file with header comment, constants (VERSION, PATH, URL), activation/deactivation hooks, and main class instantiation
2. `<slug>/includes/class-<slug>.php` — Main plugin class with init method, hook registration
3. `<slug>/uninstall.php` — Cleanup file that checks `WP_UNINSTALL_PLUGIN`, deletes options and custom tables
4. `<slug>/readme.txt` — WordPress.org readme template
5. `<slug>/languages/<slug>.pot` — Empty POT file placeholder

All files must include:
- File header DocBlock with `@package`, `@since`
- Proper text domain matching the slug
- Security: `defined( 'ABSPATH' ) || exit;` at the top of each PHP file
- Prefixed functions/hooks using slug converted to snake_case

### Theme (`theme <slug>`)
Create:
1. `<slug>/style.css` — Theme header with Theme Name, Version, Text Domain, etc.
2. `<slug>/functions.php` — Theme setup (add_theme_support), enqueue, widget areas
3. `<slug>/index.php` — Basic template with the loop
4. `<slug>/header.php` — Document head, wp_head(), site header
5. `<slug>/footer.php` — Site footer, wp_footer()
6. `<slug>/single.php` — Single post template
7. `<slug>/page.php` — Page template
8. `<slug>/404.php` — Not found template
9. `<slug>/sidebar.php` — Sidebar template

### Block (`block <slug>`)
Create inside a `blocks/<slug>/` directory:
1. `block.json` — Block metadata with apiVersion 3, attributes, supports
2. `index.js` — Entry point that registers the block
3. `edit.js` — Editor component with useBlockProps, InspectorControls
4. `save.js` — Save component (or return null for dynamic)
5. `render.php` — Server-side render with proper escaping
6. `editor.scss` — Editor-only styles
7. `style.scss` — Shared front-end + editor styles

Ask the user if the block should be static or dynamic (server-rendered).

### CPT (`cpt <name>`)
Generate a single file with:
- `register_post_type()` call with full labels array
- `show_in_rest => true` for Gutenberg support
- Proper supports array
- Flush rewrite rules on activation

### Taxonomy (`taxonomy <name>`)
Generate:
- `register_taxonomy()` with full labels
- `show_in_rest => true`
- Associated post type (ask user)

### REST Endpoint (`rest <route>`)
Generate:
- `register_rest_route()` with GET/POST/PUT/DELETE methods
- `permission_callback` with `current_user_can()`
- Argument validation and sanitization
- Response formatting with `rest_ensure_response()`

### Widget (`widget <name>`)
Generate a `WP_Widget` subclass with:
- `__construct()`, `widget()`, `form()`, `update()`
- Proper escaping in output
- Sanitization in `update()`

### Shortcode (`shortcode <name>`)
Generate:
- `add_shortcode()` registration
- Handler function with `$atts` defaults via `shortcode_atts()`
- Output buffering pattern for complex output
- Escaped output

### WooCommerce Product Tab (`woo-product-tab`)
Generate:
- `woocommerce_product_data_tabs` filter to add tab
- `woocommerce_product_data_panels` action for tab content
- `woocommerce_process_product_meta` action for saving
- Uses `woocommerce_wp_text_input`, `woocommerce_wp_select`, etc.
- HPOS-compatible (uses `$product->update_meta_data()`)

## Rules for All Generated Code

1. Every PHP file starts with `<?php` and `defined( 'ABSPATH' ) || exit;`
2. **PHP 7.4+ minimum** — all functions must have return type declarations (`: void`, `: string`, `: array`, `: bool`, etc.), all class properties must be typed
3. All output is escaped (`esc_html`, `esc_attr`, `esc_url`, `wp_kses_post`)
4. All input is sanitized before use
5. Nonces are included for any form/AJAX
6. Capability checks before privileged operations
7. Text domain matches the slug
8. Plugin header includes `Requires PHP: 7.4`
9. WordPress whitespace style (spaces inside parentheses, tabs for indentation)
10. Proper DocBlocks on all files and functions with `@since`, `@param`, `@return`
11. Use `wp_enqueue_script`/`wp_enqueue_style` for assets (never inline `<script>`/`<link>`)
12. Prefix everything with the slug to avoid conflicts
13. Use short array syntax `[]` instead of `array()`

### Performance Monitor (`perf-monitor`)
Copy the template from `${CLAUDE_PLUGIN_ROOT}/templates/wp-perf-monitor.php` to the current project as `wp-perf-monitor.php`.

Tell the user:
1. Upload `wp-perf-monitor.php` to `wp-content/mu-plugins/` on the target site
2. The mu-plugin exposes REST endpoints under `wp-perf/v1/` (requires `manage_options` capability)
3. Available endpoints: `/overview`, `/queries` (requires SAVEQUERIES), `/autoload`, `/transients`, `/hooks`
4. For query profiling, add `define( 'SAVEQUERIES', true );` to `wp-config.php` (development only — disable in production)
5. Use `/wp-perf` to pull diagnostics from the connected site via the MCP adapter
6. Remove the mu-plugin when done profiling — it adds minor overhead to REST API requests
