# PHPUnit + WordPress Reference

## Full Bootstrap Setup

### `tests/bootstrap.php`

```php
<?php
/**
 * PHPUnit bootstrap file.
 *
 * Loads the WordPress test suite and the plugin under test.
 */

// Composer autoloader (if the plugin uses one).
if ( file_exists( dirname( __DIR__ ) . '/vendor/autoload.php' ) ) {
    require_once dirname( __DIR__ ) . '/vendor/autoload.php';
}

// Resolve the WordPress test library directory.
$_tests_dir = getenv( 'WP_TESTS_DIR' );

if ( ! $_tests_dir ) {
    // Check common locations.
    $candidates = [
        rtrim( sys_get_temp_dir(), '/\\' ) . '/wordpress-tests-lib',
        getenv( 'HOME' ) . '/.wp-tests/wordpress-tests-lib',
        '/tmp/wordpress-tests-lib',
    ];

    foreach ( $candidates as $candidate ) {
        if ( file_exists( $candidate . '/includes/functions.php' ) ) {
            $_tests_dir = $candidate;
            break;
        }
    }
}

if ( ! $_tests_dir || ! file_exists( "{$_tests_dir}/includes/functions.php" ) ) {
    echo "Error: Could not find the WordPress test suite." . PHP_EOL;
    echo "Set WP_TESTS_DIR or run: bin/install-wp-tests.sh" . PHP_EOL;
    exit( 1 );
}

// Access to tests_add_filter().
require_once "{$_tests_dir}/includes/functions.php";

/**
 * Load the plugin before WordPress finishes loading.
 */
function _manually_load_plugin() {
    // Load any plugin dependencies first.
    // require dirname( dirname( __FILE__ ) ) . '/../woocommerce/woocommerce.php';

    // Load the plugin under test.
    require dirname( dirname( __FILE__ ) ) . '/my-plugin.php';
}
tests_add_filter( 'muplugins_loaded', '_manually_load_plugin' );

// Boot the WP testing environment.
require "{$_tests_dir}/includes/bootstrap.php";
```

### Loading WooCommerce in Bootstrap

When your plugin depends on WooCommerce, load it before your plugin:

```php
function _manually_load_plugin() {
    // Determine WooCommerce path.
    $wc_dir = getenv( 'WC_DIR' );
    if ( ! $wc_dir ) {
        $wc_dir = dirname( dirname( dirname( __FILE__ ) ) ) . '/woocommerce';
    }

    require $wc_dir . '/woocommerce.php';

    // Now load your plugin.
    require dirname( dirname( __FILE__ ) ) . '/my-wc-extension.php';
}
tests_add_filter( 'muplugins_loaded', '_manually_load_plugin' );
```

---

## phpunit.xml.dist Template

```xml
<?xml version="1.0"?>
<phpunit
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:noNamespaceSchemaLocation="https://schema.phpunit.de/9.6/phpunit.xsd"
    bootstrap="tests/bootstrap.php"
    backupGlobals="false"
    backupStaticAttributes="false"
    colors="true"
    convertErrorsToExceptions="true"
    convertNoticesToExceptions="true"
    convertWarningsToExceptions="true"
    verbose="true"
>
    <testsuites>
        <testsuite name="unit">
            <directory prefix="test-" suffix=".php">./tests/unit/</directory>
        </testsuite>
        <testsuite name="integration">
            <directory prefix="test-" suffix=".php">./tests/integration/</directory>
        </testsuite>
    </testsuites>

    <coverage processUncoveredFiles="true">
        <include>
            <directory suffix=".php">./includes</directory>
            <directory suffix=".php">./src</directory>
        </include>
        <exclude>
            <directory suffix=".php">./vendor</directory>
            <directory suffix=".php">./tests</directory>
            <directory suffix=".php">./node_modules</directory>
        </exclude>
        <report>
            <clover outputFile="tests/coverage/clover.xml"/>
            <html outputDirectory="tests/coverage/html"/>
            <text outputFile="php://stdout" showOnlySummary="true"/>
        </report>
    </coverage>

    <php>
        <env name="WP_TESTS_DOMAIN" value="example.org"/>
        <env name="WP_TESTS_EMAIL" value="admin@example.org"/>
        <env name="WP_TESTS_TITLE" value="Test Blog"/>
        <env name="WP_PHP_BINARY" value="php"/>
    </php>

    <groups>
        <exclude>
            <group>slow</group>
            <group>external</group>
        </exclude>
    </groups>
</phpunit>
```

Run with coverage:

```bash
phpunit --coverage-html tests/coverage/html
```

Run excluding slow tests:

