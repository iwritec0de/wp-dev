#!/bin/bash
# WordPress PHPDoc & Security Verification — Stop Hook
# Prints a checklist reminder if PHP files were edited this session.
# Exit 0 = never blocks (informational only)

cat > /dev/null

if [[ -z "$CLAUDE_PROJECT_DIR" ]]; then exit 0; fi

SESSION_CHANGES_LOG="$CLAUDE_PROJECT_DIR/.claude/session-changes.log"

# Only print if PHP files were changed this session
if [[ ! -f "$SESSION_CHANGES_LOG" ]]; then exit 0; fi
if ! grep -qE '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null; then exit 0; fi

PHP_COUNT=$(grep -cE '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null || echo 0)

echo "WP PHP Verification ($PHP_COUNT file(s) changed):"
echo "  1. All output escaped (esc_html/esc_attr/esc_url/wp_kses)"
echo "  2. All user input sanitized"
echo "  3. Nonces on form submissions"
echo "  4. Capability checks on admin actions"
echo "  5. \$wpdb->prepare() on custom queries"
echo "  6. PHPDoc on all functions (@since, @param, @return)"
echo "  7. do_action() DocBlocks start with 'Fires...' + @param"
echo "  8. apply_filters() DocBlocks start with 'Filters...' + @param + @return"
echo "  9. File-level DocBlocks (@package, @since)"
echo "  10. Class DocBlocks (@since, @package) + property @var/@since"

exit 0
