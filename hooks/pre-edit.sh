#!/bin/bash
# Pre-Edit Hook (PHP / WordPress)
# Block edits to protected WordPress files
# Exit 0 = allow, Exit 2 = block

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE_PATH" ]]; then exit 0; fi

BASENAME=$(basename "$FILE_PATH")

# Block lock files
if [[ "$BASENAME" == "composer.lock" || "$BASENAME" == "package-lock.json" || "$BASENAME" == "yarn.lock" ]]; then
    echo "Lock files should not be edited directly. Run package manager commands instead." >&2
    exit 2
fi

# Block .git directory
if [[ "$FILE_PATH" == *"/.git/"* ]]; then
    echo "Direct edits to .git directory are not allowed. Use git commands instead." >&2
    exit 2
fi

# Block vendor directory
if [[ "$FILE_PATH" == *"/vendor/"* ]]; then
    echo "Do not edit vendored files. Modify dependencies via composer.json." >&2
    exit 2
fi

# Block node_modules
if [[ "$FILE_PATH" == *"/node_modules/"* ]]; then
    echo "Do not edit files in node_modules. Modify dependencies via package.json." >&2
    exit 2
fi

# Block WordPress core files
if [[ "$FILE_PATH" == *"/wp-admin/"* ]]; then
    echo "Do not edit WordPress core files in wp-admin/. Use hooks and filters instead." >&2
    exit 2
fi

if [[ "$FILE_PATH" == *"/wp-includes/"* ]]; then
    echo "Do not edit WordPress core files in wp-includes/. Use hooks and filters instead." >&2
    exit 2
fi

# Block uploads directory
if [[ "$FILE_PATH" == *"/wp-content/uploads/"* ]]; then
    echo "Do not edit files in wp-content/uploads/. These are user-uploaded assets." >&2
    exit 2
fi

# Block wp-config.php
if [[ "$BASENAME" == "wp-config.php" || "$BASENAME" == "wp-config-local.php" ]]; then
    echo "WordPress config files contain credentials. Edit manually for security." >&2
    exit 2
fi

# === Credential / secret leak detection ===
# Check content for hardcoded secrets (Write tool = "content", Edit tool = "new_string")
CONTENT=$(echo "$INPUT" | jq -r '.tool_input.content // .tool_input.new_string // empty' 2>/dev/null)

if [[ -n "$CONTENT" ]]; then
    # Database credentials
    if echo "$CONTENT" | grep -qiE "define\s*\(\s*['\"]DB_(PASSWORD|USER|HOST|NAME)['\"]"; then
        echo "BLOCKED: Hardcoded database credentials detected. Use wp-config.php or environment variables." >&2
        exit 2
    fi

    # API keys / secrets / tokens (generic patterns)
    if echo "$CONTENT" | grep -qiE "(api_key|api_secret|secret_key|auth_token|access_token|private_key)\s*[=:]\s*['\"][a-zA-Z0-9_\-]{16,}['\"]"; then
        echo "BLOCKED: Hardcoded API key or secret detected. Use wp_options, environment variables, or a constants file." >&2
        exit 2
    fi

    # AWS / Stripe / common service keys
    if echo "$CONTENT" | grep -qE "(AKIA[0-9A-Z]{16}|sk_live_[a-zA-Z0-9]{20,}|sk_test_[a-zA-Z0-9]{20,}|rk_live_|rk_test_)"; then
        echo "BLOCKED: Cloud/payment service key detected. Never hardcode these — use environment variables." >&2
        exit 2
    fi

    # Passwords in plain text assignments
    if echo "$CONTENT" | grep -qiE "\\\$(password|passwd|secret|token)\s*=\s*['\"][^'\"]{8,}['\"]" | grep -vqE "(sanitize_|esc_|__\(|_e\()"; then
        echo "BLOCKED: Possible hardcoded password detected. Use secure credential storage." >&2
        exit 2
    fi

    # JWT tokens (eyJ... pattern)
    if echo "$CONTENT" | grep -qE "['\"]eyJ[a-zA-Z0-9_-]{20,}\.[a-zA-Z0-9_-]+\.[a-zA-Z0-9_-]+['\"]"; then
        echo "BLOCKED: Hardcoded JWT token detected. Use environment variables or wp_options." >&2
        exit 2
    fi

    # PEM private keys
    if echo "$CONTENT" | grep -qE "-----BEGIN (RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----"; then
        echo "BLOCKED: Private key detected in source. Store keys in files outside the repo or use a secrets manager." >&2
        exit 2
    fi
fi

exit 0
