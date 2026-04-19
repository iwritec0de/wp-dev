# Gutenberg Block Development Patterns

## Block Registration

### block.json (Block Metadata)
```json
{
    "$schema": "https://schemas.wp.org/trunk/block.json",
    "apiVersion": 3,
    "name": "myplugin/hero-banner",
    "version": "1.0.0",
    "title": "Hero Banner",
    "category": "design",
    "icon": "cover-image",
    "description": "A full-width hero banner with heading, text, and call-to-action.",
    "keywords": [ "hero", "banner", "cta" ],
    "attributes": {
        "heading": {
            "type": "string",
            "default": ""
        },
        "content": {
            "type": "string",
            "default": ""
        },
        "ctaText": {
            "type": "string",
            "default": "Learn More"
        },
        "ctaUrl": {
            "type": "string",
            "default": ""
        },
        "backgroundColor": {
            "type": "string",
            "default": "#0073aa"
        },
        "mediaId": {
            "type": "number"
        },
        "mediaUrl": {
            "type": "string"
        }
    },
    "supports": {
        "html": false,
        "align": [ "wide", "full" ],
        "color": {
            "background": true,
            "text": true
        },
        "spacing": {
            "padding": true,
            "margin": true
        },
        "typography": {
            "fontSize": true,
            "lineHeight": true
        }
    },
    "textdomain": "myplugin",
    "editorScript": "file:./index.js",
    "editorStyle": "file:./index.css",
    "style": "file:./style-index.css",
    "render": "file:./render.php",
    "viewScript": "file:./view.js"
}
```

### PHP Registration
```php
add_action( 'init', 'myplugin_register_blocks' );

function myplugin_register_blocks(): void {
    register_block_type( __DIR__ . '/blocks/hero-banner' );
}

// Or register multiple blocks from a directory:
function myplugin_register_all_blocks(): void {
    $blocks_dir = __DIR__ . '/blocks/';
    foreach ( glob( $blocks_dir . '*/block.json' ) as $block_json ) {
        register_block_type( dirname( $block_json ) );
    }
}
```

## Edit Component (edit.js)

```jsx
import { __ } from '@wordpress/i18n';
import {
    useBlockProps,
    RichText,
    InspectorControls,
    MediaUpload,
    MediaUploadCheck,
    URLInput,
} from '@wordpress/block-editor';
import {
    PanelBody,
    Button,
    TextControl,
} from '@wordpress/components';

import './editor.scss';

export default function Edit( { attributes, setAttributes } ) {
    const { heading, content, ctaText, ctaUrl, mediaId, mediaUrl } = attributes;

    const blockProps = useBlockProps( {
        className: 'myplugin-hero-banner',
        style: mediaUrl ? { backgroundImage: `url(${ mediaUrl })` } : {},
    } );

    const onSelectMedia = ( media ) => {
        setAttributes( {
            mediaId: media.id,
            mediaUrl: media.url,
        } );
    };

    const onRemoveMedia = () => {
        setAttributes( {
            mediaId: undefined,
            mediaUrl: undefined,
        } );
    };

    return (
        <>
            <InspectorControls>
                <PanelBody title={ __( 'Background Image', 'myplugin' ) }>
                    <MediaUploadCheck>
                        <MediaUpload
                            onSelect={ onSelectMedia }
                            allowedTypes={ [ 'image' ] }
                            value={ mediaId }
                            render={ ( { open } ) => (
                                <>
                                    <Button onClick={ open } variant="secondary">
                                        { mediaUrl
                                            ? __( 'Change Image', 'myplugin' )
                                            : __( 'Select Image', 'myplugin' ) }
                                    </Button>
                                    { mediaUrl && (
                                        <Button onClick={ onRemoveMedia } isDestructive>
                                            { __( 'Remove', 'myplugin' ) }
                                        </Button>
                                    ) }
                                </>
                            ) }
                        />
                    </MediaUploadCheck>
                </PanelBody>
                <PanelBody title={ __( 'Call to Action', 'myplugin' ) }>
                    <TextControl
                        label={ __( 'Button Text', 'myplugin' ) }
                        value={ ctaText }
                        onChange={ ( value ) => setAttributes( { ctaText: value } ) }
                    />
                    <URLInput
                        label={ __( 'Button URL', 'myplugin' ) }
                        value={ ctaUrl }
                        onChange={ ( value ) => setAttributes( { ctaUrl: value } ) }
                    />
                </PanelBody>
            </InspectorControls>

            <div { ...blockProps }>
                <RichText
                    tagName="h2"
                    className="myplugin-hero-banner__heading"
                    placeholder={ __( 'Enter heading…', 'myplugin' ) }
                    value={ heading }
                    onChange={ ( value ) => setAttributes( { heading: value } ) }
                />
                <RichText
                    tagName="p"
                    className="myplugin-hero-banner__content"
                    placeholder={ __( 'Enter description…', 'myplugin' ) }
                    value={ content }
                    onChange={ ( value ) => setAttributes( { content: value } ) }
                />
                { ctaText && (
                    <div className="myplugin-hero-banner__cta">
                        <span className="wp-block-button__link">{ ctaText }</span>
                    </div>
                ) }
            </div>
        </>
    );
}
```