```bash
phpunit --exclude-group slow
```

---

## WP_UnitTestCase Methods Reference

### setUp and tearDown

```php
<?php

class Test_Example extends WP_UnitTestCase {

    /**
     * Runs before each test method.
     * Always call parent::setUp() first.
     */
    public function setUp(): void {
        parent::setUp();

        // Set up test fixtures.
        $this->admin_user = $this->factory->user->create( [ 'role' => 'administrator' ] );
        $this->test_post  = $this->factory->post->create_and_get( [
            'post_title'  => 'Test Post',
            'post_status' => 'publish',
        ] );
    }

    /**
     * Runs after each test method.
     * Always call parent::tearDown() last.
     */
    public function tearDown(): void {
        // Clean up non-database resources (globals, filters you added, etc.).
        unset( $GLOBALS['my_plugin_global'] );

        parent::tearDown();
    }

    /**
     * Runs once before any test in this class.
     */
    public static function setUpBeforeClass(): void {
        parent::setUpBeforeClass();
        // Expensive one-time setup (e.g., creating a shared fixture).
    }

    /**
     * Runs once after all tests in this class.
     */
    public static function tearDownAfterClass(): void {
        parent::tearDownAfterClass();
    }
}
```

### assertWPError

```php
public function test_invalid_input_returns_wp_error() {
    $result = my_plugin_process_data( '' );

    $this->assertWPError( $result );
    $this->assertSame( 'invalid_input', $result->get_error_code() );
    $this->assertSame( 'Input cannot be empty.', $result->get_error_message() );
}

public function test_valid_input_does_not_return_error() {
    $result = my_plugin_process_data( 'valid data' );

    $this->assertNotWPError( $result );
}
```

### go_to

Simulates navigating to a URL. Sets up query variables, the main query, and conditional tags.

```php
public function test_single_post_template_logic() {
    $post_id = $this->factory->post->create( [
        'post_title'  => 'Hello World',
        'post_status' => 'publish',
    ] );

    $this->go_to( get_permalink( $post_id ) );

    $this->assertTrue( is_single() );
    $this->assertFalse( is_page() );
    $this->assertQueryTrue( 'is_single', 'is_singular' );
}

public function test_archive_page() {
    $this->factory->post->create_many( 5, [
        'post_status' => 'publish',
    ] );

    $this->go_to( home_url( '/' ) );

    $this->assertTrue( is_home() );
    $this->assertFalse( is_single() );
}

public function test_custom_post_type_archive() {
    $this->factory->post->create_many( 3, [
        'post_type'   => 'portfolio',
        'post_status' => 'publish',
    ] );

    $this->go_to( get_post_type_archive_link( 'portfolio' ) );

    $this->assertTrue( is_post_type_archive( 'portfolio' ) );
}

public function test_category_archive() {
    $cat_id = $this->factory->term->create( [
        'taxonomy' => 'category',
        'name'     => 'News',
    ] );

    $this->factory->post->create( [
        'post_status'   => 'publish',
        'post_category' => [ $cat_id ],
    ] );

    $this->go_to( get_term_link( $cat_id ) );

    $this->assertTrue( is_category() );
    $this->assertTrue( is_category( 'News' ) );
}
```

### set_current_user / wp_set_current_user

```php
public function test_admin_can_edit_settings() {
    $admin_id = $this->factory->user->create( [ 'role' => 'administrator' ] );
    wp_set_current_user( $admin_id );

    $this->assertTrue( current_user_can( 'manage_options' ) );
}

public function test_subscriber_cannot_edit_posts() {
    $subscriber_id = $this->factory->user->create( [ 'role' => 'subscriber' ] );
    wp_set_current_user( $subscriber_id );

    $this->assertFalse( current_user_can( 'edit_posts' ) );
}

public function test_custom_capability() {
    $editor_id = $this->factory->user->create( [ 'role' => 'editor' ] );
    $user      = get_user_by( 'id', $editor_id );
    $user->add_cap( 'my_plugin_manage' );

    wp_set_current_user( $editor_id );

    $this->assertTrue( current_user_can( 'my_plugin_manage' ) );
}
```

---

## Factory Methods Deep Dive

### Posts: `$this->factory->post`

