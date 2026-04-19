---
description: "Run live performance diagnostics on a connected WordPress site via the MCP adapter"
allowed-tools: ["Read", "Glob", "Grep", "Bash", "Task", "mcp"]
---

# /wp-perf

Run live performance diagnostics on a connected WordPress site.

## Skills

Load the `wordpress-performance` and `wordpress-database` skills for optimization patterns and query analysis.

## Prerequisites

- WordPress MCP adapter must be connected (check with `/mcp`)
- For full diagnostics, the **Performance Monitor mu-plugin** should be installed on the target site
- Generate the mu-plugin with: `/wp-scaffold perf-monitor`

## Usage

`/wp-perf [section]`

- No argument: runs all diagnostic sections
- With section: runs only that section (`queries`, `autoload`, `transients`, `hooks`, `overview`)

## Instructions

### Step 1: Check MCP Connection

Verify the WordPress MCP adapter is available. If not connected, inform the user:
"The WordPress MCP adapter is not connected. Set up `WP_SITE_URL`, `WP_USERNAME`, and `WP_APPLICATION_PASSWORD` environment variables, then restart the session."

### Step 2: Check for Performance Monitor Endpoints

Try to reach the performance monitor endpoints via the MCP adapter:
- `GET /wp-json/wp-perf/v1/overview`

If the endpoint returns a 404, the mu-plugin is not installed. Inform the user:
"The Performance Monitor mu-plugin is not installed on this site. Generate it with `/wp-scaffold perf-monitor` and upload `wp-perf-monitor.php` to `wp-content/mu-plugins/` on the target site."

Fall back to what's available without the mu-plugin (basic REST API data, WP-CLI if available).

### Step 3: Run Diagnostics

Pull data from the performance monitor endpoints and format a report:

#### Overview (`/wp-perf/v1/overview`)
- PHP version and memory limit
- MySQL version
- Object cache status (active, type)
- Total options count and autoload size
- Active plugin count
- WordPress and WooCommerce versions

#### Queries (`/wp-perf/v1/queries`)
- Total query count for a sample page load
- Top 10 slowest queries with timing and caller
- Duplicate queries
- Queries by component (plugin/theme/core)

#### Autoload (`/wp-perf/v1/autoload`)
- Total autoloaded data size
- Top 20 largest autoloaded options
- Autoloaded transients (should be 0)
- Recommendations for options to set as non-autoloaded

#### Transients (`/wp-perf/v1/transients`)
- Total transient count
- Expired transients count
- Largest transients
- Estimated cleanup savings

#### Hooks (`/wp-perf/v1/hooks`)
- Most-fired hooks (top 20 by callback count)
- Slowest hook callbacks (top 20 by execution time)
- Hooks by component

### Step 4: Format Report

```
# Live Performance Report

**Site:** {site_url}
**Date:** {date}
**WordPress:** {version}
**PHP:** {version} | **MySQL:** {version}

## Health Summary
- Object Cache: {active/inactive} ({type if active})
- Autoload Size: {size} ({status: healthy/concerning/critical})
- Active Plugins: {count}
- Expired Transients: {count}

## Query Analysis
- Total queries: {count} (target: < 50 for a simple page)
- Slowest query: {time}ms — {truncated SQL}
- Duplicate queries: {count}

## Top Issues
1. {issue with recommended action}
2. {issue with recommended action}
...

## Detailed Results
[Full data from each section]

## Recommendations
[Prioritized actions sorted by estimated impact]
```

### Step 5: Cross-Reference with Static Analysis

If the user's current project is a WordPress plugin/theme, offer to run `/wp-perf-audit` to cross-reference live query data with the source code to pinpoint exact lines causing performance issues.