## Save Component (save.js)

### Static Block (markup saved to database)
```jsx
import { useBlockProps, RichText } from '@wordpress/block-editor';

export default function Save( { attributes } ) {
    const { heading, content, ctaText, ctaUrl, mediaUrl } = attributes;

    const blockProps = useBlockProps.save( {
        className: 'myplugin-hero-banner',
        style: mediaUrl ? { backgroundImage: `url(${ mediaUrl })` } : {},
    } );

    return (
        <div { ...blockProps }>
            <RichText.Content
                tagName="h2"
                className="myplugin-hero-banner__heading"
                value={ heading }
            />
            <RichText.Content
                tagName="p"
                className="myplugin-hero-banner__content"
                value={ content }
            />
            { ctaText && ctaUrl && (
                <div className="myplugin-hero-banner__cta">
                    <a className="wp-block-button__link" href={ ctaUrl }>
                        { ctaText }
                    </a>
                </div>
            ) }
        </div>
    );
}
```

### Dynamic Block (render on server — use `render.php`)
For dynamic blocks, set `save` to return `null`:
```jsx
export default function Save() {
    return null;
}
```

## Server-Side Render (render.php)

```php
<?php
/**
 * Renders the hero-banner block on the server.
 *
 * @param array    $attributes Block attributes.
 * @param string   $content    Block content (inner blocks).
 * @param WP_Block $block      Block instance.
 */

$heading   = $attributes['heading'] ?? '';
$content   = $attributes['content'] ?? '';
$cta_text  = $attributes['ctaText'] ?? '';
$cta_url   = $attributes['ctaUrl'] ?? '';
$media_url = $attributes['mediaUrl'] ?? '';

$wrapper_attributes = get_block_wrapper_attributes( array(
    'class' => 'myplugin-hero-banner',
    'style' => $media_url ? 'background-image: url(' . esc_url( $media_url ) . ')' : '',
) );
?>

<div <?php echo $wrapper_attributes; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped -- Escaped by get_block_wrapper_attributes. ?>>
    <?php if ( $heading ) : ?>
        <h2 class="myplugin-hero-banner__heading"><?php echo wp_kses_post( $heading ); ?></h2>
    <?php endif; ?>

    <?php if ( $content ) : ?>
        <p class="myplugin-hero-banner__content"><?php echo wp_kses_post( $content ); ?></p>
    <?php endif; ?>

    <?php if ( $cta_text && $cta_url ) : ?>
        <div class="myplugin-hero-banner__cta">
            <a class="wp-block-button__link" href="<?php echo esc_url( $cta_url ); ?>">
                <?php echo esc_html( $cta_text ); ?>
            </a>
        </div>
    <?php endif; ?>
</div>
```

## Block Variations

```js
import { registerBlockVariation } from '@wordpress/blocks';

registerBlockVariation( 'myplugin/hero-banner', {
    name: 'hero-banner-minimal',
    title: __( 'Minimal Hero', 'myplugin' ),
    description: __( 'A simple hero with just a heading.', 'myplugin' ),
    attributes: {
        ctaText: '',
        ctaUrl: '',
    },
    scope: [ 'inserter' ],
    isDefault: false,
} );
```

## Block Patterns

