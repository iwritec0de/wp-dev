# Advanced Query Patterns

## Complex WP_Query Combinations

### Multiple Orderby with Named Meta Clauses

```php
$query = new WP_Query( array(
    'post_type'  => 'product',
    'meta_query' => array(
        'relation'     => 'AND',
        'featured_clause' => array(
            'key'   => '_featured',
            'value' => '1',
            'type'  => 'NUMERIC',
        ),
        'price_clause' => array(
            'key'  => '_price',
            'type' => 'DECIMAL(10,2)',
        ),
    ),
    'orderby' => array(
        'featured_clause' => 'DESC',
        'price_clause'    => 'ASC',
    ),
) );
```

### Nested Meta Queries

```php
$query = new WP_Query( array(
    'post_type'  => 'product',
    'meta_query' => array(
        'relation' => 'OR',
        // On sale and in stock:
        array(
            'relation' => 'AND',
            array(
                'key'     => '_sale_price',
                'value'   => '',
                'compare' => '!=',
            ),
            array(
                'key'     => '_stock_status',
                'value'   => 'instock',
            ),
        ),
        // Featured regardless of stock:
        array(
            'key'   => '_featured',
            'value' => 'yes',
        ),
    ),
) );
```

### Combined Tax + Meta + Date Query

```php
$query = new WP_Query( array(
    'post_type'  => 'event',
    'tax_query'  => array(
        array(
            'taxonomy' => 'event_category',
            'field'    => 'slug',
            'terms'    => 'conference',
        ),
    ),
    'meta_query' => array(
        array(
            'key'     => '_event_date',
            'value'   => current_time( 'Y-m-d' ),
            'compare' => '>=',
            'type'    => 'DATE',
        ),
    ),
    'date_query' => array(
        array(
            'after' => '-1 year',
        ),
    ),
    'orderby'  => 'meta_value',
    'meta_key' => '_event_date',
    'order'    => 'ASC',
) );
```

## Raw SQL Patterns

### JOIN Queries

```php
global $wpdb;

// Posts with specific meta value, joining for performance:
$results = $wpdb->get_results(
    $wpdb->prepare(
        "SELECT p.ID, p.post_title, pm.meta_value AS price
         FROM {$wpdb->posts} p
         INNER JOIN {$wpdb->postmeta} pm ON p.ID = pm.post_id AND pm.meta_key = '_price'
         WHERE p.post_type = %s
           AND p.post_status = 'publish'
           AND CAST(pm.meta_value AS DECIMAL(10,2)) > %f
         ORDER BY CAST(pm.meta_value AS DECIMAL(10,2)) ASC
         LIMIT %d",
        'product',
        25.00,
        50
    )
);
```

### Subqueries

```php
// Users who have placed orders in the last 30 days:
$user_ids = $wpdb->get_col(
    $wpdb->prepare(
        "SELECT DISTINCT user_id
         FROM {$wpdb->prefix}myplugin_orders
         WHERE created_at >= %s
           AND status IN ('completed', 'processing')",
        gmdate( 'Y-m-d H:i:s', strtotime( '-30 days' ) )
    )
);
```

### Aggregation Queries

```php
// Revenue by status:
$revenue = $wpdb->get_results(
    "SELECT status, COUNT(*) AS order_count, SUM(total) AS revenue
     FROM {$wpdb->prefix}myplugin_orders
     WHERE created_at >= '2024-01-01'
     GROUP BY status
     ORDER BY revenue DESC"
);

// Monthly totals:
$monthly = $wpdb->get_results(
    $wpdb->prepare(
        "SELECT DATE_FORMAT(created_at, '%%Y-%%m') AS month,
                COUNT(*) AS orders,
                SUM(total) AS revenue
         FROM {$wpdb->prefix}myplugin_orders
         WHERE status = %s
         GROUP BY month
         ORDER BY month DESC
         LIMIT 12",
        'completed'
    )
);
```

**Note:** Double the `%` in `DATE_FORMAT` patterns (`%%Y-%%m`) to escape them from `$wpdb->prepare()`.

### Bulk Operations

```php
// Batch insert (build values list):
$values  = array();
$formats = array();

foreach ( $items as $item ) {
    $values[]  = $wpdb->prepare( '(%d, %s, %f)', $item['user_id'], $item['status'], $item['total'] );
}

if ( ! empty( $values ) ) {
    // phpcs:ignore WordPress.DB.PreparedSQL.NotPrepared
    $wpdb->query(
        "INSERT INTO {$wpdb->prefix}myplugin_orders (user_id, status, total) VALUES " . implode( ', ', $values )
    );
}

// Batch update:
$ids = array_map( 'absint', $order_ids );
$ids_placeholder = implode( ', ', $ids );

// phpcs:ignore WordPress.DB.PreparedSQL.InterpolatedNotPrepared
$wpdb->query(
    $wpdb->prepare(
        "UPDATE {$wpdb->prefix}myplugin_orders SET status = %s WHERE id IN ({$ids_placeholder})",
        'archived'
    )
);
```

## Modifying WP_Query via Hooks

### posts_clauses Filter

```php
// Add custom sorting logic:
add_filter( 'posts_clauses', 'myplugin_custom_order', 10, 2 );

function myplugin_custom_order( array $clauses, WP_Query $query ): array {
    if ( ! $query->get( 'myplugin_custom_sort' ) ) {
        return $clauses;
    }

    global $wpdb;
    $clauses['join']    .= " LEFT JOIN {$wpdb->postmeta} AS sort_meta ON ({$wpdb->posts}.ID = sort_meta.post_id AND sort_meta.meta_key = '_sort_order')";
    $clauses['orderby']  = 'CAST(sort_meta.meta_value AS UNSIGNED) ASC, ' . $clauses['orderby'];

    return $clauses;
}

// Usage:
$query = new WP_Query( array(
    'post_type'           => 'product',
    'myplugin_custom_sort' => true,
) );
```

