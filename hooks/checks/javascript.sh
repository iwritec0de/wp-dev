#!/bin/bash
# javascript.sh — JS/TS quality checks for WordPress projects (Gutenberg blocks)
# Sourced by on-stop.sh. Uses FAILURES/WARNINGS arrays.
# Only runs if package.json exists and JS/TS files were changed.

if [[ ! -f "package.json" ]]; then return 0 2>/dev/null || exit 0; fi

# Check if any JS/TS files were actually changed
js_files=""
if [[ -f "$SESSION_CHANGES_LOG" ]]; then
    js_files=$(grep -E '\.(ts|tsx|js|jsx)$' "$SESSION_CHANGES_LOG" 2>/dev/null | \
              grep -v "/node_modules/" | \
              grep -v "/build/" | \
              grep -v "/dist/" | \
              sort -u)
fi
if [[ -z "$js_files" ]]; then return 0 2>/dev/null || exit 0; fi

# ─── TypeScript: type checking ───────────────────────────────
if [[ -f "tsconfig.json" ]] && [[ -f "node_modules/.bin/tsc" ]]; then
    echo "  Checking TypeScript types..."
    tsc_output=$(npx tsc --noEmit 2>&1) || true
    tsc_errors=$(echo "$tsc_output" | grep -c "error TS" 2>/dev/null || echo 0)
    if [[ "$tsc_errors" -gt 0 ]]; then
        FAILURES+=("TypeScript: $tsc_errors type errors — run: npx tsc --noEmit")
    fi
fi

# ─── Lint: eslint ────────────────────────────────────────────
if [[ -f "node_modules/.bin/eslint" ]]; then
    echo "  Running eslint..."
    eslint_output=$(npx eslint $js_files 2>&1) || true
    error_count=$(echo "$eslint_output" | grep -cE "^\s+[0-9]+:[0-9]+\s+error" 2>/dev/null || echo 0)
    warning_count=$(echo "$eslint_output" | grep -cE "^\s+[0-9]+:[0-9]+\s+warning" 2>/dev/null || echo 0)

    if [[ "$error_count" -gt 0 ]]; then
        FAILURES+=("eslint: $error_count errors — run: npx eslint . --fix")
    fi
    if [[ "$warning_count" -gt 0 ]]; then
        WARNINGS+=("eslint: $warning_count warnings")
    fi
fi

# ─── Format: prettier ───────────────────────────────────────
if [[ -f "node_modules/.bin/prettier" ]]; then
    echo "  Checking prettier..."
    # Check all changed front-end files (JS/TS/CSS/SCSS)
    prettier_files=""
    if [[ -f "$SESSION_CHANGES_LOG" ]]; then
        prettier_files=$(grep -E '\.(ts|tsx|js|jsx|css|scss|json)$' "$SESSION_CHANGES_LOG" 2>/dev/null | \
                        grep -v "/node_modules/" | \
                        grep -v "/build/" | \
                        sort -u)
    fi

    if [[ -n "$prettier_files" ]]; then
        prettier_output=$(npx prettier --check $prettier_files 2>&1) || true
        if echo "$prettier_output" | grep -qE "^\[warn\]|Forgot to run"; then
            unformatted=$(echo "$prettier_files" | wc -l | tr -d ' ')
            WARNINGS+=("prettier: $unformatted file(s) may need formatting — run: npx prettier --write .")
        fi
    fi
fi
