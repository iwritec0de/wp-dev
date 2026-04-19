# WordPress Security Functions Reference

## Escaping Functions

### esc_html( $text )
Escapes HTML entities for safe output in HTML body.

```php
// CORRECT:
echo '<p>' . esc_html( $user_input ) . '</p>';
echo '<p>' . esc_html__( 'Translatable text', 'textdomain' ) . '</p>';

// WRONG:
echo '<p>' . $user_input . '</p>';
```

### esc_attr( $text )
Escapes for safe output inside HTML attributes.

```php
// CORRECT:
echo '<input type="text" value="' . esc_attr( $value ) . '">';
echo '<div class="' . esc_attr( $class ) . '">';

// WRONG:
echo '<input type="text" value="' . $value . '">';
```

### esc_url( $url, $protocols = null, $_context = 'display' )
Validates and sanitizes URLs for display.

```php
// CORRECT:
echo '<a href="' . esc_url( $url ) . '">Link</a>';
echo '<img src="' . esc_url( $image_url ) . '">';

// WRONG:
echo '<a href="' . $url . '">Link</a>';
```

### esc_url_raw( $url, $protocols = null )
Sanitizes URLs for database storage or redirect (no entity encoding).

```php
// CORRECT — for storage:
update_post_meta( $post_id, '_link', esc_url_raw( $url ) );

// CORRECT — for redirects:
wp_safe_redirect( esc_url_raw( $redirect_url ) );
```

### esc_textarea( $text )
Escapes for output inside `<textarea>` elements.

```php
// CORRECT:
echo '<textarea>' . esc_textarea( $content ) . '</textarea>';
```

### esc_js( $text )
Escapes for inline JavaScript string values.

```php
// CORRECT:
echo '<script>var name = "' . esc_js( $name ) . '";</script>';

// BETTER — use wp_localize_script() or wp_add_inline_script() instead:
wp_localize_script( 'my-script', 'myData', array( 'name' => $name ) );
```

### wp_kses( $string, $allowed_html, $allowed_protocols = array() )
Filters content to only allow specified HTML tags and attributes.

```php
$allowed = array(
    'a'      => array( 'href' => array(), 'title' => array(), 'target' => array() ),
    'br'     => array(),
    'em'     => array(),
    'strong' => array(),
);
echo wp_kses( $user_html, $allowed );
```

### wp_kses_post( $data )
Allows the same HTML tags that are permitted in post content.

```php
echo wp_kses_post( $content );
```

---

## Sanitization Functions

### sanitize_text_field( $str )
Strips tags, removes extra whitespace, strips octets.

```php
$name = sanitize_text_field( wp_unslash( $_POST['name'] ) );
```

### sanitize_textarea_field( $str )
Like `sanitize_text_field()` but preserves newlines.

```php
$bio = sanitize_textarea_field( wp_unslash( $_POST['bio'] ) );
```

### sanitize_email( $email )
Strips characters not valid in an email address.

```php
$email = sanitize_email( $_POST['email'] );
if ( ! is_email( $email ) ) {
    // Invalid email.
}
```

### sanitize_file_name( $filename )
Removes special characters from filenames.

```php
$filename = sanitize_file_name( $_FILES['upload']['name'] );
```

### sanitize_key( $key )
Lowercase alphanumeric + dashes + underscores.

```php
$key = sanitize_key( $_POST['option_key'] );
```

### sanitize_title( $title, $fallback_title = '', $context = 'save' )
Creates a URL-friendly slug.

```php
$slug = sanitize_title( $_POST['title'] );
```

### sanitize_html_class( $class, $fallback = '' )
Strips invalid characters from a CSS class name.

```php
$class = sanitize_html_class( $_POST['css_class'] );
```

### absint( $maybeint )
Returns the absolute integer value (non-negative).

```php
$id = absint( $_GET['post_id'] );
```

### wp_unslash( $value )
Removes WordPress-added slashes from superglobals. **Always use before sanitizing `$_GET/$_POST/$_REQUEST`.**

```php
$raw = wp_unslash( $_POST['field'] );
$clean = sanitize_text_field( $raw );
```

---

## Nonce Functions

### wp_nonce_field( $action, $name = '_wpnonce', $referer = true, $echo = true )
Outputs hidden nonce field in a form.