```php
<?php

class Test_Post_Factory extends WP_UnitTestCase {

    /**
     * create() returns the post ID.
     */
    public function test_create_returns_id() {
        $post_id = $this->factory->post->create();

        $this->assertIsInt( $post_id );
        $this->assertGreaterThan( 0, $post_id );
    }

    /**
     * create_and_get() returns the full WP_Post object.
     */
    public function test_create_and_get_returns_object() {
        $post = $this->factory->post->create_and_get( [
            'post_title'   => 'My Test Post',
            'post_content' => 'Test content here.',
            'post_status'  => 'publish',
            'post_type'    => 'post',
            'post_author'  => $this->factory->user->create( [ 'role' => 'editor' ] ),
        ] );

        $this->assertInstanceOf( WP_Post::class, $post );
        $this->assertSame( 'My Test Post', $post->post_title );
        $this->assertSame( 'publish', $post->post_status );
    }

    /**
     * create_many() returns an array of post IDs.
     */
    public function test_create_many() {
        $post_ids = $this->factory->post->create_many( 5, [
            'post_type'   => 'post',
            'post_status' => 'publish',
        ] );

        $this->assertCount( 5, $post_ids );

        foreach ( $post_ids as $id ) {
            $this->assertSame( 'publish', get_post_status( $id ) );
        }
    }

    /**
     * Creating posts with meta data.
     */
    public function test_create_with_meta() {
        $post_id = $this->factory->post->create( [
            'post_title' => 'Post With Meta',
            'meta_input' => [
                'custom_field'  => 'custom_value',
                'another_field' => 42,
            ],
        ] );

        $this->assertSame( 'custom_value', get_post_meta( $post_id, 'custom_field', true ) );
        $this->assertSame( '42', get_post_meta( $post_id, 'another_field', true ) );
    }

    /**
     * Creating custom post types.
     */
    public function test_create_custom_post_type() {
        $post_id = $this->factory->post->create( [
            'post_type'   => 'portfolio',
            'post_title'  => 'My Project',
            'post_status' => 'publish',
        ] );

        $post = get_post( $post_id );
        $this->assertSame( 'portfolio', $post->post_type );
    }
}
```

### Users: `$this->factory->user`

```php
<?php

class Test_User_Factory extends WP_UnitTestCase {

    public function test_create_administrator() {
        $user_id = $this->factory->user->create( [
            'role'       => 'administrator',
            'user_login' => 'testadmin',
            'user_email' => 'admin@example.org',
            'first_name' => 'Test',
            'last_name'  => 'Admin',
        ] );

        $user = get_user_by( 'id', $user_id );

        $this->assertContains( 'administrator', $user->roles );
        $this->assertSame( 'testadmin', $user->user_login );
        $this->assertSame( 'Test', $user->first_name );
    }

    public function test_create_user_with_each_role() {
        $roles = [ 'subscriber', 'contributor', 'author', 'editor', 'administrator' ];

        foreach ( $roles as $role ) {
            $user_id = $this->factory->user->create( [ 'role' => $role ] );
            $user    = get_user_by( 'id', $user_id );

            $this->assertContains( $role, $user->roles );
        }
    }

    public function test_create_user_with_meta() {
        $user_id = $this->factory->user->create( [ 'role' => 'subscriber' ] );

        update_user_meta( $user_id, 'my_plugin_preference', 'dark_mode' );

        $this->assertSame( 'dark_mode', get_user_meta( $user_id, 'my_plugin_preference', true ) );
    }

    public function test_create_many_users() {
        $user_ids = $this->factory->user->create_many( 10, [ 'role' => 'subscriber' ] );

        $this->assertCount( 10, $user_ids );
    }
}
```

### Terms: `$this->factory->term`

```php
<?php

class Test_Term_Factory extends WP_UnitTestCase {

    public function test_create_category() {
        $term_id = $this->factory->term->create( [
            'taxonomy' => 'category',
            'name'     => 'Technology',
            'slug'     => 'technology',
        ] );

        $term = get_term( $term_id, 'category' );

        $this->assertSame( 'Technology', $term->name );
        $this->assertSame( 'technology', $term->slug );
    }

    public function test_create_tag() {
        $term_id = $this->factory->term->create( [
            'taxonomy' => 'post_tag',
            'name'     => 'PHP',
        ] );

        $term = get_term( $term_id, 'post_tag' );

        $this->assertSame( 'PHP', $term->name );
    }

    public function test_create_hierarchical_terms() {
        $parent_id = $this->factory->term->create( [
            'taxonomy' => 'category',
            'name'     => 'Parent Category',
        ] );

        $child_id = $this->factory->term->create( [
            'taxonomy' => 'category',
            'name'     => 'Child Category',
            'parent'   => $parent_id,
        ] );

        $child = get_term( $child_id, 'category' );

        $this->assertSame( $parent_id, $child->parent );
    }

    public function test_create_custom_taxonomy_term() {
        // Assumes 'portfolio_category' taxonomy is registered by the plugin.
        $term_id = $this->factory->term->create( [
            'taxonomy' => 'portfolio_category',
            'name'     => 'Web Design',
        ] );

        $term = get_term( $term_id, 'portfolio_category' );

        $this->assertSame( 'Web Design', $term->name );
    }

    public function test_assign_term_to_post() {
        $post_id = $this->factory->post->create();
        $term_id = $this->factory->term->create( [
            'taxonomy' => 'category',
            'name'     => 'Tutorials',
        ] );

        wp_set_object_terms( $post_id, [ $term_id ], 'category' );

        $terms = wp_get_object_terms( $post_id, 'category', [ 'fields' => 'ids' ] );

        $this->assertContains( $term_id, $terms );
    }
}
```

