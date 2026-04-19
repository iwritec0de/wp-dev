# Caching Strategies

## Caching Architecture Overview

WordPress has a multi-layer caching system:

```
Request → Page Cache → Object Cache → Transients → Database
           (full HTML)   (in-memory)    (wp_options)   (MySQL)
```

| Layer | Scope | Persistence | Requires Plugin |
|-------|-------|-------------|-----------------|
| Page cache | Full HTML response | Across requests | Yes (WP Super Cache, LiteSpeed, etc.) |
| Object cache | PHP objects/arrays | Per-request (default) | No (persistent: Redis/Memcached plugin) |
| Transients | Serialized data | Across requests (in `wp_options`) | No |
| Fragment cache | HTML snippets | Across requests | Custom implementation |

## Object Cache (`wp_cache_*`)

### Default Behavior

Without a persistent cache plugin, `wp_cache_*` stores data in a PHP array that lives only for the current request. Still useful for deduplicating repeated calls within a single page load.

### With Persistent Backend (Redis/Memcached)

Data survives across requests. This is the highest-performance caching layer for WordPress.

```php
// Store with expiration (seconds):
wp_cache_set( 'user_stats_42', $stats, 'myplugin', 300 );

// Retrieve:
$stats = wp_cache_get( 'user_stats_42', 'myplugin' );
if ( false === $stats ) {
    $stats = myplugin_compute_user_stats( 42 );
    wp_cache_set( 'user_stats_42', $stats, 'myplugin', 300 );
}

// Delete:
wp_cache_delete( 'user_stats_42', 'myplugin' );

// Flush entire group (requires WP 6.1+):
wp_cache_flush_group( 'myplugin' );
```

### Cache Groups

Use groups to namespace your cache keys and enable group-level invalidation:

```php
// All product-related cache in one group:
wp_cache_set( "product_{$id}", $data, 'myplugin_products', HOUR_IN_SECONDS );
wp_cache_set( "product_list_{$page}", $list, 'myplugin_products', HOUR_IN_SECONDS );

// Invalidate all products at once:
wp_cache_flush_group( 'myplugin_products' );
```

### Non-Persistent Groups

Mark a group as non-persistent when data should never be stored in Redis/Memcached (e.g., per-request counters):

```php
wp_cache_add_non_persistent_groups( [ 'myplugin_request' ] );
```

## Transients

### Standard Transients

Stored in `wp_options` (or in the object cache if a persistent backend is active).

```php
// Set with expiration:
set_transient( 'myplugin_api_response', $data, 15 * MINUTE_IN_SECONDS );

// Get (returns false if expired or missing):
$data = get_transient( 'myplugin_api_response' );

// Delete:
delete_transient( 'myplugin_api_response' );
```

### Site Transients (Multisite)

Stored in `wp_sitemeta` (network-wide) instead of `wp_options`:

```php
set_site_transient( 'myplugin_license_check', $status, DAY_IN_SECONDS );
$status = get_site_transient( 'myplugin_license_check' );
```

### Time Constants

| Constant | Seconds |
|----------|---------|
| `MINUTE_IN_SECONDS` | 60 |
| `HOUR_IN_SECONDS` | 3600 |
| `DAY_IN_SECONDS` | 86400 |
| `WEEK_IN_SECONDS` | 604800 |
| `MONTH_IN_SECONDS` | 2592000 |
| `YEAR_IN_SECONDS` | 31536000 |

### Transient Gotchas

- Without a persistent object cache, transients are stored as two rows in `wp_options`: one for the value, one for the expiration. Sites with many transients can bloat `wp_options`.
- Expired transients are only cleaned up lazily (when fetched). Use `wp cron event run delete_expired_transients` or WP-Cron to clean up periodically.
- Autoloaded transients bypass the database on reads but increase the autoload payload size. WordPress does not autoload expiring transients by default.

## Cache Invalidation Patterns

### Event-Driven Invalidation

```php
// Invalidate when the underlying data changes:
add_action( 'save_post_product', function ( int $post_id ): void {
    delete_transient( 'myplugin_featured_products' );
    delete_transient( "myplugin_product_{$post_id}" );
    wp_cache_delete( "product_{$post_id}", 'myplugin_products' );
} );

// Invalidate when settings change:
add_action( 'update_option_myplugin_settings', function (): void {
    delete_transient( 'myplugin_computed_config' );
} );

// Invalidate when a term is assigned:
add_action( 'set_object_terms', function ( int $object_id, array $terms, array $tt_ids, string $taxonomy ): void {
    if ( 'product_cat' === $taxonomy ) {
        delete_transient( 'myplugin_category_counts' );
    }
}, 10, 4 );
```

### Versioned Cache Keys

Instead of deleting individual keys, increment a version number:

