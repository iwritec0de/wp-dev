---
description: "Run a static performance audit on the current WordPress plugin or theme"
allowed-tools: ["Read", "Glob", "Grep", "Bash", "Task"]
---

# /wp-perf-audit

Run a static performance audit on the current WordPress project.

## Usage

`/wp-perf-audit [path]`

- No argument: scans the entire project
- With path: scans only the specified directory (e.g., `/wp-perf-audit includes/`)

## Instructions

Load the `wordpress-performance` skill for optimization patterns and anti-patterns.

Delegate the audit to the `wp-perf-analyzer` agent by using the Task tool with the following prompt:

"Perform a comprehensive WordPress performance audit on the current project{path_scope}. Scan all PHP files and check for:

1. **Unbounded queries** — `posts_per_page => -1`, missing LIMIT in raw SQL
2. **N+1 query patterns** — `get_post_meta()`/`get_option()` inside loops without cache priming
3. **Queries on every request** — database calls in `init`/`plugins_loaded` without conditional guards
4. **Batch operation gaps** — individual `$wpdb->insert()`/`update()` in loops
5. **Missing `no_found_rows`** — `WP_Query` without `no_found_rows => true` when no pagination is used
6. **Unnecessary cache priming** — `fields => 'ids'` queries that still prime meta/term caches
7. **Repeated `get_option()` calls** — same option fetched in multiple functions
8. **Autoload bloat** — large data stored with autoload enabled
9. **Uncached external HTTP** — `wp_remote_get()` without transient caching
10. **Heavy init hooks** — expensive operations on early-firing hooks
11. **Leading wildcard LIKE** — `LIKE '%term'` in SQL queries
12. **Admin asset loading** — scripts/styles enqueued on all admin pages

Output a structured report with:
- Severity levels: CRITICAL, WARNING, INFO
- File path and line number for each finding
- Impact description
- Suggested fix with code snippet
- Summary statistics and estimated query reduction
- Prioritized recommendations

Sort findings by severity (CRITICAL first)."

Replace `{path_scope}` with the user's path argument if provided (e.g., " within the `includes/` directory"), or remove it if no argument was given.

After the agent completes, present the results to the user in a clear, organized format.