### Comments: `$this->factory->comment`

```php
<?php

class Test_Comment_Factory extends WP_UnitTestCase {

    public function test_create_comment() {
        $post_id    = $this->factory->post->create();
        $comment_id = $this->factory->comment->create( [
            'comment_post_ID' => $post_id,
            'comment_content' => 'Great post!',
            'comment_author'  => 'Test User',
            'user_id'         => 0,
        ] );

        $comment = get_comment( $comment_id );

        $this->assertSame( 'Great post!', $comment->comment_content );
        $this->assertEquals( $post_id, $comment->comment_post_ID );
    }

    public function test_create_approved_comment() {
        $post_id    = $this->factory->post->create();
        $comment_id = $this->factory->comment->create( [
            'comment_post_ID'  => $post_id,
            'comment_approved' => '1',
        ] );

        $comment = get_comment( $comment_id );

        $this->assertSame( '1', $comment->comment_approved );
    }

    public function test_create_many_comments() {
        $post_id     = $this->factory->post->create();
        $comment_ids = $this->factory->comment->create_many( 5, [
            'comment_post_ID'  => $post_id,
            'comment_approved' => '1',
        ] );

        $this->assertCount( 5, $comment_ids );

        $count = get_comments_number( $post_id );
        $this->assertEquals( 5, $count );
    }

    public function test_create_threaded_comments() {
        $post_id   = $this->factory->post->create();
        $parent_id = $this->factory->comment->create( [
            'comment_post_ID' => $post_id,
            'comment_content' => 'Parent comment',
        ] );

        $reply_id = $this->factory->comment->create( [
            'comment_post_ID' => $post_id,
            'comment_parent'  => $parent_id,
            'comment_content' => 'Reply to parent',
        ] );

        $reply = get_comment( $reply_id );

        $this->assertEquals( $parent_id, $reply->comment_parent );
    }
}
```

### Attachments: `$this->factory->attachment`

```php
<?php

class Test_Attachment_Factory extends WP_UnitTestCase {

    /**
     * Create an attachment from a real file.
     * Requires a test image in your tests/data/ directory.
     */
    public function test_create_upload_object() {
        // Path to a test image bundled with your tests.
        $test_image = dirname( __FILE__ ) . '/data/test-image.jpg';

        // create_upload_object() copies the file into the uploads directory
        // and creates the attachment post + metadata.
        $attachment_id = $this->factory->attachment->create_upload_object( $test_image );

        $this->assertGreaterThan( 0, $attachment_id );
        $this->assertSame( 'attachment', get_post_type( $attachment_id ) );

        $metadata = wp_get_attachment_metadata( $attachment_id );
        $this->assertArrayHasKey( 'width', $metadata );
        $this->assertArrayHasKey( 'height', $metadata );
    }

    /**
     * Create a simple attachment without uploading a real file.
     */
    public function test_create_attachment_stub() {
        $attachment_id = $this->factory->attachment->create( [
            'post_mime_type' => 'image/jpeg',
            'post_title'     => 'Test Image',
            'post_status'    => 'inherit',
        ] );

        $this->assertSame( 'image/jpeg', get_post_mime_type( $attachment_id ) );
    }

    /**
     * Set a post thumbnail (featured image).
     */
    public function test_set_featured_image() {
        $post_id       = $this->factory->post->create();
        $attachment_id = $this->factory->attachment->create( [
            'post_mime_type' => 'image/png',
            'post_parent'    => $post_id,
        ] );

        set_post_thumbnail( $post_id, $attachment_id );

        $this->assertTrue( has_post_thumbnail( $post_id ) );
        $this->assertEquals( $attachment_id, get_post_thumbnail_id( $post_id ) );
    }
}
```

---

## Testing REST Endpoints Step-by-Step

### Registering Routes in setUp

