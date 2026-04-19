# Core Gutenberg Blocks Reference

Complete inventory of WordPress core blocks available for layout building.

## Layout Blocks

### core/group
Container block for grouping other blocks. Supports row, stack, and grid layout variations.
- **Attributes:** `tagName`, `layout` (`type: flex|constrained|grid`, `orientation`, `flexWrap`)
- **Supports:** color, spacing, typography, border, dimensions, position (sticky/fixed)
- **Variations:** Group, Row (horizontal flex), Stack (vertical flex), Grid

```html
<!-- wp:group {"layout":{"type":"constrained"}} -->
<div class="wp-block-group"><!-- inner blocks --></div>
<!-- /wp:group -->

<!-- wp:group {"layout":{"type":"flex","flexWrap":"nowrap"}} -->
<div class="wp-block-group"><!-- horizontal row --></div>
<!-- /wp:group -->

<!-- wp:group {"layout":{"type":"flex","orientation":"vertical"}} -->
<div class="wp-block-group"><!-- vertical stack --></div>
<!-- /wp:group -->

<!-- wp:group {"layout":{"type":"grid","columnCount":3}} -->
<div class="wp-block-group"><!-- 3-column grid --></div>
<!-- /wp:group -->
```

### core/columns
Multi-column layout container. Each child must be a `core/column`.
- **Attributes:** `verticalAlignment`, `isStackedOnMobile`
- **Supports:** color, spacing, typography, border

```html
<!-- wp:columns -->
<div class="wp-block-columns">
  <!-- wp:column {"width":"66.66%"} -->
  <div class="wp-block-column" style="flex-basis:66.66%"><!-- content --></div>
  <!-- /wp:column -->
  <!-- wp:column {"width":"33.33%"} -->
  <div class="wp-block-column" style="flex-basis:33.33%"><!-- content --></div>
  <!-- /wp:column -->
</div>
<!-- /wp:columns -->
```

### core/column
Single column within a `core/columns` block.
- **Attributes:** `verticalAlignment`, `width` (percentage or px)
- **Supports:** color, spacing, border

### core/cover
Full-width image/video overlay with content on top.
- **Attributes:** `url`, `id`, `dimRatio`, `overlayColor`, `minHeight`, `minHeightUnit`, `isRepeated`, `focalPoint`
- **Supports:** color, spacing, typography, layout (inner blocks)

```html
<!-- wp:cover {"url":"image.jpg","dimRatio":50,"overlayColor":"black","minHeight":400} -->
<div class="wp-block-cover" style="min-height:400px">
  <span class="wp-block-cover__background has-black-background-color has-background-dim"></span>
  <img class="wp-block-cover__image-background" src="image.jpg"/>
  <div class="wp-block-cover__inner-container">
    <!-- inner blocks -->
  </div>
</div>
<!-- /wp:cover -->
```

### core/media-text
Split layout with media on one side and text on the other.
- **Attributes:** `mediaAlt`, `mediaPosition` (left|right), `mediaUrl`, `mediaWidth`, `mediaType`, `isStackedOnMobile`, `verticalAlignment`
- **Supports:** color, spacing, typography

```html
<!-- wp:media-text {"mediaPosition":"left","mediaUrl":"image.jpg","mediaWidth":50} -->
<div class="wp-block-media-text is-stacked-on-mobile">
  <figure class="wp-block-media-text__media"><img src="image.jpg"/></figure>
  <div class="wp-block-media-text__content"><!-- inner blocks --></div>
</div>
<!-- /wp:media-text -->
```

## Text Blocks

### core/paragraph
Standard text paragraph.
- **Attributes:** `content`, `dropCap`, `placeholder`
- **Supports:** color, spacing, typography, __experimentalOnEnter

### core/heading
Heading levels 1-6.
- **Attributes:** `content`, `level` (1-6), `textAlign`
- **Supports:** color, spacing, typography, anchor

