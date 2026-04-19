#!/bin/bash
# WordPress Dev — Stop Hook
# Runs quality checks on changed files + hook scanner.
# Report-only by default (exit 0). Set CLAUDE_WP_QUALITY_BLOCK=1 to block on failures.
# Exit 0 = allow stop, Exit 2 = block stop (retry)

cat > /dev/null

if [[ -z "$CLAUDE_PROJECT_DIR" ]]; then exit 0; fi
cd "$CLAUDE_PROJECT_DIR" 2>/dev/null || exit 0

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SESSION_CHANGES_LOG="$CLAUDE_PROJECT_DIR/.claude/session-changes.log"
WP_QUALITY_BLOCK="${CLAUDE_WP_QUALITY_BLOCK:-0}"

# Skip if no changes logged
if [[ ! -f "$SESSION_CHANGES_LOG" ]]; then exit 0; fi

# Skip if no source files changed (only .md, .json config, etc.)
if ! grep -qE '\.(php|js|jsx|ts|tsx|css|scss)$' "$SESSION_CHANGES_LOG" 2>/dev/null; then
    exit 0
fi

# ─── Quality Gate Arrays ─────────────────────────────────────
FAILURES=()
WARNINGS=()

# ─── Run PHP checks ─────────────────────────────────────────
if grep -qE '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null; then
    echo "WordPress Quality Gate: PHP"
    source "$PLUGIN_DIR/hooks/checks/php.sh"
fi

# ─── Run JS/TS checks (Gutenberg blocks) ────────────────────
if grep -qE '\.(js|jsx|ts|tsx)$' "$SESSION_CHANGES_LOG" 2>/dev/null; then
    echo "WordPress Quality Gate: JS/TS"
    source "$PLUGIN_DIR/hooks/checks/javascript.sh"
fi

# ─── Hook scanner (informational) ───────────────────────────
if grep -qE '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null; then
    SCAN_HOOKS="$PLUGIN_DIR/scripts/scan-hooks.sh"
    if [[ -f "$SCAN_HOOKS" ]]; then
        bash "$SCAN_HOOKS" "$CLAUDE_PROJECT_DIR" 2>/dev/null || true
    fi
fi

# ─── Report ──────────────────────────────────────────────────
echo ""

if [[ ${#FAILURES[@]} -gt 0 ]]; then
    echo "WP QUALITY GATE — ISSUES FOUND"
    echo ""
    for failure in "${FAILURES[@]}"; do
        echo "  ERROR: $failure"
    done
    echo ""
fi

if [[ ${#WARNINGS[@]} -gt 0 ]]; then
    echo "Warnings:"
    for warning in "${WARNINGS[@]}"; do
        echo "  WARN: $warning"
    done
    echo ""
fi

if [[ ${#FAILURES[@]} -eq 0 ]] && [[ ${#WARNINGS[@]} -eq 0 ]]; then
    echo "WP Quality Gate: PASSED"
fi

# Block only if explicitly enabled and there are failures
if [[ ${#FAILURES[@]} -gt 0 ]] && [[ "$WP_QUALITY_BLOCK" == "1" ]]; then
    exit 2
fi

exit 0