```php
<?php

class Test_REST_Items_Controller extends WP_UnitTestCase {

    /**
     * @var WP_REST_Server
     */
    protected $server;

    public function setUp(): void {
        parent::setUp();

        // Initialize the REST server.
        global $wp_rest_server;
        $this->server = $wp_rest_server = new WP_REST_Server();

        // Trigger route registration.
        do_action( 'rest_api_init' );
    }

    public function tearDown(): void {
        global $wp_rest_server;
        $wp_rest_server = null;

        parent::tearDown();
    }
```

### Creating Requests and Dispatching

```php
    public function test_get_items() {
        // Arrange: create test data.
        $this->factory->post->create_many( 3, [
            'post_type'   => 'my_item',
            'post_status' => 'publish',
        ] );

        // Act: build and dispatch the request.
        $request = new WP_REST_Request( 'GET', '/my-plugin/v1/items' );
        $request->set_query_params( [
            'per_page' => 10,
            'page'     => 1,
        ] );

        $response = $this->server->dispatch( $request );

        // Assert: check status and body.
        $this->assertSame( 200, $response->get_status() );

        $data = $response->get_data();
        $this->assertCount( 3, $data );
    }

    public function test_get_single_item() {
        $post_id = $this->factory->post->create( [
            'post_type'   => 'my_item',
            'post_title'  => 'Specific Item',
            'post_status' => 'publish',
        ] );

        $request  = new WP_REST_Request( 'GET', '/my-plugin/v1/items/' . $post_id );
        $response = $this->server->dispatch( $request );

        $this->assertSame( 200, $response->get_status() );

        $data = $response->get_data();
        $this->assertSame( 'Specific Item', $data['title'] );
    }
```

### POST Requests with Body Parameters

```php
    public function test_create_item() {
        $admin_id = $this->factory->user->create( [ 'role' => 'administrator' ] );
        wp_set_current_user( $admin_id );

        $request = new WP_REST_Request( 'POST', '/my-plugin/v1/items' );
        $request->set_header( 'Content-Type', 'application/json' );
        $request->set_body( wp_json_encode( [
            'title'   => 'Created via REST',
            'content' => 'Body text here.',
            'status'  => 'publish',
        ] ) );

        $response = $this->server->dispatch( $request );

        $this->assertSame( 201, $response->get_status() );

        $data = $response->get_data();
        $this->assertSame( 'Created via REST', $data['title'] );
        $this->assertArrayHasKey( 'id', $data );
    }
```

### Asserting Response Headers

```php
    public function test_pagination_headers() {
        $this->factory->post->create_many( 25, [
            'post_type'   => 'my_item',
            'post_status' => 'publish',
        ] );

        $request = new WP_REST_Request( 'GET', '/my-plugin/v1/items' );
        $request->set_query_params( [ 'per_page' => 10 ] );

        $response = $this->server->dispatch( $request );
        $headers  = $response->get_headers();

        $this->assertSame( 200, $response->get_status() );
        $this->assertSame( '25', $headers['X-WP-Total'] );
        $this->assertSame( '3', $headers['X-WP-TotalPages'] );
    }
```

### Testing Validation Errors

```php
    public function test_create_item_validation_error() {
        $admin_id = $this->factory->user->create( [ 'role' => 'administrator' ] );
        wp_set_current_user( $admin_id );

        // Missing required 'title' field.
        $request = new WP_REST_Request( 'POST', '/my-plugin/v1/items' );
        $request->set_body_params( [
            'content' => 'No title provided.',
        ] );

        $response = $this->server->dispatch( $request );

        $this->assertSame( 400, $response->get_status() );

        $data = $response->get_data();
        $this->assertSame( 'rest_missing_callback_param', $data['code'] );
    }
```

### Using rest_do_request()

An alternative to `$this->server->dispatch()`:

```php
    public function test_using_rest_do_request() {
        $request  = new WP_REST_Request( 'GET', '/my-plugin/v1/items' );
        $response = rest_do_request( $request );

        $this->assertSame( 200, $response->get_status() );
    }
}
```

---

## Testing Hooks and Filters

### Tracking Callback Execution with Counters