```html
<!-- wp:heading {"level":2,"textAlign":"center"} -->
<h2 class="wp-block-heading has-text-align-center">Heading Text</h2>
<!-- /wp:heading -->
```

### core/list
Ordered or unordered list. Children are `core/list-item`.
- **Attributes:** `ordered`, `start`, `reversed`, `type`

### core/list-item
Single list item within `core/list`.

### core/quote
Blockquote with citation.
- **Attributes:** `citation`
- Inner blocks for quote content

### core/pullquote
Styled pull quote for emphasis.

### core/preformatted
Preformatted text block.

### core/code
Code snippet display.

### core/verse
Poetry/verse with preserved whitespace.

### core/details
Collapsible content with summary/details HTML elements.
- **Attributes:** `summary`, `showContent`

## Media Blocks

### core/image
Single image with optional caption and link.
- **Attributes:** `url`, `alt`, `caption`, `href`, `id`, `width`, `height`, `sizeSlug`, `linkTarget`, `aspectRatio`, `scale`
- **Supports:** color (duotone, overlay), spacing, border, shadow, interactivity (lightbox)

### core/gallery
Image gallery grid.
- **Attributes:** `images`, `columns`, `imageCrop`, `linkTo`, `sizeSlug`

### core/video
Video player.
- **Attributes:** `src`, `poster`, `caption`, `autoplay`, `controls`, `loop`, `muted`, `playsInline`

### core/audio
Audio player.

### core/file
Downloadable file with button.

## Widget/Dynamic Blocks

### core/query
Query loop for displaying posts. Contains `core/post-template` and pagination blocks.
- **Attributes:** `query` (`postType`, `perPage`, `offset`, `order`, `orderBy`, `taxQuery`, `author`, `search`, `sticky`)
- **Inner blocks:** `core/post-template`, `core/query-pagination`, `core/query-no-results`

```html
<!-- wp:query {"query":{"postType":"post","perPage":6,"order":"desc","orderBy":"date"}} -->
<div class="wp-block-query">
  <!-- wp:post-template {"layout":{"type":"grid","columnCount":3}} -->
    <!-- wp:post-featured-image {"isLink":true} /-->
    <!-- wp:post-title {"isLink":true} /-->
    <!-- wp:post-excerpt /-->
    <!-- wp:post-date /-->
  <!-- /wp:post-template -->
  <!-- wp:query-pagination -->
    <!-- wp:query-pagination-previous /-->
    <!-- wp:query-pagination-numbers /-->
    <!-- wp:query-pagination-next /-->
  <!-- /wp:query-pagination -->
  <!-- wp:query-no-results -->
    <!-- wp:paragraph -->
    <p>No posts found.</p>
    <!-- /wp:paragraph -->
  <!-- /wp:query-no-results -->
</div>
<!-- /wp:query -->
```

### core/post-template
Template for each post in a query loop. Layout supports grid or list.

### core/post-title
Displays post title. Can link to single post.

### core/post-excerpt
Displays post excerpt with optional "read more" link.

### core/post-featured-image
Displays post featured image.

### core/post-date
Displays post publication date.

### core/post-author
Displays author name and avatar.

### core/post-terms
Displays taxonomy terms (categories, tags).

### core/post-content
Renders the full post content.

## Interactive/Utility Blocks

### core/buttons
Container for multiple button blocks.
- **Attributes:** `layout` (flex justification)

### core/button
Single button/CTA.
- **Attributes:** `url`, `text`, `linkTarget`, `rel`, `width` (25/50/75/100%)
- **Supports:** color, typography, border, spacing
- **Styles:** fill, outline

```html
<!-- wp:buttons {"layout":{"type":"flex","justifyContent":"center"}} -->
<div class="wp-block-buttons">
  <!-- wp:button {"backgroundColor":"primary"} -->
  <div class="wp-block-button"><a class="wp-block-button__link has-primary-background-color has-background" href="#">Get Started</a></div>
  <!-- /wp:button -->
  <!-- wp:button {"className":"is-style-outline"} -->
  <div class="wp-block-button is-style-outline"><a class="wp-block-button__link" href="#">Learn More</a></div>
  <!-- /wp:button -->
</div>
<!-- /wp:buttons -->
```

