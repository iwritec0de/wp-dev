# Custom Tables Reference

## When to Use Custom Tables vs Post Meta

| Criteria | Post Meta | Custom Table |
|----------|-----------|--------------|
| Data relates to posts 1:1 | Yes | Overkill |
| Data has many rows per post | Awkward | Yes |
| Need complex queries (JOINs, aggregation) | Slow | Yes |
| Need to query by multiple fields | Slow (multiple meta_query) | Yes (composite indexes) |
| Schema is well-defined and stable | Wasted flexibility | Yes |
| Need full-text search | No | Yes (FULLTEXT index) |
| Data is key-value and sparse | Yes | Overkill |
| Need admin UI (Custom Fields) | Built-in | Build your own |
| Plugin portability matters | More portable | Need activation/migration |

**Rule of thumb:** If you're storing more than 3-4 meta keys per post and querying by them, consider a custom table.

## dbDelta() Deep Dive

### How dbDelta Works

`dbDelta()` compares the SQL you provide against the existing table structure and issues only the necessary `ALTER TABLE` statements. It can:
- Create tables that don't exist
- Add new columns
- Add new indexes
- Modify column types (with caveats)

It **cannot**:
- Drop columns
- Drop indexes
- Rename columns
- Change column order

### Multiple Tables

```php
function myplugin_create_tables(): void {
    global $wpdb;
    $charset_collate = $wpdb->get_charset_collate();

    $orders_table = $wpdb->prefix . 'myplugin_orders';
    $items_table  = $wpdb->prefix . 'myplugin_order_items';

    // dbDelta can handle multiple CREATE TABLE statements in one string.
    $sql = "CREATE TABLE {$orders_table} (
        id bigint(20) unsigned NOT NULL AUTO_INCREMENT,
        user_id bigint(20) unsigned NOT NULL DEFAULT 0,
        total decimal(10,2) NOT NULL DEFAULT 0.00,
        currency varchar(3) NOT NULL DEFAULT 'USD',
        status varchar(20) NOT NULL DEFAULT 'pending',
        created_at datetime NOT NULL DEFAULT '0000-00-00 00:00:00',
        PRIMARY KEY  (id),
        KEY user_id_idx (user_id),
        KEY status_created_idx (status, created_at)
    ) {$charset_collate};

    CREATE TABLE {$items_table} (
        id bigint(20) unsigned NOT NULL AUTO_INCREMENT,
        order_id bigint(20) unsigned NOT NULL DEFAULT 0,
        product_id bigint(20) unsigned NOT NULL DEFAULT 0,
        quantity int(11) NOT NULL DEFAULT 1,
        price decimal(10,2) NOT NULL DEFAULT 0.00,
        PRIMARY KEY  (id),
        KEY order_id_idx (order_id),
        KEY product_id_idx (product_id)
    ) {$charset_collate};";

    require_once ABSPATH . 'wp-admin/includes/upgrade.php';
    dbDelta( $sql );
}
```

### Verifying Table Existence

```php
function myplugin_table_exists( string $table_name ): bool {
    global $wpdb;
    // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery
    $result = $wpdb->get_var(
        $wpdb->prepare( 'SHOW TABLES LIKE %s', $table_name )
    );
    return $result === $table_name;
}

// Usage:
if ( ! myplugin_table_exists( $wpdb->prefix . 'myplugin_orders' ) ) {
    myplugin_create_tables();
}
```

### Verifying Column Existence

```php
function myplugin_column_exists( string $table, string $column ): bool {
    global $wpdb;
    $result = $wpdb->get_var(
        $wpdb->prepare(
            'SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = %s AND TABLE_NAME = %s AND COLUMN_NAME = %s',
            DB_NAME,
            $table,
            $column
        )
    );
    return (bool) $result;
}
```

## CRUD Class Pattern

Encapsulate table operations in a class for reuse and consistency:

```php
class Myplugin_Order_Repository {

    private string $table;

    public function __construct() {
        global $wpdb;
        $this->table = $wpdb->prefix . 'myplugin_orders';
    }

    public function find( int $id ): ?object {
        global $wpdb;
        return $wpdb->get_row(
            $wpdb->prepare( "SELECT * FROM {$this->table} WHERE id = %d", $id )
        );
    }

    public function find_by_user( int $user_id, int $limit = 20, int $offset = 0 ): array {
        global $wpdb;
        return $wpdb->get_results(
            $wpdb->prepare(
                "SELECT * FROM {$this->table} WHERE user_id = %d ORDER BY created_at DESC LIMIT %d OFFSET %d",
                $user_id,
                $limit,
                $offset
            )
        );
    }

    public function count_by_status( string $status ): int {
        global $wpdb;
        return (int) $wpdb->get_var(
            $wpdb->prepare( "SELECT COUNT(*) FROM {$this->table} WHERE status = %s", $status )
        );
    }

    public function create( array $data ): int {
        global $wpdb;

        $defaults = array(
            'user_id'    => 0,
            'total'      => 0.00,
            'currency'   => 'USD',
            'status'     => 'pending',
            'created_at' => current_time( 'mysql' ),
        );

        $data = wp_parse_args( $data, $defaults );

        $wpdb->insert(
            $this->table,
            $data,
            array( '%d', '%f', '%s', '%s', '%s' )
        );

        return (int) $wpdb->insert_id;
    }

    public function update_status( int $id, string $status ): bool {
        global $wpdb;
        $result = $wpdb->update(
            $this->table,
            array( 'status' => $status ),
            array( 'id' => $id ),
            array( '%s' ),
            array( '%d' )
        );
        return false !== $result;
    }

    public function delete( int $id ): bool {
        global $wpdb;
        $result = $wpdb->delete(
            $this->table,
            array( 'id' => $id ),
            array( '%d' )
        );
        return false !== $result;
    }
}
```