```php
wp_nonce_field( 'myplugin_save', 'myplugin_nonce' );
```

### wp_create_nonce( $action )
Creates a nonce string (for AJAX, URLs, etc.).

```php
$nonce = wp_create_nonce( 'myplugin_action' );
```

### wp_verify_nonce( $nonce, $action )
Verifies a nonce value. Returns `1` (0-12 hours old), `2` (12-24 hours old), or `false`.

```php
if ( ! wp_verify_nonce( sanitize_text_field( wp_unslash( $_POST['nonce'] ) ), 'myplugin_action' ) ) {
    wp_die( 'Invalid nonce' );
}
```

### check_admin_referer( $action, $query_arg = '_wpnonce' )
Verifies nonce for admin form submissions. Dies on failure.

```php
check_admin_referer( 'myplugin_settings', 'myplugin_settings_nonce' );
```

### check_ajax_referer( $action, $query_arg = false, $die = true )
Verifies nonce for AJAX requests. Checks `$_REQUEST` and HTTP header.

```php
check_ajax_referer( 'myplugin_ajax', 'nonce' );
```

### wp_nonce_url( $actionurl, $action, $name = '_wpnonce' )
Adds nonce to a URL.

```php
$url = wp_nonce_url( admin_url( 'admin.php?action=delete&id=5' ), 'delete_item_5' );
```

---

## Capability Functions

### current_user_can( $capability, ...$args )
Check if the current user has a specific capability.

```php
if ( current_user_can( 'manage_options' ) ) { /* admin-only */ }
if ( current_user_can( 'edit_post', $post_id ) ) { /* can edit this post */ }
```

### Common Capabilities

| Capability | Role | Description |
|-----------|------|-------------|
| `manage_options` | Administrator | Site settings, plugin management |
| `edit_posts` | Contributor+ | Create/edit own posts |
| `publish_posts` | Author+ | Publish own posts |
| `edit_others_posts` | Editor+ | Edit any post |
| `delete_posts` | Contributor+ | Delete own posts |
| `upload_files` | Author+ | Upload media |
| `manage_categories` | Editor+ | Create/edit categories |
| `edit_users` | Administrator | Manage users (single site) |
| `install_plugins` | Administrator | Install plugins |
| `edit_theme_options` | Administrator | Customize themes |

---

## Database Functions

### $wpdb->prepare( $query, ...$args )
Prepares a SQL query with placeholders. Placeholders: `%d` (integer), `%s` (string), `%f` (float).

```php
global $wpdb;

$query = $wpdb->prepare(
    "SELECT * FROM {$wpdb->prefix}orders WHERE user_id = %d AND status = %s",
    $user_id,
    $status
);
$results = $wpdb->get_results( $query );
```

### $wpdb->insert( $table, $data, $format )
Insert a row. Handles escaping internally.

```php
$wpdb->insert(
    $wpdb->prefix . 'orders',
    array( 'user_id' => $user_id, 'total' => $total, 'status' => 'pending' ),
    array( '%d', '%f', '%s' )
);
$new_id = $wpdb->insert_id;
```

### $wpdb->update( $table, $data, $where, $format, $where_format )
Update rows. Handles escaping internally.

```php
$wpdb->update(
    $wpdb->prefix . 'orders',
    array( 'status' => 'completed' ),
    array( 'id' => $order_id ),
    array( '%s' ),
    array( '%d' )
);
```

### $wpdb->delete( $table, $where, $where_format )
Delete rows. Handles escaping internally.

```php
$wpdb->delete(
    $wpdb->prefix . 'orders',
    array( 'id' => $order_id ),
    array( '%d' )
);
```

---

## Response & Redirect Functions

### wp_send_json_success( $data = null, $status_code = null, $flags = 0 )
Sends a JSON response with `{ success: true, data: ... }` and dies.

### wp_send_json_error( $data = null, $status_code = null, $flags = 0 )
Sends a JSON response with `{ success: false, data: ... }` and dies.

### wp_safe_redirect( $location, $status = 302, $x_redirect_by = 'WordPress' )
Redirects to a URL only if it matches an allowed host. Always call `exit` after.

### wp_die( $message, $title, $args )
Kills execution and displays an error message (or sends appropriate AJAX/REST response).
