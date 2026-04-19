# WordPress Security Standards

Full security checklist for WordPress theme and plugin development.

## Output Escaping

Always escape at the point of output, not at input. Choose the function that matches the HTML context.

| Context | Function | Notes |
|---------|----------|-------|
| Plain text in HTML | `esc_html( $value )` | Encodes `<`, `>`, `&`, `"`, `'` |
| HTML attribute value | `esc_attr( $value )` | Same encoding, safe inside `=""` |
| URL in `href`, `src`, `action` | `esc_url( $value )` | Strips disallowed protocols; use in HTML context |
| URL in HTTP header or JS | `esc_url_raw( $value )` | Does not encode ampersands; use outside HTML |
| JavaScript string | `esc_js( $value )` | Escapes for inline JS strings |
| Rich HTML content | `wp_kses_post( $value )` | Allows safe HTML subset (p, a, img, etc.) |
| Custom HTML allowlist | `wp_kses( $value, $allowed )` | Define your own allowed tags and attributes |
| Translated string | `esc_html__()`, `esc_attr__()` | Combine i18n + escaping in one call |
| Integer | `absint( $value )` | Casts to non-negative integer; safe without escaping |

```php
// Correct: escape at output
echo esc_html( get_post_meta( $post_id, 'my_field', true ) );

// Wrong: never echo raw values
echo get_post_meta( $post_id, 'my_field', true );
```

## Input Sanitization

Sanitize as early as possible — on the way in, before storage or use.

| Input type | Function |
|-----------|---------|
| Generic text (no HTML) | `sanitize_text_field( $input )` |
| Multi-line text | `sanitize_textarea_field( $input )` |
| Email address | `sanitize_email( $input )` |
| URL | `esc_url_raw( $input )` |
| HTML content | `wp_kses_post( $input )` |
| Slug / post name | `sanitize_title( $input )` |
| CSS class | `sanitize_html_class( $input )` |
| File name | `sanitize_file_name( $input )` |
| Integer | `absint( $input )` or `intval( $input )` |
| Float | `floatval( $input )` |
| Array of text fields | `array_map( 'sanitize_text_field', $input )` |
| Checkbox / boolean | `isset( $_POST['field'] ) ? 1 : 0` |

```php
// Sanitize before saving
$title   = sanitize_text_field( $_POST['myplugin_title'] ?? '' );
$content = wp_kses_post( $_POST['myplugin_content'] ?? '' );
$count   = absint( $_POST['myplugin_count'] ?? 0 );
```

## Nonce Patterns

Nonces prevent CSRF. They expire (default 24 hours, configurable via `nonce_life` filter).

### Form (admin or front-end)

```php
// In the form template
<form method="post">
    <?php wp_nonce_field( 'myplugin_save_data', 'myplugin_nonce' ); ?>
    <!-- fields -->
</form>

// In the handler
function myplugin_handle_form(): void {
    check_admin_referer( 'myplugin_save_data', 'myplugin_nonce' );
    // safe to process — dies on failure
}
```

### AJAX

```php
// Localize the nonce to JS
wp_localize_script( 'myplugin-app', 'myPlugin', [
    'nonce' => wp_create_nonce( 'myplugin_ajax' ),
    'ajaxUrl' => admin_url( 'admin-ajax.php' ),
] );

// In JS, send: data: { action: 'myplugin_do_thing', nonce: myPlugin.nonce }

// In the AJAX handler
add_action( 'wp_ajax_myplugin_do_thing', 'myplugin_ajax_handler' );
add_action( 'wp_ajax_nopriv_myplugin_do_thing', 'myplugin_ajax_handler' );
function myplugin_ajax_handler(): void {
    check_ajax_referer( 'myplugin_ajax', 'nonce' );
    // process ...
    wp_send_json_success( $data );
}
```

### Meta Box

```php
add_action( 'add_meta_boxes', 'myplugin_add_meta_box' );
function myplugin_add_meta_box(): void {
    add_meta_box( 'myplugin_meta', 'My Data', 'myplugin_render_meta_box', 'post' );
}

function myplugin_render_meta_box( WP_Post $post ): void {
    wp_nonce_field( 'myplugin_meta_save', 'myplugin_meta_nonce' );
    $value = esc_attr( get_post_meta( $post->ID, '_myplugin_field', true ) );
    echo '<input name="myplugin_field" value="' . $value . '">';
}

add_action( 'save_post', 'myplugin_save_meta_box' );
function myplugin_save_meta_box( int $post_id ): void {
    if ( ! isset( $_POST['myplugin_meta_nonce'] ) ) return;
    if ( ! wp_verify_nonce( $_POST['myplugin_meta_nonce'], 'myplugin_meta_save' ) ) return;
    if ( defined( 'DOING_AUTOSAVE' ) && DOING_AUTOSAVE ) return;
    if ( ! current_user_can( 'edit_post', $post_id ) ) return;

    update_post_meta( $post_id, '_myplugin_field', sanitize_text_field( $_POST['myplugin_field'] ?? '' ) );
}
```