```php
<?php

class Test_Hook_Tracking extends WP_UnitTestCase {

    public function test_action_callback_called_expected_times() {
        $call_count = 0;

        add_action( 'my_plugin_item_saved', function ( $item_id ) use ( &$call_count ) {
            $call_count++;
        } );

        // Trigger the action three times (simulating three saves).
        do_action( 'my_plugin_item_saved', 1 );
        do_action( 'my_plugin_item_saved', 2 );
        do_action( 'my_plugin_item_saved', 3 );

        $this->assertSame( 3, $call_count );
    }

    public function test_action_receives_correct_arguments() {
        $received_args = [];

        add_action( 'my_plugin_item_saved', function ( $item_id, $data ) use ( &$received_args ) {
            $received_args[] = [
                'item_id' => $item_id,
                'data'    => $data,
            ];
        }, 10, 2 );

        do_action( 'my_plugin_item_saved', 42, [ 'title' => 'Updated' ] );

        $this->assertCount( 1, $received_args );
        $this->assertSame( 42, $received_args[0]['item_id'] );
        $this->assertSame( 'Updated', $received_args[0]['data']['title'] );
    }
```

### Asserting Filter Modifies Data

```php
    public function test_filter_modifies_title() {
        // The plugin adds a prefix to portfolio titles.
        $post_id = $this->factory->post->create( [
            'post_type'  => 'portfolio',
            'post_title' => 'My Project',
        ] );

        $this->go_to( get_permalink( $post_id ) );

        $filtered_title = apply_filters( 'the_title', 'My Project', $post_id );

        // Plugin prepends "Portfolio: " to portfolio post titles.
        $this->assertSame( 'Portfolio: My Project', $filtered_title );
    }

    public function test_filter_chain_order() {
        // Register two filters at different priorities.
        add_filter( 'my_plugin_output', function ( $value ) {
            return $value . '-first';
        }, 10 );

        add_filter( 'my_plugin_output', function ( $value ) {
            return $value . '-second';
        }, 20 );

        $result = apply_filters( 'my_plugin_output', 'start' );

        $this->assertSame( 'start-first-second', $result );
    }
```

### Testing Priority and Removal

```php
    public function test_filter_priority() {
        $callback = function ( $value ) {
            return $value . '-modified';
        };

        add_filter( 'my_plugin_output', $callback, 15 );

        // has_filter returns the priority if found, false otherwise.
        $this->assertSame( 15, has_filter( 'my_plugin_output', $callback ) );
    }

    public function test_remove_filter() {
        $callback = function ( $value ) {
            return $value . '-unwanted';
        };

        add_filter( 'my_plugin_output', $callback, 10 );

        // Verify it was added.
        $this->assertSame( 10, has_filter( 'my_plugin_output', $callback ) );

        // Remove it.
        remove_filter( 'my_plugin_output', $callback, 10 );

        // Confirm removal.
        $this->assertFalse( has_filter( 'my_plugin_output', $callback ) );

        // Confirm the filter no longer modifies output.
        $result = apply_filters( 'my_plugin_output', 'original' );
        $this->assertSame( 'original', $result );
    }

    public function test_remove_all_filters() {
        add_filter( 'my_plugin_output', '__return_empty_string', 10 );
        add_filter( 'my_plugin_output', '__return_false', 20 );

        remove_all_filters( 'my_plugin_output' );

        $result = apply_filters( 'my_plugin_output', 'untouched' );
        $this->assertSame( 'untouched', $result );
    }
}
```

---

## Mocking HTTP with pre_http_request

### Full Example: Intercepting Specific URLs

```php
<?php

class Test_External_API extends WP_UnitTestCase {

    private $http_filter;

    public function setUp(): void {
        parent::setUp();

        // Register the HTTP mock.
        $this->http_filter = function ( $preempt, $parsed_args, $url ) {
            // Mock the weather API.
            if ( preg_match( '#api\.weather\.com/v1/current#', $url ) ) {
                return $this->mock_http_response( 200, [
                    'temperature' => 72,
                    'condition'   => 'sunny',
                    'city'        => 'Portland',
                ] );
            }

            // Mock a user profile endpoint.
            if ( preg_match( '#api\.example\.com/users/(\d+)#', $url, $matches ) ) {
                return $this->mock_http_response( 200, [
                    'id'   => (int) $matches[1],
                    'name' => 'Test User ' . $matches[1],
                ] );
            }

            // Mock a 404 for unknown endpoints.
            if ( strpos( $url, 'api.example.com' ) !== false ) {
                return $this->mock_http_response( 404, [
                    'error' => 'Not found',
                ] );
            }

            // Let other requests through (or return $preempt to block all).
            return $preempt;
        };

        add_filter( 'pre_http_request', $this->http_filter, 10, 3 );
    }

    public function tearDown(): void {
        remove_filter( 'pre_http_request', $this->http_filter );
        parent::tearDown();
    }

    /**
     * Helper to build a mock HTTP response array.
     */
    private function mock_http_response( int $status_code, array $body, array $headers = [] ): array {
        return [
            'headers'  => new WpOrg\Requests\Utility\CaseInsensitiveDictionary( array_merge(
                [ 'content-type' => 'application/json' ],
                $headers
            ) ),
            'body'     => wp_json_encode( $body ),
            'response' => [
                'code'    => $status_code,
                'message' => $status_code === 200 ? 'OK' : 'Error',
            ],
            'cookies'  => [],
            'filename' => '',
        ];
    }

    public function test_fetch_weather_data() {
        $weather = my_plugin_get_weather( 'Portland' );

        $this->assertSame( 72, $weather['temperature'] );
        $this->assertSame( 'sunny', $weather['condition'] );
    }

    public function test_fetch_user_profile() {
        $user = my_plugin_get_user_profile( 42 );

        $this->assertSame( 42, $user['id'] );
        $this->assertSame( 'Test User 42', $user['name'] );
    }

    public function test_api_returns_not_found() {
        $result = my_plugin_get_user_profile( 99999 );

        // Depending on your code, this might return WP_Error or null.
        $this->assertWPError( $result );
        $this->assertSame( 'api_not_found', $result->get_error_code() );
    }
}
```

