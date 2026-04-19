# WordPress Plugin Patterns

Reference for plugin architecture, custom post types, taxonomies, meta boxes, REST API endpoints, WP-CLI commands, and Settings API.

## Plugin Architecture

### Single-File Plugin (small utilities)

```
myplugin/
├── myplugin.php        # Plugin header + all logic
└── uninstall.php
```

Appropriate only when the plugin is genuinely simple (< ~200 LOC). Use OOP for anything larger.

### Object-Oriented Plugin (Small to Medium)

```
myplugin/
├── myplugin.php                # Header + bootstrap
├── uninstall.php               # Data cleanup on uninstall
├── composer.json               # Autoloading
├── __tests__/                  # Unit tests
├── includes/
│   ├── class-plugin.php        # Main singleton
│   ├── class-post-types.php    # CPT/taxonomy registration
│   ├── class-rest-api.php      # REST endpoints
│   ├── class-settings.php      # Settings API
│   └── class-admin.php         # Admin UI
├── admin/
│   ├── views/                  # PHP templates for admin pages
│   └── assets/
│       ├── css/
│       └── js/
├── public/
│   └── assets/
│       ├── css/
│       └── js/
└── languages/
    └── myplugin.pot
```

### Object-Oriented Plugin (Large / Enterprise)

For plugins with many features, use domain-organized subdirectories under `includes/`:

```
myplugin/
├── myplugin.php                # Header + bootstrap (constants, autoload, activation)
├── uninstall.php
├── composer.json               # PSR-4: "MyPlugin\\": "includes/"
├── phpcs.xml.dist
├── includes/                   # All PHP classes (PSR-4 root)
│   ├── Plugin.php              # Main singleton — wires all modules
│   ├── Admin/                  # Admin UI, settings, menu pages
│   │   ├── Settings.php
│   │   ├── Menu.php
│   │   └── views/              # Admin page templates
│   ├── PostTypes/              # CPT and taxonomy registration
│   │   ├── Event.php
│   │   └── EventCategory.php
│   ├── REST/                   # REST API controllers
│   │   ├── EventController.php
│   │   └── SettingsController.php
│   ├── Database/               # Custom tables, migrations, queries
│   │   ├── Migrator.php
│   │   └── EventTable.php
│   ├── Services/               # Business logic (decoupled from WP)
│   │   ├── ImportService.php
│   │   └── NotificationService.php
│   ├── Integrations/           # Third-party (WooCommerce, ACF, etc.)
│   │   ├── WooCommerce.php
│   │   └── ACF.php
│   ├── Blocks/                 # Gutenberg block PHP registration
│   │   └── EventBlock.php
│   ├── CLI/                    # WP-CLI commands
│   │   └── Commands.php
│   └── Utils/                  # Shared helpers, formatters
│       ├── Formatter.php
│       └── Logger.php
├── admin/                      # Admin CSS/JS
│   ├── css/
│   └── js/
├── public/                     # Frontend CSS/JS
│   ├── css/
│   └── js/
├── src/                        # JS/block source (compiled to build/)
│   └── blocks/
├── build/                      # Compiled output (gitignored)
├── languages/
│   └── myplugin.pot
├── templates/                  # Overridable theme templates
└── tests/
    ├── bootstrap.php
    ├── Unit/
    └── Integration/
```

**Key principles:**
- Organize by domain (Admin, PostTypes, REST, Database), not by file type
- `Services/` holds pure business logic decoupled from WordPress APIs
- `Database/` encapsulates custom table DDL and query builders
- `Utils/` for genuinely shared helpers — don't dump everything here
- Each class has a single responsibility; `Plugin.php` wires them together
- `Integrations/` checks for third-party plugin availability before loading

### Bootstrap Pattern

```php
// myplugin.php
defined( 'ABSPATH' ) || exit;

define( 'MYPLUGIN_VERSION', '1.0.0' );
define( 'MYPLUGIN_FILE',    __FILE__ );
define( 'MYPLUGIN_DIR',     plugin_dir_path( __FILE__ ) );
define( 'MYPLUGIN_URL',     plugin_dir_url( __FILE__ ) );

require_once MYPLUGIN_DIR . 'vendor/autoload.php'; // or manual require

register_activation_hook(   __FILE__, [ 'MyPlugin\Plugin', 'activate' ] );
register_deactivation_hook( __FILE__, [ 'MyPlugin\Plugin', 'deactivate' ] );

add_action( 'plugins_loaded', function (): void {
    MyPlugin\Plugin::get_instance()->init();
} );
```