```php
add_action( 'init', 'myplugin_register_block_patterns' );

function myplugin_register_block_patterns(): void {
    register_block_pattern_category( 'myplugin', array(
        'label' => __( 'My Plugin', 'myplugin' ),
    ) );

    register_block_pattern( 'myplugin/hero-with-columns', array(
        'title'       => __( 'Hero with Columns', 'myplugin' ),
        'description' => __( 'A hero banner followed by three feature columns.', 'myplugin' ),
        'categories'  => array( 'myplugin' ),
        'content'     => '<!-- wp:myplugin/hero-banner {"heading":"Welcome","ctaText":"Get Started"} /-->
<!-- wp:columns -->
<div class="wp-block-columns"><!-- wp:column -->
<div class="wp-block-column"><!-- wp:heading {"level":3} -->
<h3>Feature 1</h3>
<!-- /wp:heading -->
<!-- wp:paragraph -->
<p>Description here.</p>
<!-- /wp:paragraph --></div>
<!-- /wp:column --></div>
<!-- /wp:columns -->',
    ) );
}
```

## Build Pipeline (@wordpress/scripts)

```json
// package.json
{
    "scripts": {
        "build": "wp-scripts build",
        "start": "wp-scripts start",
        "lint:js": "wp-scripts lint-js",
        "lint:css": "wp-scripts lint-style",
        "format": "wp-scripts format"
    },
    "devDependencies": {
        "@wordpress/scripts": "^27.0.0"
    }
}
```

### File structure for blocks with wp-scripts:
```
src/
├── blocks/
│   ├── hero-banner/
│   │   ├── block.json
│   │   ├── index.js        # Entry point (registers block)
│   │   ├── edit.js          # Editor component
│   │   ├── save.js          # Save component
│   │   ├── render.php       # Server-side render (dynamic blocks)
│   │   ├── editor.scss      # Editor-only styles
│   │   ├── style.scss       # Front-end + editor styles
│   │   └── view.js          # Front-end interactivity (optional)
│   └── another-block/
│       └── ...
build/                       # Generated by wp-scripts
```

### webpack.config.js (custom, if needed):
```js
const defaultConfig = require( '@wordpress/scripts/config/webpack.config' );

module.exports = {
    ...defaultConfig,
    entry: {
        'hero-banner': './src/blocks/hero-banner/index.js',
        'another-block': './src/blocks/another-block/index.js',
    },
};
```

## InnerBlocks (Nested Blocks)

```jsx
import { useBlockProps, InnerBlocks } from '@wordpress/block-editor';

const ALLOWED_BLOCKS = [ 'core/heading', 'core/paragraph', 'core/image' ];
const TEMPLATE = [
    [ 'core/heading', { level: 2, placeholder: 'Section Title' } ],
    [ 'core/paragraph', { placeholder: 'Section content...' } ],
];

export default function Edit() {
    const blockProps = useBlockProps();
    return (
        <div { ...blockProps }>
            <InnerBlocks
                allowedBlocks={ ALLOWED_BLOCKS }
                template={ TEMPLATE }
                templateLock={ false }
            />
        </div>
    );
}

export function Save() {
    const blockProps = useBlockProps.save();
    return (
        <div { ...blockProps }>
            <InnerBlocks.Content />
        </div>
    );
}
```

## Interactivity API (WordPress 6.5+)

```json
// block.json
{
    "supports": {
        "interactivity": true
    },
    "viewScriptModule": "file:./view.js"
}
```

```php
// render.php
<?php
wp_interactivity_state( 'myplugin', array(
    'isOpen' => false,
) );
?>

<div
    <?php echo get_block_wrapper_attributes(); ?>
    data-wp-interactive="myplugin"
>
    <button data-wp-on--click="actions.toggle">
        <?php esc_html_e( 'Toggle', 'myplugin' ); ?>
    </button>
    <div data-wp-bind--hidden="!state.isOpen">
        <?php esc_html_e( 'Content here', 'myplugin' ); ?>
    </div>
</div>
```

```js
// view.js
import { store } from '@wordpress/interactivity';

store( 'myplugin', {
    actions: {
        toggle() {
            const context = store( 'myplugin' );
            context.state.isOpen = ! context.state.isOpen;
        },
    },
} );
```