### core/separator
Horizontal rule / divider.
- **Styles:** default, wide, dots
- **Supports:** color

### core/spacer
Vertical spacing.
- **Attributes:** `height` (default 100px)

### core/table
HTML table with header, body, footer sections.
- **Attributes:** `hasFixedLayout`, `head`, `body`, `foot`, `caption`
- **Styles:** regular, stripes

### core/navigation
Site navigation menu.

### core/search
Search form.
- **Attributes:** `label`, `placeholder`, `buttonText`, `buttonPosition`, `width`, `widthUnit`

### core/social-links
Container for social media icon links.

### core/social-link
Individual social link (child of social-links).
- **Attributes:** `url`, `service` (facebook, twitter, instagram, linkedin, youtube, github, etc.)

## Site/Template Blocks

### core/site-title
Displays the site title.

### core/site-logo
Displays the site logo.

### core/site-tagline
Displays the site tagline.

### core/template-part
Reusable template part (header, footer, sidebar).

### core/pattern
Inserts a registered block pattern by slug.

## Common Layout Patterns

### Hero Section
```html
<!-- wp:cover {"url":"hero-bg.jpg","dimRatio":60,"overlayColor":"black","minHeight":600,"align":"full"} -->
<div class="wp-block-cover alignfull" style="min-height:600px">
  <span class="wp-block-cover__background has-black-background-color has-background-dim-60 has-background-dim"></span>
  <img class="wp-block-cover__image-background" src="hero-bg.jpg"/>
  <div class="wp-block-cover__inner-container">
    <!-- wp:heading {"textAlign":"center","level":1,"style":{"color":{"text":"#ffffff"}}} -->
    <h1 class="wp-block-heading has-text-align-center" style="color:#ffffff">Welcome to Our Site</h1>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center","style":{"color":{"text":"#ffffffcc"}}} -->
    <p class="has-text-align-center" style="color:#ffffffcc">Your compelling subtitle goes here.</p>
    <!-- /wp:paragraph -->
    <!-- wp:buttons {"layout":{"type":"flex","justifyContent":"center"}} -->
    <div class="wp-block-buttons">
      <!-- wp:button {"backgroundColor":"white","textColor":"black"} -->
      <div class="wp-block-button"><a class="wp-block-button__link has-black-color has-white-background-color has-text-color has-background">Get Started</a></div>
      <!-- /wp:button -->
    </div>
    <!-- /wp:buttons -->
  </div>
</div>
<!-- /wp:cover -->
```

### Features Grid (3 columns)
```html
<!-- wp:columns {"align":"wide"} -->
<div class="wp-block-columns alignwide">
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:image {"align":"center","width":64,"height":64} -->
    <figure class="wp-block-image aligncenter is-resized"><img src="icon1.svg" width="64" height="64"/></figure>
    <!-- /wp:image -->
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Feature One</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Description of this feature.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:image {"align":"center","width":64,"height":64} -->
    <figure class="wp-block-image aligncenter is-resized"><img src="icon2.svg" width="64" height="64"/></figure>
    <!-- /wp:image -->
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Feature Two</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Description of this feature.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:image {"align":"center","width":64,"height":64} -->
    <figure class="wp-block-image aligncenter is-resized"><img src="icon3.svg" width="64" height="64"/></figure>
    <!-- /wp:image -->
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Feature Three</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Description of this feature.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
</div>
<!-- /wp:columns -->
```