## Custom Post Types

```php
add_action( 'init', 'myplugin_register_post_types' );
function myplugin_register_post_types(): void {
    $labels = [
        'name'               => _x( 'Products', 'post type general name', 'myplugin' ),
        'singular_name'      => _x( 'Product', 'post type singular name', 'myplugin' ),
        'add_new_item'       => __( 'Add New Product', 'myplugin' ),
        'edit_item'          => __( 'Edit Product', 'myplugin' ),
        'menu_name'          => _x( 'Products', 'admin menu', 'myplugin' ),
    ];

    register_post_type( 'myplugin_product', [
        'labels'              => $labels,
        'public'              => true,
        'hierarchical'        => false,
        'supports'            => [ 'title', 'editor', 'thumbnail', 'excerpt', 'custom-fields' ],
        'rewrite'             => [ 'slug' => 'products', 'with_front' => false ],
        'has_archive'         => 'products',
        'show_in_rest'        => true,        // required for block editor support
        'rest_base'           => 'products',
        'menu_icon'           => 'dashicons-products',
        'capability_type'     => 'post',      // use custom string to get granular caps
        'map_meta_cap'        => true,
    ] );

    // Flush rewrite rules only on activation, not on every init
}
```

After registering a CPT, flush rewrite rules in the activation hook:

```php
public static function activate(): void {
    myplugin_register_post_types();
    flush_rewrite_rules();
}
```

## Custom Taxonomies

```php
add_action( 'init', 'myplugin_register_taxonomies' );
function myplugin_register_taxonomies(): void {
    register_taxonomy( 'myplugin_category', [ 'myplugin_product' ], [
        'labels'            => [
            'name'          => _x( 'Product Categories', 'taxonomy general name', 'myplugin' ),
            'singular_name' => _x( 'Product Category', 'taxonomy singular name', 'myplugin' ),
        ],
        'hierarchical'      => true,          // true = category-like, false = tag-like
        'public'            => true,
        'show_in_rest'      => true,
        'rewrite'           => [ 'slug' => 'product-category' ],
    ] );
}
```

## Meta Boxes

```php
add_action( 'add_meta_boxes', 'myplugin_add_meta_boxes' );
function myplugin_add_meta_boxes(): void {
    add_meta_box(
        'myplugin_product_details',
        __( 'Product Details', 'myplugin' ),
        'myplugin_render_product_details',
        'myplugin_product',
        'normal',   // context: normal, side, advanced
        'high'      // priority: high, core, default, low
    );
}

function myplugin_render_product_details( WP_Post $post ): void {
    wp_nonce_field( 'myplugin_product_details_save', 'myplugin_product_nonce' );
    $price = get_post_meta( $post->ID, '_myplugin_price', true );
    ?>
    <p>
        <label for="myplugin_price"><?php esc_html_e( 'Price', 'myplugin' ); ?></label>
        <input
            type="number"
            id="myplugin_price"
            name="myplugin_price"
            value="<?php echo esc_attr( $price ); ?>"
            step="0.01"
        >
    </p>
    <?php
}

add_action( 'save_post_myplugin_product', 'myplugin_save_product_details', 10, 2 );
function myplugin_save_product_details( int $post_id, WP_Post $post ): void {
    if ( ! isset( $_POST['myplugin_product_nonce'] ) ) return;
    if ( ! wp_verify_nonce( sanitize_text_field( wp_unslash( $_POST['myplugin_product_nonce'] ) ), 'myplugin_product_details_save' ) ) return;
    if ( defined( 'DOING_AUTOSAVE' ) && DOING_AUTOSAVE ) return;
    if ( ! current_user_can( 'edit_post', $post_id ) ) return;

    $price = isset( $_POST['myplugin_price'] ) ? floatval( $_POST['myplugin_price'] ) : 0.0;
    update_post_meta( $post_id, '_myplugin_price', $price );
}
```