## Foreign Key Considerations

WordPress / `dbDelta()` does not support foreign key constraints. Enforce referential integrity in application code:

```php
// Before inserting an order item, verify the order exists:
public function add_item( int $order_id, array $item_data ): int {
    $order = $this->find( $order_id );
    if ( ! $order ) {
        return 0;
    }

    global $wpdb;
    $wpdb->insert(
        $wpdb->prefix . 'myplugin_order_items',
        array(
            'order_id'   => $order_id,
            'product_id' => $item_data['product_id'],
            'quantity'    => $item_data['quantity'],
            'price'       => $item_data['price'],
        ),
        array( '%d', '%d', '%d', '%f' )
    );

    return (int) $wpdb->insert_id;
}

// When deleting an order, cascade delete items:
public function delete_with_items( int $order_id ): bool {
    global $wpdb;

    $wpdb->query( 'START TRANSACTION' );

    $wpdb->delete(
        $wpdb->prefix . 'myplugin_order_items',
        array( 'order_id' => $order_id ),
        array( '%d' )
    );

    $result = $wpdb->delete(
        $wpdb->prefix . 'myplugin_orders',
        array( 'id' => $order_id ),
        array( '%d' )
    );

    if ( false === $result ) {
        $wpdb->query( 'ROLLBACK' );
        return false;
    }

    $wpdb->query( 'COMMIT' );
    return true;
}
```

## Full-Text Search

```sql
CREATE TABLE wp_myplugin_articles (
    id bigint(20) unsigned NOT NULL AUTO_INCREMENT,
    title varchar(255) NOT NULL DEFAULT '',
    body longtext NOT NULL DEFAULT '',
    PRIMARY KEY  (id),
    FULLTEXT KEY search_idx (title, body)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci;
```

```php
// Natural language search:
$results = $wpdb->get_results(
    $wpdb->prepare(
        "SELECT id, title, MATCH(title, body) AGAINST(%s) AS relevance
         FROM {$wpdb->prefix}myplugin_articles
         WHERE MATCH(title, body) AGAINST(%s)
         ORDER BY relevance DESC
         LIMIT 20",
        $search_term,
        $search_term
    )
);

// Boolean mode (supports +, -, *, "phrases"):
$results = $wpdb->get_results(
    $wpdb->prepare(
        "SELECT id, title
         FROM {$wpdb->prefix}myplugin_articles
         WHERE MATCH(title, body) AGAINST(%s IN BOOLEAN MODE)
         LIMIT 20",
        '+wordpress -joomla'
    )
);
```

**Note:** `dbDelta()` can create FULLTEXT indexes, but the table must use InnoDB (MySQL 5.6+) or MyISAM.

## Column Type Reference

Common column types for WordPress custom tables:

| Use Case | Column Definition | Format |
|----------|------------------|--------|
| Primary key | `bigint(20) unsigned NOT NULL AUTO_INCREMENT` | `%d` |
| Foreign key | `bigint(20) unsigned NOT NULL DEFAULT 0` | `%d` |
| Money | `decimal(10,2) NOT NULL DEFAULT 0.00` | `%f` |
| Short string | `varchar(255) NOT NULL DEFAULT ''` | `%s` |
| Status/enum | `varchar(20) NOT NULL DEFAULT 'pending'` | `%s` |
| Long text | `longtext NOT NULL DEFAULT ''` | `%s` |
| Boolean | `tinyint(1) NOT NULL DEFAULT 0` | `%d` |
| Counter | `int(11) NOT NULL DEFAULT 0` | `%d` |
| Datetime | `datetime NOT NULL DEFAULT '0000-00-00 00:00:00'` | `%s` |
| IP address | `varchar(45) NOT NULL DEFAULT ''` | `%s` |
| UUID | `char(36) NOT NULL DEFAULT ''` | `%s` |
| JSON data | `longtext NOT NULL DEFAULT ''` | `%s` |
