# Query Optimization

## EXPLAIN Analysis

Use `EXPLAIN` to understand how MySQL executes a query:

```php
global $wpdb;

$explain = $wpdb->get_results(
    $wpdb->prepare(
        "EXPLAIN SELECT p.ID, p.post_title
         FROM {$wpdb->posts} p
         INNER JOIN {$wpdb->postmeta} pm ON p.ID = pm.post_id
         WHERE p.post_type = %s AND pm.meta_key = %s
         ORDER BY pm.meta_value DESC
         LIMIT 20",
        'product',
        '_price'
    )
);
```

### Reading EXPLAIN Output

| Column | What to look for |
|--------|-----------------|
| `type` | `ALL` = full table scan (bad). `ref`/`eq_ref`/`const` = index used (good). `range` = partial index (acceptable). |
| `key` | Which index MySQL chose. `NULL` = no index (needs fixing). |
| `rows` | Estimated rows scanned. High number + `ALL` type = query needs an index. |
| `Extra` | `Using filesort` = sorting without index. `Using temporary` = temp table created. `Using index` = covering index (best). |

### SAVEQUERIES for Development

```php
// wp-config.php (development only — significant performance overhead):
define( 'SAVEQUERIES', true );
```

```php
// Dump all queries at the end of a request:
add_action( 'shutdown', function (): void {
    if ( ! defined( 'SAVEQUERIES' ) || ! SAVEQUERIES ) {
        return;
    }

    global $wpdb;

    error_log( sprintf( 'Total queries: %d', count( $wpdb->queries ) ) );

    // Log slow queries (over 0.05s):
    foreach ( $wpdb->queries as $q ) {
        [ $sql, $elapsed, $caller ] = $q;
        if ( $elapsed > 0.05 ) {
            error_log( sprintf( 'SLOW QUERY (%.4fs): %s | Caller: %s', $elapsed, $sql, $caller ) );
        }
    }
} );
```

### Duplicate Query Detection

```php
add_action( 'shutdown', function (): void {
    if ( ! defined( 'SAVEQUERIES' ) || ! SAVEQUERIES ) {
        return;
    }

    global $wpdb;

    $seen = [];
    $dupes = [];
    foreach ( $wpdb->queries as $q ) {
        $sql = $q[0];
        if ( isset( $seen[ $sql ] ) ) {
            $dupes[ $sql ] = ( $dupes[ $sql ] ?? 1 ) + 1;
        }
        $seen[ $sql ] = true;
    }

    if ( $dupes ) {
        error_log( 'DUPLICATE QUERIES:' );
        foreach ( $dupes as $sql => $count ) {
            error_log( sprintf( '  [%dx] %s', $count, substr( $sql, 0, 200 ) ) );
        }
    }
} );
```

## WP_Query Optimization Techniques

### Skip Unnecessary Cache Priming

```php
// If you only need IDs:
$ids = new WP_Query( [
    'post_type'              => 'product',
    'posts_per_page'         => 100,
    'fields'                 => 'ids',
    'no_found_rows'          => true,
    'update_post_meta_cache' => false,
    'update_post_term_cache' => false,
] );

// If you need posts but not their meta:
$posts = new WP_Query( [
    'post_type'              => 'post',
    'posts_per_page'         => 50,
    'no_found_rows'          => true,
    'update_post_meta_cache' => false,  // Skip meta cache priming.
] );
```

### Efficient Counting

```php
// Bad — fetches all posts just to count:
$query = new WP_Query( [ 'post_type' => 'product', 'posts_per_page' => -1 ] );
$count = $query->found_posts;

// Good — count at the database level:
$count = $wpdb->get_var( $wpdb->prepare(
    "SELECT COUNT(*) FROM {$wpdb->posts} WHERE post_type = %s AND post_status = 'publish'",
    'product'
) );

// Also good — use WP built-in counting:
$counts = wp_count_posts( 'product' );
$published_count = $counts->publish;
```

### Pagination Without SQL_CALC_FOUND_ROWS

```php
// Instead of WP_Query's built-in pagination (which uses SQL_CALC_FOUND_ROWS):
$per_page = 20;
$page     = max( 1, get_query_var( 'paged' ) );

// Run the main query with no_found_rows:
$query = new WP_Query( [
    'post_type'      => 'product',
    'posts_per_page' => $per_page,
    'paged'          => $page,
    'no_found_rows'  => true,
] );

// Run a separate, cheap count query:
$total = $wpdb->get_var( $wpdb->prepare(
    "SELECT COUNT(*) FROM {$wpdb->posts} WHERE post_type = %s AND post_status = 'publish'",
    'product'
) );

$max_pages = ceil( $total / $per_page );
```