For block editor projects, prefer block attributes or Block Bindings over classic meta boxes. Meta boxes still render in the block editor sidebar but feel out of place.

## REST API Endpoints

```php
add_action( 'rest_api_init', 'myplugin_register_routes' );
function myplugin_register_routes(): void {
    register_rest_route( 'myplugin/v1', '/products', [
        [
            'methods'             => WP_REST_Server::READABLE,   // GET
            'callback'            => 'myplugin_get_products',
            'permission_callback' => '__return_true',            // public read
            'args'                => [
                'category' => [
                    'type'              => 'string',
                    'sanitize_callback' => 'sanitize_text_field',
                ],
                'per_page' => [
                    'type'              => 'integer',
                    'default'           => 10,
                    'sanitize_callback' => 'absint',
                ],
            ],
        ],
        [
            'methods'             => WP_REST_Server::CREATABLE,  // POST
            'callback'            => 'myplugin_create_product',
            'permission_callback' => function (): bool {
                return current_user_can( 'edit_posts' );
            },
        ],
    ] );

    register_rest_route( 'myplugin/v1', '/products/(?P<id>\d+)', [
        'methods'             => WP_REST_Server::READABLE,
        'callback'            => 'myplugin_get_product',
        'permission_callback' => '__return_true',
        'args'                => [
            'id' => [ 'type' => 'integer', 'required' => true ],
        ],
    ] );
}

function myplugin_get_products( WP_REST_Request $request ): WP_REST_Response {
    $query = new WP_Query( [
        'post_type'      => 'myplugin_product',
        'posts_per_page' => $request->get_param( 'per_page' ),
        'no_found_rows'  => true,
    ] );

    $products = array_map( function ( WP_Post $post ): array {
        return [
            'id'    => $post->ID,
            'title' => $post->post_title,
            'price' => (float) get_post_meta( $post->ID, '_myplugin_price', true ),
        ];
    }, $query->posts );

    return new WP_REST_Response( $products, 200 );
}
```

Return `WP_Error` for failures:

```php
return new WP_Error( 'myplugin_not_found', __( 'Product not found.', 'myplugin' ), [ 'status' => 404 ] );
```

## Settings API

```php
add_action( 'admin_init', 'myplugin_register_settings' );
function myplugin_register_settings(): void {
    register_setting(
        'myplugin_settings_group',       // option group (used in settings_fields())
        'myplugin_options',              // option name in wp_options
        [
            'type'              => 'array',
            'sanitize_callback' => 'myplugin_sanitize_options',
            'default'           => [ 'api_key' => '', 'enabled' => false ],
        ]
    );

    add_settings_section(
        'myplugin_general',
        __( 'General Settings', 'myplugin' ),
        '__return_false',                // optional section description callback
        'myplugin-settings'              // page slug (used in do_settings_sections())
    );

    add_settings_field(
        'myplugin_api_key',
        __( 'API Key', 'myplugin' ),
        'myplugin_render_api_key_field',
        'myplugin-settings',
        'myplugin_general'
    );
}

function myplugin_sanitize_options( array $input ): array {
    return [
        'api_key' => sanitize_text_field( $input['api_key'] ?? '' ),
        'enabled' => ! empty( $input['enabled'] ),
    ];
}

function myplugin_render_api_key_field(): void {
    $options = get_option( 'myplugin_options', [] );
    echo '<input type="text" name="myplugin_options[api_key]" value="' . esc_attr( $options['api_key'] ?? '' ) . '" class="regular-text">';
}

// Settings page callback
function myplugin_render_settings_page(): void {
    if ( ! current_user_can( 'manage_options' ) ) return;
    ?>
    <div class="wrap">
        <h1><?php echo esc_html( get_admin_page_title() ); ?></h1>
        <form method="post" action="options.php">
            <?php
            settings_fields( 'myplugin_settings_group' );
            do_settings_sections( 'myplugin-settings' );
            submit_button();
            ?>
        </form>
    </div>
    <?php
}
```

## WP-CLI Commands