### Available Clause Filters

| Filter | Clause Modified |
|--------|----------------|
| `posts_where` | WHERE conditions |
| `posts_join` | JOIN statements |
| `posts_orderby` | ORDER BY |
| `posts_groupby` | GROUP BY |
| `posts_fields` | SELECT fields |
| `posts_clauses` | All of the above (single filter) |
| `posts_request` | Final complete SQL string |

**Always scope your filter** — check for a custom query var or specific post type so you don't accidentally modify every query on the site.

## Indexing Strategies

### When to Add Indexes

Add an index when a column appears in:
- `WHERE` clauses (equality or range)
- `JOIN` conditions
- `ORDER BY` clauses
- `GROUP BY` clauses

### Index Types

```sql
-- Single column:
ALTER TABLE wp_myplugin_orders ADD INDEX status_idx (status);

-- Composite (leftmost prefix rule applies):
ALTER TABLE wp_myplugin_orders ADD INDEX user_status_idx (user_id, status);

-- Covering index (includes columns needed by SELECT):
ALTER TABLE wp_myplugin_orders ADD INDEX user_status_total_idx (user_id, status, total);

-- Unique constraint:
ALTER TABLE wp_myplugin_orders ADD UNIQUE INDEX external_id_idx (external_id);

-- Prefix index for long strings:
ALTER TABLE wp_myplugin_logs ADD INDEX message_idx (message(100));
```

### Composite Index Ordering

Place columns in this order:
1. **Equality conditions** (`WHERE status = 'active'`) first
2. **Range conditions** (`WHERE created_at > '2024-01-01'`) second
3. **Sort columns** (`ORDER BY total DESC`) last

```sql
-- Good: equality (status) → range (created_at)
ALTER TABLE wp_myplugin_orders ADD INDEX status_created_idx (status, created_at);

-- Query uses the full index:
SELECT * FROM wp_myplugin_orders WHERE status = 'pending' AND created_at > '2024-01-01' ORDER BY created_at DESC;
```

### EXPLAIN for Query Analysis

```php
global $wpdb;

$explain = $wpdb->get_results(
    $wpdb->prepare(
        "EXPLAIN SELECT * FROM {$wpdb->prefix}myplugin_orders WHERE user_id = %d AND status = %s",
        $user_id,
        'completed'
    )
);

// Key fields to check:
// type:    ALL (full scan, bad) → index → range → ref → eq_ref → const (best)
// key:     Which index is used (NULL = no index)
// rows:    Estimated rows scanned (lower is better)
// Extra:   "Using index" (covering), "Using filesort" (needs optimization)
```

## Transactions

```php
global $wpdb;

$wpdb->query( 'START TRANSACTION' );

try {
    $wpdb->insert(
        $wpdb->prefix . 'myplugin_orders',
        array( 'user_id' => $user_id, 'total' => $total, 'status' => 'pending' ),
        array( '%d', '%f', '%s' )
    );
    $order_id = $wpdb->insert_id;

    if ( ! $order_id ) {
        throw new RuntimeException( 'Failed to create order.' );
    }

    foreach ( $items as $item ) {
        $result = $wpdb->insert(
            $wpdb->prefix . 'myplugin_order_items',
            array(
                'order_id'   => $order_id,
                'product_id' => $item['product_id'],
                'quantity'   => $item['quantity'],
                'price'      => $item['price'],
            ),
            array( '%d', '%d', '%d', '%f' )
        );

        if ( false === $result ) {
            throw new RuntimeException( 'Failed to insert order item.' );
        }
    }

    $wpdb->query( 'COMMIT' );
} catch ( RuntimeException $e ) {
    $wpdb->query( 'ROLLBACK' );
    error_log( 'Order creation failed: ' . $e->getMessage() );
}
```

## Multisite Considerations

```php
// Core table (shared across all sites):
$wpdb->users;        // wp_users
$wpdb->usermeta;     // wp_usermeta

// Blog-specific table (prefixed with blog ID):
$wpdb->posts;        // wp_2_posts (on site 2)
$wpdb->prefix;       // 'wp_2_' (on site 2)

// Base prefix (always wp_ regardless of site):
$wpdb->base_prefix;  // 'wp_'

// Query across all sites:
$sites = get_sites();
foreach ( $sites as $site ) {
    switch_to_blog( $site->blog_id );
    $count = $wpdb->get_var( "SELECT COUNT(*) FROM {$wpdb->posts} WHERE post_status = 'publish'" );
    restore_current_blog();
}
```

## Anti-Patterns

| Anti-Pattern | Problem | Correct Approach |
|-------------|---------|-----------------|
| `$wpdb->query("... WHERE id = $id")` | SQL injection | `$wpdb->prepare()` with `%d` |
| `new WP_Query` inside a loop | N+1 query problem | Single query with `post__in` or meta query |
| `get_posts()` for thousands of results | Memory exhaustion | `$wpdb->get_col()` for IDs, paginate |
| `meta_query` on unindexed meta keys | Full table scan | Add index or use custom table |
| Storing serialized arrays in meta | Cannot query individual values | Separate rows or custom table |
| `'posts_per_page' => -1` | Unbounded query | Always set a reasonable limit |
| Missing `wp_reset_postdata()` | Corrupts global `$post` | Always call after custom `WP_Query` loop |
| `LIKE '%search%'` on large tables | Cannot use index (leading wildcard) | Full-text index or `LIKE 'search%'` |
