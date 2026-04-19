# WordPress Theme Patterns

Reference for block themes, classic themes, template hierarchy, theme.json configuration, and FSE patterns.

## Theme Types

| Type | Entry point | Templates | Global styles | When to use |
|------|------------|-----------|---------------|-------------|
| Classic | `functions.php` + `style.css` | PHP files | `style.css` | Legacy projects, complex PHP logic in templates |
| Block (FSE) | `functions.php` (optional) + `style.css` | HTML files in `templates/` | `theme.json` | New projects, Site Editor support, full-site editing |
| Hybrid | Both approaches | PHP + HTML | Both | Migration phase, selectively enabling FSE features, or complex templates that need PHP alongside block templates |

## Block Theme Directory Structure

```
mytheme/
├── style.css               # Required: theme header comment
├── theme.json              # Global settings and styles
├── functions.php           # Hooks, enqueues, feature registration
├── templates/              # Full-page templates (HTML block markup)
│   ├── index.html          # Required fallback template
│   ├── single.html
│   ├── archive.html
│   ├── page.html
│   ├── 404.html
│   └── search.html
├── parts/                  # Reusable template parts
│   ├── header.html
│   ├── footer.html
│   └── sidebar.html
├── patterns/               # Block patterns (PHP files)
│   └── hero.php
├── assets/
│   ├── css/
│   ├── js/
│   └── images/
└── inc/                    # PHP includes
    ├── block-styles.php
    └── block-bindings.php
```

## Template Hierarchy (Classic + Block)

WordPress searches for the most specific template and falls back toward `index.php` / `index.html`.

### Common Hierarchies

**Single post:**
```
single-{post-type}-{slug}.php
single-{post-type}.php
single.php
singular.php
index.php
```

**Page:**
```
{custom-template}.php        (from Page Attributes)
page-{slug}.php
page-{id}.php
page.php
singular.php
index.php
```

**Custom post type archive:**
```
archive-{post-type}.php
archive.php
index.php
```

**Category archive:**
```
category-{slug}.php
category-{id}.php
category.php
archive.php
index.php
```

**Search:**
```
search.php
index.php
```

**404:**
```
404.php
index.php
```

Use `get_template_part( 'template-parts/card', get_post_type(), [ 'post_id' => get_the_ID() ] )` to split templates into composable partials. The third argument (array) is available inside the part as `$args`.

## theme.json Configuration

`theme.json` controls the editor UI, global CSS custom properties, and default block styles. All settings are opt-in.

### Skeleton

```json
{
    "$schema": "https://schemas.wp.org/trunk/theme.json",
    "version": 3,
    "settings": {
        "color": {
            "palette": [
                { "name": "Primary",    "slug": "primary",    "color": "#2563eb" },
                { "name": "Secondary",  "slug": "secondary",  "color": "#64748b" },
                { "name": "Background", "slug": "background", "color": "#ffffff" },
                { "name": "Text",       "slug": "text",       "color": "#1e293b" }
            ],
            "custom": false,
            "customDuotone": false
        },
        "typography": {
            "fontFamilies": [
                {
                    "name": "Inter",
                    "slug": "inter",
                    "fontFamily": "Inter, sans-serif",
                    "fontFace": [
                        {
                            "src": [ "file:./assets/fonts/Inter-Regular.woff2" ],
                            "fontWeight": "400",
                            "fontStyle":  "normal"
                        }
                    ]
                }
            ],
            "fontSizes": [
                { "name": "Small",  "slug": "sm",  "size": "0.875rem" },
                { "name": "Base",   "slug": "base", "size": "1rem" },
                { "name": "Large",  "slug": "lg",  "size": "1.25rem" },
                { "name": "XL",     "slug": "xl",  "size": "1.5rem" }
            ],
            "customFontSize": false
        },
        "spacing": {
            "spacingScale": { "operator": "*", "increment": 1.5, "steps": 7, "mediumStep": 1.5, "unit": "rem" },
            "units": [ "rem", "em", "px", "%" ]
        },
        "layout": {
            "contentSize": "65ch",
            "wideSize":    "1280px"
        }
    },
    "styles": {
        "color": {
            "background": "var(--wp--preset--color--background)",
            "text":        "var(--wp--preset--color--text)"
        },
        "typography": {
            "fontFamily": "var(--wp--preset--font-family--inter)",
            "fontSize":   "var(--wp--preset--font-size--base)",
            "lineHeight": "1.6"
        },
        "elements": {
            "link": {
                "color": { "text": "var(--wp--preset--color--primary)" },
                ":hover": { "color": { "text": "var(--wp--preset--color--secondary)" } }
            },
            "h1": { "typography": { "fontSize": "var(--wp--preset--font-size--xl)" } }
        },
        "blocks": {
            "core/button": {
                "color": {
                    "background": "var(--wp--preset--color--primary)",
                    "text":       "#ffffff"
                },
                "border": { "radius": "0.375rem" }
            }
        }
    }
}
```