This is faster on large tables because `COUNT(*)` on InnoDB uses the primary key index, while `SQL_CALC_FOUND_ROWS` must scan the full result set.

## Direct SQL Optimization

### JOINs vs Subqueries

```php
// Good — JOIN is usually faster for correlated lookups:
$results = $wpdb->get_results( $wpdb->prepare(
    "SELECT p.ID, p.post_title, pm.meta_value AS price
     FROM {$wpdb->posts} p
     INNER JOIN {$wpdb->postmeta} pm ON p.ID = pm.post_id AND pm.meta_key = %s
     WHERE p.post_type = %s AND p.post_status = 'publish'
     ORDER BY CAST(pm.meta_value AS DECIMAL(10,2)) DESC
     LIMIT %d",
    '_price',
    'product',
    20
) );

// Bad — correlated subquery re-executes for each row:
$results = $wpdb->get_results( $wpdb->prepare(
    "SELECT p.ID, p.post_title,
       (SELECT meta_value FROM {$wpdb->postmeta} WHERE post_id = p.ID AND meta_key = %s) AS price
     FROM {$wpdb->posts} p
     WHERE p.post_type = %s AND p.post_status = 'publish'",
    '_price',
    'product'
) );
```

### Covering Indexes

A covering index contains all columns needed by the query, so MySQL reads only the index and never touches the table data.

```sql
-- This index covers: WHERE status = ? AND created_at > ? ORDER BY created_at
-- AND includes total in the result without a table lookup:
ALTER TABLE wp_myplugin_orders ADD INDEX status_created_total_idx (status, created_at, total);
```

### Composite Index Column Order

Place columns in this order for maximum efficiency:

1. **Equality** (`WHERE status = 'active'`) — most selective, goes first
2. **Range** (`WHERE created_at > '2024-01-01'`) — second
3. **Sort** (`ORDER BY total DESC`) — last

```sql
-- Optimal for: WHERE status = 'active' AND created_at > ? ORDER BY total
ALTER TABLE wp_myplugin_orders ADD INDEX status_date_total_idx (status, created_at, total);
```

## Postmeta Performance

The `wp_postmeta` table is an EAV (Entity-Attribute-Value) table. It's flexible but inherently slow for complex queries.

### When Postmeta Is Fine

- Storing a few metadata fields per post
- Querying by a single meta key with equality
- Low post volume (under ~50K posts)

### When to Move to a Custom Table

- Querying by multiple meta keys simultaneously (`meta_query` with `AND`)
- Sorting by a meta value on large datasets
- Aggregation queries (SUM, COUNT, GROUP BY on meta values)
- High write volume (EAV creates many rows per logical record)

### Postmeta Query Cost Comparison

```php
// Slow on large datasets — joins wp_postmeta twice:
$query = new WP_Query( [
    'post_type'  => 'product',
    'meta_query' => [
        'relation' => 'AND',
        [ 'key' => '_price', 'value' => '50', 'compare' => '>=', 'type' => 'DECIMAL' ],
        [ 'key' => '_stock_status', 'value' => 'instock' ],
    ],
] );

// Fast equivalent with a custom table:
$results = $wpdb->get_results( $wpdb->prepare(
    "SELECT id, title, price FROM {$wpdb->prefix}products
     WHERE price >= %f AND stock_status = %s
     ORDER BY price ASC LIMIT 20",
    50.00,
    'instock'
) );
```

## Query Monitor Plugin

The most effective WordPress debugging tool. Install for development:

```bash
wp plugin install query-monitor --activate
```

### What It Shows

| Panel | Data |
|-------|------|
| Queries | All SQL queries with time, caller, affected rows, duplicate detection |
| Queries by Component | Queries grouped by plugin/theme/core — instantly identifies the heavy plugin |
| Slow Queries | Queries above threshold (configurable) |
| HTTP API | External HTTP requests with timing |
| Hooks & Actions | All fired hooks with callback count and timing |
| PHP Errors | Notices, warnings, deprecations |
| Environment | PHP version, MySQL version, memory limits, object cache status |
| Conditionals | Active template conditionals (`is_single()`, `is_archive()`, etc.) |

### Conditional Display for Admins Only

Query Monitor automatically hides its output from non-administrators. To allow specific users to see it, set the authentication cookie:

```php
// In wp-config.php — allows viewing QM output via a secret cookie:
define( 'QM_COOKIE', 'qm_auth_abc123' );
```