### Returning Mock Responses with Custom Headers

```php
public function test_rate_limit_header_handling() {
    add_filter( 'pre_http_request', function ( $preempt, $args, $url ) {
        if ( strpos( $url, 'api.example.com' ) !== false ) {
            return [
                'headers'  => new WpOrg\Requests\Utility\CaseInsensitiveDictionary( [
                    'content-type'          => 'application/json',
                    'x-ratelimit-limit'     => '100',
                    'x-ratelimit-remaining' => '0',
                    'retry-after'           => '60',
                ] ),
                'body'     => wp_json_encode( [ 'error' => 'Rate limit exceeded' ] ),
                'response' => [
                    'code'    => 429,
                    'message' => 'Too Many Requests',
                ],
                'cookies'  => [],
                'filename' => '',
            ];
        }
        return $preempt;
    }, 10, 3 );

    $result = my_plugin_api_call( '/data' );

    // Verify the plugin handles rate limiting gracefully.
    $this->assertWPError( $result );
    $this->assertSame( 'rate_limited', $result->get_error_code() );
}
```

### Testing Error Handling for Failed Requests

```php
public function test_handles_connection_timeout() {
    add_filter( 'pre_http_request', function () {
        return new WP_Error( 'http_request_failed', 'Connection timed out' );
    } );

    $result = my_plugin_fetch_remote_data();

    $this->assertWPError( $result );
    $this->assertSame( 'http_request_failed', $result->get_error_code() );
}

public function test_handles_invalid_json_response() {
    add_filter( 'pre_http_request', function () {
        return [
            'headers'  => new WpOrg\Requests\Utility\CaseInsensitiveDictionary(),
            'body'     => 'not valid json{{{',
            'response' => [ 'code' => 200, 'message' => 'OK' ],
            'cookies'  => [],
            'filename' => '',
        ];
    } );

    $result = my_plugin_fetch_remote_data();

    $this->assertWPError( $result );
    $this->assertSame( 'json_decode_error', $result->get_error_code() );
}

public function test_handles_500_server_error() {
    add_filter( 'pre_http_request', function ( $preempt, $args, $url ) {
        if ( strpos( $url, 'api.example.com' ) !== false ) {
            return [
                'headers'  => new WpOrg\Requests\Utility\CaseInsensitiveDictionary(),
                'body'     => wp_json_encode( [ 'error' => 'Internal Server Error' ] ),
                'response' => [ 'code' => 500, 'message' => 'Internal Server Error' ],
                'cookies'  => [],
                'filename' => '',
            ];
        }
        return $preempt;
    }, 10, 3 );

    $result = my_plugin_fetch_remote_data();

    $this->assertWPError( $result );
}

public function test_retries_on_transient_failure() {
    $attempt = 0;

    add_filter( 'pre_http_request', function () use ( &$attempt ) {
        $attempt++;

        // Fail the first request, succeed the second.
        if ( $attempt === 1 ) {
            return new WP_Error( 'http_request_failed', 'Temporary failure' );
        }

        return [
            'headers'  => new WpOrg\Requests\Utility\CaseInsensitiveDictionary(),
            'body'     => wp_json_encode( [ 'data' => 'success' ] ),
            'response' => [ 'code' => 200, 'message' => 'OK' ],
            'cookies'  => [],
            'filename' => '',
        ];
    } );

    // Assuming the plugin retries once on failure.
    $result = my_plugin_fetch_with_retry();

    $this->assertNotWPError( $result );
    $this->assertSame( 'success', $result['data'] );
    $this->assertSame( 2, $attempt );
}
```