theme.json generates CSS custom properties automatically:
- Color: `--wp--preset--color--{slug}`
- Font size: `--wp--preset--font-size--{slug}`
- Font family: `--wp--preset--font-family--{slug}`
- Spacing: `--wp--preset--spacing--{step}`

### Per-Block theme.json

Place a `theme.json` inside a block's directory to scope settings to that block only. Useful for restricting the palette available in the editor for a specific block.

## Classic Theme Patterns

### Required Theme Support

```php
add_action( 'after_setup_theme', 'mytheme_setup' );
function mytheme_setup(): void {

    add_theme_support( 'title-tag' );              // Let WP manage <title>
    add_theme_support( 'post-thumbnails' );        // Featured images
    add_theme_support( 'html5', [
        'search-form', 'comment-form', 'comment-list', 'gallery', 'caption', 'style', 'script',
    ] );
    add_theme_support( 'customize-selective-refresh-widgets' );
    add_theme_support( 'editor-styles' );
    add_editor_style( 'assets/css/editor.css' );

    register_nav_menus( [
        'primary' => __( 'Primary Navigation', 'mytheme' ),
        'footer'  => __( 'Footer Navigation', 'mytheme' ),
    ] );
}
```

### Widget Areas

```php
add_action( 'widgets_init', 'mytheme_register_sidebars' );
function mytheme_register_sidebars(): void {
    register_sidebar( [
        'name'          => __( 'Primary Sidebar', 'mytheme' ),
        'id'            => 'sidebar-primary',
        'before_widget' => '<section id="%1$s" class="widget %2$s">',
        'after_widget'  => '</section>',
        'before_title'  => '<h3 class="widget-title">',
        'after_title'   => '</h3>',
    ] );
}
```

### Custom Logo

```php
add_theme_support( 'custom-logo', [
    'height'      => 60,
    'width'       => 200,
    'flex-height' => true,
    'flex-width'  => true,
] );

// In template:
if ( has_custom_logo() ) {
    the_custom_logo();
} else {
    echo '<a href="' . esc_url( home_url( '/' ) ) . '">' . esc_html( get_bloginfo( 'name' ) ) . '</a>';
}
```

## FSE Patterns

### Block Pattern Registration (PHP)

```php
// In patterns/hero.php — WordPress auto-registers PHP files in patterns/
<?php
/**
 * Title: Hero with CTA
 * Slug: mytheme/hero-cta
 * Categories: featured, mytheme
 * Keywords: hero, banner, cta
 * Description: Full-width hero section with heading and button.
 */
?>
<!-- wp:group {"align":"full","style":{"spacing":{"padding":{"top":"6rem","bottom":"6rem"}}},"backgroundColor":"primary","layout":{"type":"constrained"}} -->
<div class="wp-block-group alignfull has-primary-background-color" style="padding-top:6rem;padding-bottom:6rem">
    <!-- wp:heading {"level":1,"textColor":"background"} -->
    <h1 class="wp-block-heading has-background-color has-text-color">Welcome</h1>
    <!-- /wp:heading -->
    <!-- wp:buttons -->
    <div class="wp-block-buttons">
        <!-- wp:button -->
        <div class="wp-block-button"><a class="wp-block-button__link wp-element-button">Get Started</a></div>
        <!-- /wp:button -->
    </div>
    <!-- /wp:buttons -->
</div>
<!-- /wp:group -->
```

### Block Style Variations

```php
add_action( 'init', 'mytheme_register_block_styles' );
function mytheme_register_block_styles(): void {
    register_block_style( 'core/quote', [
        'name'  => 'highlighted',
        'label' => __( 'Highlighted', 'mytheme' ),
    ] );
}
```

CSS target: `.wp-block-quote.is-style-highlighted { ... }`

### Block Bindings (WP 6.5+)

```php
add_action( 'init', 'mytheme_register_block_bindings' );
function mytheme_register_block_bindings(): void {
    register_block_bindings_source( 'mytheme/meta', [
        'label'              => __( 'Theme Meta', 'mytheme' ),
        'get_value_callback' => function ( array $source_args, WP_Block $block ): string {
            return get_post_meta( get_the_ID(), $source_args['key'], true );
        },
    ] );
}
```

## Classic to Block Theme Migration

1. Create `templates/index.html` — WordPress will recognize this as a block theme entry point
2. Move header/footer to `parts/header.html` and `parts/footer.html` using block markup
3. Translate global CSS variables to `theme.json` settings and styles
4. Convert PHP template parts to block patterns where possible
5. Replace `get_template_part()` calls with block markup (`<!-- wp:template-part {"slug":"header"} /-->`)
6. Add `'block-templates'` support only if mixing classic + block templates during migration
7. Test in Site Editor — verify template hierarchy resolution
8. Remove `functions.php` enqueues that are now handled by `theme.json` font loading
