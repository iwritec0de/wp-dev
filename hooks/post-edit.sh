#!/bin/bash
# Post-Edit Hook (PHP / WordPress)
# 1. Auto-fix with PHPCBF (WordPress standard)
# 2. Scan with PHPCS/WPCS and report violations
# 3. Track changed files
# Exit 0 = always allow (informational — violations are reported, not blocked)

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then exit 0; fi
if [[ ! -f "$FILE_PATH" ]]; then exit 0; fi

EXT="${FILE_PATH##*.}"
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-.}"

# === Resolve tool paths (prefer project-local, then global) ===
find_tool() {
    local tool="$1"
    if [[ -f "$PROJECT_DIR/vendor/bin/$tool" ]]; then
        echo "$PROJECT_DIR/vendor/bin/$tool"
    elif command -v "$tool" &>/dev/null; then
        command -v "$tool"
    else
        echo ""
    fi
}

# === Resolve PHPCS standard ===
# Check for project-level phpcs.xml config first
find_standard() {
    for config in "$PROJECT_DIR/phpcs.xml" "$PROJECT_DIR/phpcs.xml.dist" "$PROJECT_DIR/.phpcs.xml.dist" "$PROJECT_DIR/.phpcs.xml"; do
        if [[ -f "$config" ]]; then
            echo "$config"
            return
        fi
    done
    # Fall back to WordPress standard
    echo "WordPress"
}

# === PHP files: PHPCBF auto-fix + PHPCS scan ===
if [[ "$EXT" == "php" ]]; then
    PHPCBF=$(find_tool "phpcbf")
    PHPCS=$(find_tool "phpcs")
    STANDARD=$(find_standard)

    # Step 1: Auto-fix with PHPCBF
    if [[ -n "$PHPCBF" ]]; then
        "$PHPCBF" --standard="$STANDARD" "$FILE_PATH" 2>/dev/null || true
    fi

    # Step 2: Scan with PHPCS and report violations
    if [[ -n "$PHPCS" ]]; then
        PHPCS_OUTPUT=$("$PHPCS" --standard="$STANDARD" --report=summary --no-colors "$FILE_PATH" 2>/dev/null) || true

        if [[ -n "$PHPCS_OUTPUT" ]] && echo "$PHPCS_OUTPUT" | grep -qE "ERRORS?|WARNINGS?"; then
            # Get the detailed report for context
            PHPCS_DETAIL=$("$PHPCS" --standard="$STANDARD" --report=source --no-colors "$FILE_PATH" 2>/dev/null) || true

            echo "" >&2
            echo "━━━ PHPCS/WPCS Violations in $(basename "$FILE_PATH") ━━━" >&2
            echo "$PHPCS_OUTPUT" >&2
            if [[ -n "$PHPCS_DETAIL" ]]; then
                echo "" >&2
                echo "$PHPCS_DETAIL" >&2
            fi
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
            echo "" >&2
            echo "Run: phpcs --standard=$STANDARD $FILE_PATH  (for full details)" >&2
        fi
    fi

# === JS/TS: ESLint + Prettier ===
elif [[ "$EXT" =~ ^(js|jsx|ts|tsx)$ ]]; then
    if [[ -f "$PROJECT_DIR/package.json" ]]; then
        # Step 1: ESLint auto-fix
        if [[ -f "$PROJECT_DIR/node_modules/.bin/eslint" ]]; then
            npx eslint --fix "$FILE_PATH" 2>/dev/null || true
        fi
        # Step 2: Prettier formatting
        if [[ -f "$PROJECT_DIR/node_modules/.bin/prettier" ]]; then
            npx prettier --write "$FILE_PATH" 2>/dev/null || true
        fi
    fi

# === CSS/SCSS: Prettier only ===
elif [[ "$EXT" =~ ^(css|scss)$ ]]; then
    if [[ -f "$PROJECT_DIR/node_modules/.bin/prettier" ]] && [[ -f "$PROJECT_DIR/package.json" ]]; then
        npx prettier --write "$FILE_PATH" 2>/dev/null || true
    fi
fi

# === Track changes ===
if [[ "$FILE_PATH" != *"/.claude/"* && -n "$CLAUDE_PROJECT_DIR" ]]; then
    LOG_FILE="$CLAUDE_PROJECT_DIR/.claude/session-changes.log"
    mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null
    echo "$FILE_PATH" >> "$LOG_FILE" 2>/dev/null || true
fi

exit 0