```php
function myplugin_cache_version(): int {
    return (int) get_option( 'myplugin_cache_version', 1 );
}

function myplugin_bust_cache(): void {
    update_option( 'myplugin_cache_version', myplugin_cache_version() + 1 );
}

// Cache key includes the version:
$key  = 'myplugin_products_v' . myplugin_cache_version();
$data = get_transient( $key );

// On product save, bump the version — old keys expire naturally:
add_action( 'save_post_product', 'myplugin_bust_cache' );
```

### Stale-While-Revalidate

Serve stale cached data while refreshing in the background:

```php
function myplugin_get_stats(): array {
    $cache_key = 'myplugin_stats';
    $data      = get_transient( $cache_key );
    $age_key   = $cache_key . '_generated';
    $max_age   = 5 * MINUTE_IN_SECONDS;
    $stale_ttl = HOUR_IN_SECONDS;

    if ( false !== $data ) {
        $generated = (int) get_transient( $age_key );

        // If fresh enough, return immediately:
        if ( $generated && ( time() - $generated ) < $max_age ) {
            return $data;
        }

        // Stale but usable — schedule background refresh:
        if ( ! wp_next_scheduled( 'myplugin_refresh_stats' ) ) {
            wp_schedule_single_event( time(), 'myplugin_refresh_stats' );
        }

        return $data;  // Return stale data immediately.
    }

    // No cache at all — must compute synchronously:
    return myplugin_compute_and_cache_stats();
}

add_action( 'myplugin_refresh_stats', 'myplugin_compute_and_cache_stats' );

function myplugin_compute_and_cache_stats(): array {
    $data = myplugin_expensive_stats_query();
    set_transient( 'myplugin_stats', $data, HOUR_IN_SECONDS );
    set_transient( 'myplugin_stats_generated', time(), HOUR_IN_SECONDS );
    return $data;
}
```

## Fragment Caching

Cache rendered HTML fragments for expensive template sections:

```php
function myplugin_render_sidebar_widget(): void {
    $html = get_transient( 'myplugin_sidebar_widget' );

    if ( false !== $html ) {
        echo $html; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped -- pre-escaped.
        return;
    }

    ob_start();
    // ... expensive rendering with queries ...
    $html = ob_get_flush();

    set_transient( 'myplugin_sidebar_widget', $html, 15 * MINUTE_IN_SECONDS );
}
```

## Autoload Audit

### Check Autoload Size

```sql
-- Total autoloaded data size:
SELECT SUM(LENGTH(option_value)) AS total_bytes
FROM wp_options
WHERE autoload = 'yes';

-- Largest autoloaded options:
SELECT option_name, LENGTH(option_value) AS size_bytes
FROM wp_options
WHERE autoload = 'yes'
ORDER BY size_bytes DESC
LIMIT 20;

-- Transients in autoload (should be 0 for expiring transients):
SELECT option_name, LENGTH(option_value) AS size_bytes
FROM wp_options
WHERE autoload = 'yes' AND option_name LIKE '_transient_%'
ORDER BY size_bytes DESC
LIMIT 20;
```

### Fix Autoload Bloat

```php
// Change an existing option to non-autoloaded:
global $wpdb;
$wpdb->update(
    $wpdb->options,
    [ 'autoload' => 'no' ],
    [ 'option_name' => 'myplugin_large_log' ],
    [ '%s' ],
    [ '%s' ]
);
```

### Healthy Autoload Targets

| Metric | Healthy | Concerning | Critical |
|--------|---------|-----------|----------|
| Total autoload size | < 500 KB | 500 KB – 1 MB | > 1 MB |
| Largest single option | < 100 KB | 100 – 500 KB | > 500 KB |
| Number of autoloaded options | < 200 | 200 – 500 | > 500 |
| Autoloaded transients | 0 | 1 – 10 | > 10 |

## Expired Transient Cleanup

```php
// Manual cleanup (or run via WP-CLI: wp transient delete --expired):
function myplugin_cleanup_expired_transients(): void {
    global $wpdb;

    $now = time();
    $wpdb->query( $wpdb->prepare(
        "DELETE a, b FROM {$wpdb->options} a
         INNER JOIN {$wpdb->options} b ON b.option_name = CONCAT('_transient_timeout_', SUBSTRING(a.option_name, 12))
         WHERE a.option_name LIKE %s AND b.option_value < %d",
        $wpdb->esc_like( '_transient_' ) . '%',
        $now
    ) );
}

// Schedule weekly cleanup:
register_activation_hook( __FILE__, function (): void {
    if ( ! wp_next_scheduled( 'myplugin_transient_cleanup' ) ) {
        wp_schedule_event( time(), 'weekly', 'myplugin_transient_cleanup' );
    }
} );
add_action( 'myplugin_transient_cleanup', 'myplugin_cleanup_expired_transients' );
```