## Capability Checks

Always verify what the current user is allowed to do before performing privileged operations.

```php
// Check before displaying admin UI
if ( ! current_user_can( 'manage_options' ) ) {
    wp_die( esc_html__( 'You do not have permission.', 'myplugin' ) );
}

// Check in REST API callback
'permission_callback' => function (): bool {
    return current_user_can( 'edit_posts' );
},
```

### Common Capabilities

| Capability | Typical role | Use for |
|-----------|-------------|---------|
| `manage_options` | Administrator | Plugin settings pages |
| `edit_posts` | Editor, Author | Creating/editing content |
| `publish_posts` | Editor, Author | Publishing |
| `edit_others_posts` | Editor | Editing all users' content |
| `delete_posts` | Author+ | Deletion |
| `upload_files` | Author+ | Media uploads |
| Custom | Any role you define | Your plugin's own permissions |

For custom post types, WordPress auto-generates capabilities like `edit_myplugin_items` when you pass `'capability_type' => 'myplugin_item'` to `register_post_type()`.

## SQL Injection Prevention

```php
global $wpdb;

// Always prepare — placeholder types:
// %d = integer, %f = float, %s = string (quoted automatically)
$row = $wpdb->get_row(
    $wpdb->prepare(
        "SELECT * FROM {$wpdb->prefix}my_table WHERE id = %d AND status = %s LIMIT 1",
        $id,
        $status
    )
);

// For IN clauses, build placeholders dynamically
$ids          = [ 1, 2, 3 ];
$placeholders = implode( ', ', array_fill( 0, count( $ids ), '%d' ) );
$results      = $wpdb->get_results(
    $wpdb->prepare( "SELECT * FROM {$wpdb->posts} WHERE ID IN ($placeholders)", ...$ids )
);
```

Never pass user data through `$wpdb->query()` without `prepare()`. Even admin-only inputs can be spoofed.

## File Upload Security

```php
// Use wp_handle_upload() — it validates MIME type and moves the file
$overrides  = [ 'test_form' => false ];
$upload     = wp_handle_upload( $_FILES['myplugin_file'], $overrides );

if ( isset( $upload['error'] ) ) {
    // handle error
} else {
    $file_url  = $upload['url'];
    $file_path = $upload['file'];
    $mime_type = $upload['type'];
}
```

Additional checks:
- Restrict allowed MIME types via the `upload_mimes` filter
- Never execute uploaded files — validate type before saving, store outside `uploads/` if the file should not be publicly accessible
- Use `wp_check_filetype_and_ext()` to re-validate after upload
- Never trust `$_FILES['name']` for the stored filename; use the sanitized name from `wp_handle_upload()`

## REST API Authentication

```php
register_rest_route( 'myplugin/v1', '/data', [
    'methods'             => 'GET',
    'callback'            => 'myplugin_get_data',
    // Always set permission_callback — never use __return_true for private data
    'permission_callback' => function ( WP_REST_Request $request ): bool {
        return current_user_can( 'read' );
    },
] );
```

For unauthenticated endpoints that return public data, you may use `__return_true`, but document the decision. For write operations, always require at minimum `edit_posts` or a custom capability.

Validate and sanitize REST request parameters:

```php
'args' => [
    'id' => [
        'required'          => true,
        'type'              => 'integer',
        'sanitize_callback' => 'absint',
        'validate_callback' => function ( $value ): bool {
            return is_numeric( $value ) && $value > 0;
        },
    ],
],
```

## Security Audit Checklist

Before releasing a plugin or theme, verify:

- [ ] All `echo` and `print` statements go through an escaping function
- [ ] All `$_POST`, `$_GET`, `$_REQUEST`, `$_COOKIE` values are sanitized before use
- [ ] Every form submission verifies a nonce
- [ ] Every privileged action checks `current_user_can()`
- [ ] All `$wpdb` queries use `prepare()` with typed placeholders
- [ ] File uploads use `wp_handle_upload()` with MIME type restrictions
- [ ] REST API endpoints declare `permission_callback`
- [ ] No secrets, passwords, or API keys are hardcoded
- [ ] `uninstall.php` exists and cleans up all plugin data
- [ ] Direct file access is blocked: `if ( ! defined( 'ABSPATH' ) ) exit;` at top of every PHP file
