#!/bin/bash
# php.sh — PHP quality checks for WordPress projects
# Sourced by on-stop.sh. Uses FAILURES/WARNINGS arrays.
# Only runs checks for tools that exist — missing optional tools are WARNINGS, not FAILURES.

# ─── Syntax: php -l on changed files ────────────────────────
if command -v php &>/dev/null; then
    php_files=""
    if [[ -f "$SESSION_CHANGES_LOG" ]]; then
        php_files=$(grep -E '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null | \
                   grep -v "/vendor/" | \
                   grep -v "/node_modules/" | \
                   sort -u)
    fi

    if [[ -n "$php_files" ]]; then
        echo "  Checking PHP syntax..."
        php_errors=0
        error_files=""

        while IFS= read -r phpfile; do
            if [[ -f "$phpfile" ]]; then
                if ! php -l "$phpfile" &>/dev/null; then
                    php_errors=$((php_errors + 1))
                    error_files="$error_files $phpfile"
                fi
            fi
        done <<< "$php_files"

        if [[ "$php_errors" -gt 0 ]]; then
            FAILURES+=("PHP syntax: $php_errors file(s) with errors —$error_files")
        fi
    fi
fi

# ─── Lint: phpcs (WordPress standard) ───────────────────────
# Resolve phpcs binary (project-local first, then global)
phpcs_bin=""
if [[ -f "vendor/bin/phpcs" ]]; then
    phpcs_bin="vendor/bin/phpcs"
elif command -v phpcs &>/dev/null; then
    phpcs_bin=$(command -v phpcs)
fi

if [[ -n "$phpcs_bin" ]]; then
    # Resolve standard — project config takes precedence
    phpcs_standard="WordPress"
    for config in phpcs.xml phpcs.xml.dist .phpcs.xml.dist .phpcs.xml; do
        if [[ -f "$config" ]]; then
            phpcs_standard=""
            break
        fi
    done

    # Only scan changed PHP files
    phpcs_targets=""
    if [[ -f "$SESSION_CHANGES_LOG" ]]; then
        phpcs_targets=$(grep -E '\.php$' "$SESSION_CHANGES_LOG" 2>/dev/null | \
                       grep -v "/vendor/" | \
                       sort -u | tr '\n' ' ')
    fi

    if [[ -n "$phpcs_targets" ]]; then
        echo "  Running phpcs..."
        phpcs_cmd="$phpcs_bin"
        if [[ -n "$phpcs_standard" ]]; then
            phpcs_cmd="$phpcs_cmd --standard=$phpcs_standard"
        fi

        phpcs_output=$($phpcs_cmd $phpcs_targets 2>&1) || true
        error_count=$(echo "$phpcs_output" | grep -cE "ERROR" 2>/dev/null || echo 0)
        warning_count=$(echo "$phpcs_output" | grep -cE "WARNING" 2>/dev/null || echo 0)

        if [[ "$error_count" -gt 0 ]]; then
            FAILURES+=("phpcs: $error_count errors — run: $phpcs_bin [files] or phpcbf to auto-fix")
        fi
        if [[ "$warning_count" -gt 0 ]]; then
            WARNINGS+=("phpcs: $warning_count warnings")
        fi
    fi
else
    WARNINGS+=("phpcs not found — install: composer require --dev squizlabs/php_codesniffer wp-coding-standards/wpcs")
fi

# ─── Tests: phpunit (if configured) ─────────────────────────
if [[ -f "vendor/bin/phpunit" ]]; then
    if [[ -f "phpunit.xml" ]] || [[ -f "phpunit.xml.dist" ]]; then
        echo "  Running phpunit..."
        phpunit_output=$(vendor/bin/phpunit --no-coverage 2>&1)
        if [[ $? -ne 0 ]]; then
            failed_count=$(echo "$phpunit_output" | grep -oE "Failures: [0-9]+" | grep -oE "[0-9]+" || echo "some")
            FAILURES+=("phpunit: $failed_count test failures — run: vendor/bin/phpunit")
        fi
    fi
fi
