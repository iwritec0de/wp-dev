---
description: "Build a Gutenberg page layout by discovering available blocks and generating valid block markup"
allowed-tools: ["Read", "Write", "Edit", "Bash", "Glob", "Grep", "WebSearch", "AskUserQuestion"]
---

# /wp-gutenberg-layout

Generate Gutenberg page layouts by discovering available blocks on a WordPress site and producing valid block markup.

## Skills

Load the `gutenberg-layout` skill for block discovery, composition, and markup patterns.

## Usage

The user provides a layout description after the command. Examples:
- `/wp-gutenberg-layout landing page for a SaaS product`
- `/wp-gutenberg-layout blog archive with featured post and grid`
- `/wp-gutenberg-layout pricing page with 3 tiers`
- `/wp-gutenberg-layout hero + features + testimonials + CTA`

If no arguments are provided, ask the user what layout they need using AskUserQuestion.

## Workflow

### 1. Discover Available Blocks

Check if a WordPress site is connected via the WordPress MCP server. If connected:

- Fetch registered block types via `GET /wp/v2/block-types` to discover all available blocks (core + plugins + theme)
- Fetch registered patterns via `GET /wp/v2/block-patterns/patterns`
- Fetch theme.json settings if available (color palette, spacing scale, typography) to use design tokens

If no WordPress MCP connection is available, fall back to the core blocks reference at `skills/gutenberg-layout/references/core-blocks.md`.

Present a brief summary to the user:
- Number of core blocks available
- Any notable plugin blocks (WooCommerce, ACF, etc.)
- Relevant existing patterns they could extend
- Theme design tokens (colors, fonts, spacing) available

### 2. Gather Requirements

Based on the user's description, determine:

1. **Layout type**: Full page, single section, or reusable pattern?
2. **Sections needed**: Hero, features, CTA, testimonials, pricing, FAQ, etc.
3. **Content specifics**: What text, images, links should be included?
4. **Design preferences**: Colors, spacing, alignment preferences?
5. **Output format**: Raw block markup, PHP pattern registration, or HTML template file?
6. **Block theme or classic?**: Affects available blocks and registration approach

Ask clarifying questions with AskUserQuestion only if the request is genuinely ambiguous. For straightforward requests, proceed with sensible defaults.

### 3. Generate Block Markup

Produce valid Gutenberg block markup following these rules:

**Structure:**
- Use `<!-- wp:block-name {"attributes"} -->` for container blocks
- Use `<!-- wp:block-name {"attributes"} /-->` for self-closing blocks
- Nest blocks properly — columns inside columns container, list-items inside list, etc.
- Include the inner HTML that matches what the block editor produces

**Design tokens:**
- Reference theme colors by slug: `"backgroundColor":"primary"`, `"textColor":"contrast"`
- Use spacing presets: `var:preset|spacing|50` for consistent spacing
- Use font size presets: `"fontSize":"large"` when available

**Accessibility:**
- Sequential heading levels (h1 → h2 → h3, never skip)
- Alt text placeholders on images
- Descriptive button text (not "Click here")
- Sufficient color contrast notes

**Responsiveness:**
- `isStackedOnMobile: true` on columns and media-text blocks
- Avoid fixed pixel widths where possible
- Use relative units and theme spacing tokens

### 4. Output

Present the generated markup in a clear format:

1. **Overview** — Brief description of each section and the blocks used
2. **Full markup** — Complete block markup in a single code block, ready to paste into the block editor's Code Editor view
3. **Registration code** (if requested) — PHP code to register as a block pattern

Ask the user if they want to:
- Save the markup to a file (e.g., `patterns/layout-name.html`)
- Register it as a block pattern (generate PHP registration code)
- Iterate on specific sections

## Section Templates

When building layouts, compose from these proven section patterns:

| Section | Blocks Used |
|---------|-------------|
| Hero | `cover` → `heading` (h1) + `paragraph` + `buttons` |
| Features | `columns` (3-4) → per column: `image` + `heading` (h3) + `paragraph` |
| CTA | `group` (full, bg color) → `heading` + `paragraph` + `buttons` |
| Testimonials | `columns` → per column: `group` (card) → `paragraph` (italic) + `separator` + `paragraph` (attribution) |
| Pricing | `columns` (2-4) → per column: `group` (card, border) → `heading` + `list` + `paragraph` (price) + `button` |
| FAQ | `group` → multiple `details` blocks |
| Post Grid | `query` → `post-template` (grid) → `post-featured-image` + `post-title` + `post-excerpt` |
| Stats | `columns` (3-4) → per column: `heading` (number) + `paragraph` (label) |
| Team | `columns` → per column: `image` + `heading` + `paragraph` + `social-links` |
| Contact | `columns` (2) → `group` (form info) + `group` (map/details) |
| Logo Bar | `group` (flex row) → multiple `image` blocks |
| Newsletter | `group` (bg color) → `heading` + `paragraph` + `search` or custom form block |

## Example Output

For a request like "landing page with hero and features":

```html
<!-- wp:cover {"url":"hero-bg.jpg","dimRatio":60,"overlayColor":"black","minHeight":600,"align":"full"} -->
<div class="wp-block-cover alignfull" style="min-height:600px">
  <span class="wp-block-cover__background has-black-background-color has-background-dim-60 has-background-dim"></span>
  <img class="wp-block-cover__image-background" src="hero-bg.jpg" alt="Hero background"/>
  <div class="wp-block-cover__inner-container">
    <!-- wp:heading {"textAlign":"center","level":1,"style":{"color":{"text":"#ffffff"}}} -->
    <h1 class="wp-block-heading has-text-align-center" style="color:#ffffff">Your Product Name</h1>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center","style":{"color":{"text":"#ffffffcc"}}} -->
    <p class="has-text-align-center" style="color:#ffffffcc">A compelling value proposition in one sentence.</p>
    <!-- /wp:paragraph -->
    <!-- wp:buttons {"layout":{"type":"flex","justifyContent":"center"}} -->
    <div class="wp-block-buttons">
      <!-- wp:button -->
      <div class="wp-block-button"><a class="wp-block-button__link wp-element-button">Get Started Free</a></div>
      <!-- /wp:button -->
      <!-- wp:button {"className":"is-style-outline"} -->
      <div class="wp-block-button is-style-outline"><a class="wp-block-button__link wp-element-button">See Demo</a></div>
      <!-- /wp:button -->
    </div>
    <!-- /wp:buttons -->
  </div>
</div>
<!-- /wp:cover -->

<!-- wp:spacer {"height":"60px"} -->
<div style="height:60px" class="wp-block-spacer"></div>
<!-- /wp:spacer -->

<!-- wp:heading {"textAlign":"center","level":2} -->
<h2 class="wp-block-heading has-text-align-center">Why Choose Us</h2>
<!-- /wp:heading -->

<!-- wp:columns {"align":"wide"} -->
<div class="wp-block-columns alignwide">
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Fast</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Lightning fast performance that keeps your users happy.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Secure</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Enterprise-grade security you can trust with your data.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
  <!-- wp:column -->
  <div class="wp-block-column">
    <!-- wp:heading {"textAlign":"center","level":3} -->
    <h3 class="wp-block-heading has-text-align-center">Simple</h3>
    <!-- /wp:heading -->
    <!-- wp:paragraph {"align":"center"} -->
    <p class="has-text-align-center">Intuitive interface that requires zero training.</p>
    <!-- /wp:paragraph -->
  </div>
  <!-- /wp:column -->
</div>
<!-- /wp:columns -->
```
