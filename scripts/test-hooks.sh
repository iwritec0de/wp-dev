#!/usr/bin/env bash
#
# Test suite for wp-security-check.py PreToolUse hook.
# Creates a temporary WordPress project structure and validates
# that the hook correctly blocks/allows various code patterns.
#
# Usage: bash test-hooks.sh [path-to-wp-security-check.py]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK_SCRIPT="${1:-${SCRIPT_DIR}/../hooks/wp-security-check.py}"

if [[ ! -f "$HOOK_SCRIPT" ]]; then
    echo "ERROR: Hook script not found at: $HOOK_SCRIPT"
    exit 1
fi

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

PASS=0
FAIL=0
TOTAL=0

# Create temp WP project
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/wp-project/wp-content/plugins"
touch "$TMPDIR/wp-project/wp-config.php"
mkdir -p "$TMPDIR/non-wp-project"

# Clean up any session state
rm -f ~/.claude/wp-security-state_*.json

run_test() {
    local name="$1"
    local input="$2"
    local project_dir="$3"
    local expected_exit="$4"

    TOTAL=$((TOTAL + 1))

    local actual_exit=0
    echo "$input" | CLAUDE_PROJECT_DIR="$project_dir" python3 "$HOOK_SCRIPT" 2>/dev/null || actual_exit=$?

    if [[ "$actual_exit" -eq "$expected_exit" ]]; then
        echo -e "  ${GREEN}PASS${NC}: $name (exit=$actual_exit)"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}FAIL${NC}: $name (expected=$expected_exit, got=$actual_exit)"
        FAIL=$((FAIL + 1))
    fi
}

echo ""
echo "=================================="
echo "WordPress Security Hook Tests"
echo "=================================="
echo ""

# --- Non-PHP files should pass through ---

echo "--- Non-PHP file passthrough ---"

run_test "JavaScript file" \
    '{"file_path": "script.js", "content": "echo $_GET[\"name\"];"}' \
    "$TMPDIR/wp-project" \
    0

run_test "CSS file" \
    '{"file_path": "style.css", "content": "body { color: red; }"}' \
    "$TMPDIR/wp-project" \
    0

run_test "Markdown file" \
    '{"file_path": "README.md", "content": "echo $var;"}' \
    "$TMPDIR/wp-project" \
    0

# --- Non-WP project should pass through ---

echo ""
echo "--- Non-WordPress project passthrough ---"

run_test "PHP in non-WP project" \
    '{"file_path": "index.php", "content": "<?php echo $name; ?>"}' \
    "$TMPDIR/non-wp-project" \
    0

# --- Security violations should block (exit 2) in WP project ---
# Note: We clean state between test groups to ensure first-offense blocking

echo ""
echo "--- Unescaped echo (Rule 1) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "Raw echo \$var" \
    '{"file_path": "test.php", "content": "<?php echo $user_name; ?>"}' \
    "$TMPDIR/wp-project" \
    2

echo ""
echo "--- Unsanitized input (Rule 2) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "Raw \$_GET" \
    '{"file_path": "test.php", "content": "<?php $name = $_GET[\"name\"]; ?>"}' \
    "$TMPDIR/wp-project" \
    2

echo ""
echo "--- Missing nonce (Rule 3) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "\$_POST without nonce" \
    '{"file_path": "test.php", "content": "<?php if ( isset( $_POST[\"submit\"] ) ) { update_option( \"key\", $_POST[\"value\"] ); } ?>"}' \
    "$TMPDIR/wp-project" \
    2

echo ""
echo "--- Raw SQL (Rule 4) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "\$wpdb->query without prepare" \
    '{"file_path": "test.php", "content": "<?php $wpdb->query( \"DELETE FROM wp_posts WHERE ID = $id\" ); ?>"}' \
    "$TMPDIR/wp-project" \
    2

echo ""
echo "--- Direct header redirect (Rule 7) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "header(Location:)" \
    '{"file_path": "test.php", "content": "<?php header(\"Location: /wp-admin/\"); exit; ?>"}' \
    "$TMPDIR/wp-project" \
    2

echo ""
echo "--- Direct JSON (Rule 8) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "echo json_encode" \
    '{"file_path": "test.php", "content": "<?php echo json_encode( array( \"status\" => \"ok\" ) ); ?>"}' \
    "$TMPDIR/wp-project" \
    2

# --- Safe patterns should pass ---

echo ""
echo "--- Safe patterns (should pass) ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "Escaped echo" \
    '{"file_path": "test.php", "content": "<?php echo esc_html( $user_name ); ?>"}' \
    "$TMPDIR/wp-project" \
    0

run_test "Sanitized input" \
    '{"file_path": "test.php", "content": "<?php $name = sanitize_text_field( wp_unslash( $_GET[\"name\"] ) ); ?>"}' \
    "$TMPDIR/wp-project" \
    0

run_test "POST with nonce" \
    '{"file_path": "test.php", "content": "<?php wp_verify_nonce( $_POST[\"nonce\"], \"action\" ); $val = sanitize_text_field( wp_unslash( $_POST[\"value\"] ) ); ?>"}' \
    "$TMPDIR/wp-project" \
    0

run_test "Prepared SQL" \
    '{"file_path": "test.php", "content": "<?php $results = $wpdb->get_results( $wpdb->prepare( \"SELECT * FROM wp_posts WHERE ID = %d\", $id ) ); ?>"}' \
    "$TMPDIR/wp-project" \
    0

run_test "wp_safe_redirect" \
    '{"file_path": "test.php", "content": "<?php wp_safe_redirect( admin_url() ); exit; ?>"}' \
    "$TMPDIR/wp-project" \
    0

run_test "wp_send_json_success" \
    '{"file_path": "test.php", "content": "<?php wp_send_json_success( array( \"status\" => \"ok\" ) ); ?>"}' \
    "$TMPDIR/wp-project" \
    0

# --- Edit tool (new_string field) ---

echo ""
echo "--- Edit tool input format ---"
rm -f ~/.claude/wp-security-state_*.json

run_test "Edit tool with violation" \
    '{"file_path": "test.php", "old_string": "// placeholder", "new_string": "echo $unsafe_var;"}' \
    "$TMPDIR/wp-project" \
    2

# --- Empty / no content ---

echo ""
echo "--- Edge cases ---"

run_test "Empty content" \
    '{"file_path": "test.php", "content": ""}' \
    "$TMPDIR/wp-project" \
    0

run_test "No file_path" \
    '{"content": "echo $var;"}' \
    "$TMPDIR/wp-project" \
    0

run_test "Invalid JSON" \
    'not json at all' \
    "$TMPDIR/wp-project" \
    0

# --- Session state (second offense should pass) ---

echo ""
echo "--- Session state (repeat warnings) ---"
rm -f ~/.claude/wp-security-state_*.json

# First call blocks
run_test "First offense blocks" \
    '{"file_path": "test.php", "content": "<?php echo $name; ?>"}' \
    "$TMPDIR/wp-project" \
    2

# Second call with same rule should pass (already warned)
run_test "Second offense passes (already warned)" \
    '{"file_path": "test2.php", "content": "<?php echo $other; ?>"}' \
    "$TMPDIR/wp-project" \
    0

# --- Results ---

echo ""
echo "=================================="
echo -e "Results: ${GREEN}${PASS} passed${NC}, ${RED}${FAIL} failed${NC} out of ${TOTAL} total"
echo "=================================="

# Cleanup state files
rm -f ~/.claude/wp-security-state_*.json

if [[ "$FAIL" -gt 0 ]]; then
    exit 1
fi

echo ""
echo -e "${GREEN}All tests passed!${NC}"