---

## wp-env Setup for Test Environment

### `.wp-env.json`

```json
{
    "core": null,
    "phpVersion": "8.2",
    "plugins": [ "." ],
    "themes": [],
    "mappings": {
        "wp-content/mu-plugins": "./tests/mu-plugins"
    },
    "config": {
        "WP_DEBUG": true,
        "WP_DEBUG_LOG": true,
        "SCRIPT_DEBUG": true
    },
    "env": {
        "tests": {
            "phpVersion": "8.2",
            "config": {
                "WP_DEBUG": true,
                "WP_TESTS_DOMAIN": "localhost",
                "WP_TESTS_EMAIL": "admin@example.org",
                "WP_TESTS_TITLE": "Test Blog"
            }
        }
    }
}
```

### Starting and Running Tests

```bash
# Install wp-env globally (one time).
pnpm add -g @wordpress/env

# Start the environment (WordPress + test suite containers).
npx wp-env start

# Run PHPUnit inside the test environment.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit

# Run a specific test suite.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit --testsuite unit

# Run a specific test file.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit tests/integration/test-rest-api.php

# Run a specific test method.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit --filter test_get_items

# Run tests with a specific group.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit --group rest-api

# Generate code coverage.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit --coverage-text

# Stop the environment when done.
npx wp-env stop

# Destroy and recreate (clean slate).
npx wp-env destroy
npx wp-env start
```

### Accessing the Test WordPress Instance

```bash
# Run WP-CLI commands in the test environment.
npx wp-env run tests-cli wp option get siteurl
npx wp-env run tests-cli wp plugin list
npx wp-env run tests-cli wp db query "SELECT COUNT(*) FROM wp_posts"
```

### Debugging Failed Tests

```bash
# Check PHP error logs.
npx wp-env run tests-cli cat /var/www/html/wp-content/debug.log

# Open an interactive shell in the test container.
npx wp-env run tests-cli bash

# Run tests with verbose output.
npx wp-env run tests-cli --env-cwd=wp-content/plugins/my-plugin phpunit --verbose --debug
```

### Alternative: bin/install-wp-tests.sh (Without wp-env)

If you prefer not to use wp-env, the classic approach uses a shell script to download the WordPress test suite:

```bash
#!/usr/bin/env bash
#
# Usage: bin/install-wp-tests.sh <db-name> <db-user> <db-pass> [db-host] [wp-version]
#
# Example:
#   bin/install-wp-tests.sh wp_tests root '' localhost latest

DB_NAME=$1
DB_USER=$2
DB_PASS=$3
DB_HOST=${4-localhost}
WP_VERSION=${5-latest}
WP_TESTS_DIR=${WP_TESTS_DIR-/tmp/wordpress-tests-lib}
WP_CORE_DIR=${WP_CORE_DIR-/tmp/wordpress}

# Download WordPress core.
mkdir -p "$WP_CORE_DIR"
wget -nv -O /tmp/wordpress.tar.gz \
    "https://wordpress.org/wordpress-${WP_VERSION}.tar.gz"
tar --strip-components=1 -zxf /tmp/wordpress.tar.gz -C "$WP_CORE_DIR"

# Download the test suite.
mkdir -p "$WP_TESTS_DIR"
svn co --quiet \
    "https://develop.svn.wordpress.org/tags/${WP_VERSION}/tests/phpunit/includes/" \
    "$WP_TESTS_DIR/includes"
svn co --quiet \
    "https://develop.svn.wordpress.org/tags/${WP_VERSION}/tests/phpunit/data/" \
    "$WP_TESTS_DIR/data"

# Create wp-tests-config.php
cat > "$WP_TESTS_DIR/wp-tests-config.php" <<EOF
<?php
define( 'ABSPATH', '${WP_CORE_DIR}/' );
define( 'DB_NAME', '${DB_NAME}' );
define( 'DB_USER', '${DB_USER}' );
define( 'DB_PASSWORD', '${DB_PASS}' );
define( 'DB_HOST', '${DB_HOST}' );
define( 'DB_CHARSET', 'utf8' );
define( 'DB_COLLATE', '' );
define( 'WP_TESTS_DOMAIN', 'example.org' );
define( 'WP_TESTS_EMAIL', 'admin@example.org' );
define( 'WP_TESTS_TITLE', 'Test Blog' );
define( 'WP_PHP_BINARY', 'php' );
\$table_prefix = 'wptests_';
EOF
```

Then run:

```bash
bash bin/install-wp-tests.sh wp_tests root '' localhost latest
WP_TESTS_DIR=/tmp/wordpress-tests-lib phpunit
```