### CTA Section
```html
<!-- wp:group {"align":"full","style":{"spacing":{"padding":{"top":"var:preset|spacing|60","bottom":"var:preset|spacing|60"}}},"backgroundColor":"primary","layout":{"type":"constrained"}} -->
<div class="wp-block-group alignfull has-primary-background-color has-background" style="padding-top:var(--wp--preset--spacing--60);padding-bottom:var(--wp--preset--spacing--60)">
  <!-- wp:heading {"textAlign":"center","style":{"color":{"text":"#ffffff"}}} -->
  <h2 class="wp-block-heading has-text-align-center" style="color:#ffffff">Ready to Get Started?</h2>
  <!-- /wp:heading -->
  <!-- wp:paragraph {"align":"center","style":{"color":{"text":"#ffffffcc"}}} -->
  <p class="has-text-align-center" style="color:#ffffffcc">Join thousands of satisfied customers today.</p>
  <!-- /wp:paragraph -->
  <!-- wp:buttons {"layout":{"type":"flex","justifyContent":"center"}} -->
  <div class="wp-block-buttons">
    <!-- wp:button {"backgroundColor":"white","textColor":"primary"} -->
    <div class="wp-block-button"><a class="wp-block-button__link has-primary-color has-white-background-color has-text-color has-background">Sign Up Now</a></div>
    <!-- /wp:button -->
  </div>
  <!-- /wp:buttons -->
</div>
<!-- /wp:group -->
```

### Post Grid
```html
<!-- wp:query {"query":{"postType":"post","perPage":6},"align":"wide"} -->
<div class="wp-block-query alignwide">
  <!-- wp:post-template {"layout":{"type":"grid","columnCount":3}} -->
    <!-- wp:group {"style":{"border":{"radius":"8px","width":"1px","color":"#e0e0e0"}},"layout":{"type":"constrained"}} -->
    <div class="wp-block-group" style="border-radius:8px;border-width:1px;border-color:#e0e0e0">
      <!-- wp:post-featured-image {"isLink":true,"aspectRatio":"16/9"} /-->
      <!-- wp:group {"style":{"spacing":{"padding":{"top":"1em","bottom":"1em","left":"1em","right":"1em"}}},"layout":{"type":"constrained"}} -->
      <div class="wp-block-group" style="padding:1em">
        <!-- wp:post-title {"isLink":true,"level":3} /-->
        <!-- wp:post-excerpt {"moreText":"Read More"} /-->
        <!-- wp:post-date {"fontSize":"small"} /-->
      </div>
      <!-- /wp:group -->
    </div>
    <!-- /wp:group -->
  <!-- /wp:post-template -->
  <!-- wp:query-pagination {"layout":{"type":"flex","justifyContent":"center"}} -->
    <!-- wp:query-pagination-previous /-->
    <!-- wp:query-pagination-numbers /-->
    <!-- wp:query-pagination-next /-->
  <!-- /wp:query-pagination -->
</div>
<!-- /wp:query -->
```

### Testimonial
```html
<!-- wp:group {"style":{"spacing":{"padding":{"top":"2em","bottom":"2em","left":"2em","right":"2em"}},"border":{"radius":"12px"}},"backgroundColor":"tertiary","layout":{"type":"constrained"}} -->
<div class="wp-block-group has-tertiary-background-color has-background" style="border-radius:12px;padding:2em">
  <!-- wp:paragraph {"align":"center","fontSize":"large","style":{"typography":{"fontStyle":"italic"}}} -->
  <p class="has-text-align-center has-large-font-size" style="font-style:italic">"This product changed everything for our team. Highly recommended!"</p>
  <!-- /wp:paragraph -->
  <!-- wp:separator {"className":"is-style-dots"} -->
  <hr class="wp-block-separator has-alpha-channel-opacity is-style-dots"/>
  <!-- /wp:separator -->
  <!-- wp:paragraph {"align":"center","fontSize":"small"} -->
  <p class="has-text-align-center has-small-font-size"><strong>Jane Doe</strong> — CEO, Acme Corp</p>
  <!-- /wp:paragraph -->
</div>
<!-- /wp:group -->
```
