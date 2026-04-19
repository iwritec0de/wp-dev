# WordPress Naming Conventions Reference

## File Names

| Type | Pattern | Examples |
|------|---------|---------|
| Main plugin file | `{plugin-slug}.php` | `my-awesome-plugin.php` |
| Class | `class-{class-name}.php` | `class-my-plugin-admin.php`, `class-data-handler.php` |
| Interface | `interface-{name}.php` | `interface-importable.php` |
| Trait | `trait-{name}.php` | `trait-singleton.php` |
| Abstract class | `abstract-class-{name}.php` | `abstract-class-base-handler.php` |
| Template | `template-{name}.php` | `template-full-width.php` |
| Template part | `{section}.php` or `{section}-{variation}.php` | `content.php`, `content-single.php` |
| Page template | `page-{slug}.php` or `page-{id}.php` | `page-about.php` |
| Single template | `single-{post-type}.php` | `single-product.php` |
| Archive template | `archive-{post-type}.php` | `archive-event.php` |
| Taxonomy template | `taxonomy-{taxonomy}.php` | `taxonomy-genre.php` |

## PHP Naming

### Functions

| Context | Pattern | Example |
|---------|---------|---------|
| Plugin function | `{prefix}_{verb}_{noun}()` | `myplugin_get_settings()` |
| Theme function | `{theme_slug}_{verb}_{noun}()` | `mytheme_setup_theme()` |
| Callback | `{prefix}_{hook_context}_{action}()` | `myplugin_admin_init_register()` |
| Filter callback | `{prefix}_filter_{what}()` | `myplugin_filter_content()` |
| AJAX handler | `{prefix}_ajax_{action}()` | `myplugin_ajax_save_item()` |
| REST callback | `{prefix}_rest_{action}()` | `myplugin_rest_get_items()` |
| Shortcode handler | `{prefix}_shortcode_{name}()` | `myplugin_shortcode_gallery()` |
| Activation hook | `{prefix}_activate()` | `myplugin_activate()` |
| Deactivation hook | `{prefix}_deactivate()` | `myplugin_deactivate()` |

### Classes

| Context | Pattern | Example |
|---------|---------|---------|
| Standard class | `{Prefix}_{Descriptive_Name}` | `MyPlugin_Admin_Settings` |
| Namespaced | `{Vendor}\{Package}\{Class}` | `MyPlugin\Admin\Settings` |
| Widget | `{Prefix}_Widget_{Name}` | `MyPlugin_Widget_Recent_Items` |
| Walker | `{Prefix}_Walker_{Name}` | `MyPlugin_Walker_Category` |
| WP_List_Table | `{Prefix}_List_Table` | `MyPlugin_Items_List_Table` |

### Constants

| Context | Pattern | Example |
|---------|---------|---------|
| Plugin version | `{PREFIX}_VERSION` | `MYPLUGIN_VERSION` |
| Plugin path | `{PREFIX}_PATH` | `MYPLUGIN_PATH` |
| Plugin URL | `{PREFIX}_URL` | `MYPLUGIN_URL` |
| Feature flag | `{PREFIX}_{FEATURE}` | `MYPLUGIN_ENABLE_CACHE` |

## WordPress Database Naming

| Element | Pattern | Example |
|---------|---------|---------|
| Custom table | `{$wpdb->prefix}{plugin}_{table}` | `wp_myplugin_orders` |
| Option | `{prefix}_{option_name}` | `myplugin_settings` |
| Transient | `{prefix}_{cache_key}` | `myplugin_api_data` |
| Post meta | `_{prefix}_{meta_key}` | `_myplugin_featured` |
| User meta | `{prefix}_{meta_key}` | `myplugin_preferences` |
| Term meta | `{prefix}_{meta_key}` | `myplugin_color` |

Leading underscore (`_`) on post meta hides it from the Custom Fields UI.

## Hook Naming

| Type | Pattern | Example |
|------|---------|---------|
| Action (before) | `{prefix}_before_{event}` | `myplugin_before_save` |
| Action (after) | `{prefix}_after_{event}` | `myplugin_after_save` |
| Action (process) | `{prefix}_{event}` | `myplugin_process_order` |
| Filter (value) | `{prefix}_{value_name}` | `myplugin_item_title` |
| Filter (toggle) | `{prefix}_enable_{feature}` | `myplugin_enable_cache` |
| Filter (args) | `{prefix}_{context}_args` | `myplugin_query_args` |

## REST API Naming

| Element | Pattern | Example |
|---------|---------|---------|
| Namespace | `{plugin-slug}/v{N}` | `my-plugin/v1` |
| Collection route | `/{resource}` | `/items` |
| Single resource | `/{resource}/(?P<id>\d+)` | `/items/(?P<id>\d+)` |
| Nested resource | `/{parent}/(?P<parent_id>\d+)/{child}` | `/orders/(?P<order_id>\d+)/notes` |

## JavaScript & CSS Naming

| Element | Pattern | Example |
|---------|---------|---------|
| Script handle | `{plugin-slug}-{context}` | `my-plugin-admin`, `my-plugin-frontend` |
| Style handle | `{plugin-slug}-{context}` | `my-plugin-admin-style` |
| JS global | `{pluginSlug}` (camelCase) | `myPluginSettings` |
| CSS class prefix | `.{plugin-slug}-` | `.my-plugin-wrapper` |
| Block name | `{plugin-slug}/{block-name}` | `my-plugin/featured-card` |

## Gutenberg Block Naming

| Element | Pattern | Example |
|---------|---------|---------|
| Block name | `{namespace}/{block-name}` | `myplugin/hero-banner` |
| Block category | lowercase slug | `myplugin-blocks` |
| Block style | `{style-name}` | `outlined`, `filled` |
| Block variation | descriptive slug | `three-columns`, `wide` |

## Cron Event Naming

| Element | Pattern | Example |
|---------|---------|---------|
| Hook name | `{prefix}_{frequency}_{action}` | `myplugin_daily_cleanup` |
| Schedule name | `{prefix}_{interval}` | `myplugin_fifteen_minutes` |