```php
// Register in functions.php or plugin bootstrap, guarded by WP_CLI constant
if ( defined( 'WP_CLI' ) && WP_CLI ) {
    require_once MYPLUGIN_DIR . 'includes/class-cli.php';
    WP_CLI::add_command( 'myplugin', 'MyPlugin_CLI' );
}

// includes/class-cli.php
/**
 * Manage My Plugin from the command line.
 */
class MyPlugin_CLI {
    /**
     * Import products from a CSV file.
     *
     * ## OPTIONS
     *
     * <file>
     * : Path to the CSV file.
     *
     * [--dry-run]
     * : Preview changes without saving.
     *
     * ## EXAMPLES
     *
     *     wp myplugin import-products products.csv
     *     wp myplugin import-products products.csv --dry-run
     *
     * @when after_wp_load
     */
    public function import_products( array $args, array $assoc_args ): void {
        $file    = $args[0];
        $dry_run = ! empty( $assoc_args['dry-run'] );

        if ( ! file_exists( $file ) ) {
            WP_CLI::error( "File not found: $file" );
        }

        $handle = fopen( $file, 'r' );
        $header = fgetcsv( $handle );
        $count  = 0;

        while ( ( $row = fgetcsv( $handle ) ) !== false ) {
            $data = array_combine( $header, $row );

            if ( ! $dry_run ) {
                wp_insert_post( [
                    'post_type'   => 'myplugin_product',
                    'post_title'  => sanitize_text_field( $data['title'] ),
                    'post_status' => 'publish',
                ] );
            }

            $count++;
            WP_CLI::line( ( $dry_run ? '[DRY RUN] ' : '' ) . "Imported: {$data['title']}" );
        }

        fclose( $handle );
        WP_CLI::success( "Processed $count products." );
    }

    /**
     * Clear plugin transients.
     *
     * @when after_wp_load
     */
    public function clear_cache(): void {
        delete_transient( 'myplugin_expensive_data' );
        WP_CLI::success( 'Cache cleared.' );
    }
}
```

### Useful WP-CLI Commands for Plugin Development

```bash
# Activate/deactivate
wp plugin activate myplugin
wp plugin deactivate myplugin

# Run plugin's custom command
wp myplugin import-products products.csv

# Check for PHP errors
wp plugin install myplugin --activate 2>&1

# Flush rewrite rules (after CPT changes)
wp rewrite flush

# List all options matching a pattern
wp option list --search="myplugin_*"

# Delete plugin options
wp option delete myplugin_options

# List posts of a custom post type
wp post list --post_type=myplugin_product --fields=ID,post_title,post_status

# Run a WP_Query via eval
wp eval 'var_dump( get_posts( ["post_type" => "myplugin_product", "numberposts" => 3] ) );'

# Export posts as JSON
wp post list --post_type=myplugin_product --format=json

# Search-replace in database (safe: creates new tables for inspection first)
wp search-replace 'http://old.example.com' 'https://new.example.com' --dry-run
```

## Scheduled Events (WP-Cron)

```php
register_activation_hook( __FILE__, 'myplugin_schedule_events' );
function myplugin_schedule_events(): void {
    if ( ! wp_next_scheduled( 'myplugin_daily_sync' ) ) {
        wp_schedule_event( time(), 'daily', 'myplugin_daily_sync' );
    }
}

register_deactivation_hook( __FILE__, function (): void {
    wp_clear_scheduled_hook( 'myplugin_daily_sync' );
} );

add_action( 'myplugin_daily_sync', 'myplugin_run_daily_sync' );
function myplugin_run_daily_sync(): void {
    // heavy background work
}

// Custom interval
add_filter( 'cron_schedules', 'myplugin_add_cron_intervals' );
function myplugin_add_cron_intervals( array $schedules ): array {
    $schedules['every_fifteen_minutes'] = [
        'interval' => 15 * MINUTE_IN_SECONDS,
        'display'  => __( 'Every 15 minutes', 'myplugin' ),
    ];
    return $schedules;
}
```

Note: WP-Cron runs on page load by default. For reliability on low-traffic sites, disable it (`DISABLE_WP_CRON = true` in `wp-config.php`) and add a real system cron:

```bash
*/15 * * * * /usr/bin/php /var/www/html/wp-cron.php > /dev/null 2>&1
# Or using WP-CLI:
*/15 * * * * /usr/local/bin/wp --path=/var/www/html cron event run --due-now > /dev/null 2>&1
```
