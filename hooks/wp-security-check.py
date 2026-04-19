#!/usr/bin/env python3
"""
WordPress Security Check — PreToolUse Hook

Blocks insecure PHP code patterns in WordPress projects.
Exit codes:
  0 = allow (not PHP, not WP project, or no violations)
  2 = block (security violation found)
"""

import json
import os
import re
import sys
import hashlib
import logging
from pathlib import Path

# --- Configuration ---

LOG_FILE = "/tmp/wp-security-check.log"
STATE_DIR = Path.home() / ".claude"

logging.basicConfig(
    filename=LOG_FILE,
    level=logging.DEBUG,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
log = logging.getLogger("wp-security")

# --- Security Rules ---

RULES = {
    "unescaped_echo": {
        "title": "Unescaped Output",
        "description": "Raw variable output without escaping",
        "fix": "Wrap output with esc_html(), esc_attr(), esc_url(), or wp_kses_post()",
    },
    "unsanitized_input": {
        "title": "Unsanitized Superglobal",
        "description": "Direct use of $_GET/$_POST/$_REQUEST/$_SERVER without sanitization",
        "fix": "Use sanitize_text_field(), absint(), sanitize_email(), etc.",
    },
    "missing_nonce": {
        "title": "Missing Nonce Verification",
        "description": "Form/POST handling without CSRF protection",
        "fix": "Add wp_verify_nonce() or check_admin_referer() before processing $_POST data",
    },
    "raw_sql": {
        "title": "Unprepared SQL Query",
        "description": "Direct database query without $wpdb->prepare()",
        "fix": "Use $wpdb->prepare() for queries, or $wpdb->insert()/$wpdb->update()/$wpdb->delete()",
    },
    "missing_capability": {
        "title": "Missing Capability Check",
        "description": "AJAX/admin action handler without current_user_can()",
        "fix": "Add current_user_can('appropriate_capability') check at the start of the handler",
    },
    "unsafe_file_ops": {
        "title": "Unsafe File Operation",
        "description": "Direct file operations with variable paths",
        "fix": "Use WP_Filesystem API or wp_handle_upload() for file operations",
    },
    "direct_header": {
        "title": "Direct Header Redirect",
        "description": "Using header('Location:') instead of WordPress redirect functions",
        "fix": "Use wp_safe_redirect() followed by exit",
    },
    "direct_json": {
        "title": "Direct JSON Output",
        "description": "Using echo json_encode() instead of WordPress JSON functions",
        "fix": "Use wp_send_json_success() or wp_send_json_error()",
    },
}


def get_session_id():
    """Derive a session identifier from the parent process."""
    ppid = os.getppid()
    return hashlib.md5(str(ppid).encode()).hexdigest()[:12]


def get_state_file():
    """Path to the session state file for tracking shown warnings."""
    sid = get_session_id()
    return STATE_DIR / f"wp-security-state_{sid}.json"


def load_state():
    """Load the set of rules already warned about in this session."""
    sf = get_state_file()
    if sf.exists():
        try:
            data = json.loads(sf.read_text())
            return set(data.get("warned_rules", []))
        except (json.JSONDecodeError, KeyError):
            return set()
    return set()


def save_state(warned):
    """Persist warned rules for this session."""
    sf = get_state_file()
    sf.write_text(json.dumps({"warned_rules": list(warned)}))


def is_wordpress_project(project_dir):
    """Check if the given directory is a WordPress project."""
    if not project_dir or not os.path.isdir(project_dir):
        return False

    indicators = [
        os.path.join(project_dir, "wp-config.php"),
        os.path.join(project_dir, "wp-content"),
        os.path.join(project_dir, "functions.php"),
    ]

    for indicator in indicators:
        if os.path.exists(indicator):
            log.debug("WP detected via: %s", indicator)
            return True

    # Check style.css for Theme Name header
    style_css = os.path.join(project_dir, "style.css")
    if os.path.isfile(style_css):
        try:
            with open(style_css, "r", encoding="utf-8", errors="ignore") as f:
                head = f.read(2048)
            if "Theme Name:" in head:
                log.debug("WP detected via style.css Theme Name header")
                return True
        except OSError:
            pass

    # Also check parent directories (plugin/theme inside wp-content)
    current = Path(project_dir)
    for parent in current.parents:
        if (parent / "wp-config.php").exists():
            log.debug("WP detected via parent wp-config.php: %s", parent)
            return True
        if parent.name == "wp-content":
            log.debug("WP detected via wp-content parent: %s", parent)
            return True

    return False


def check_unescaped_echo(content):
    """Rule 1: echo/<?= with raw variables."""
    patterns = [
        r'echo\s+\$(?!this->)',
        r'echo\s+"[^"]*\{\$',
        r'<\?=\s*\$(?!this->)',
    ]
    # Exclude lines that already use esc_ or wp_kses
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if any(re.search(p, stripped) for p in patterns):
            if not re.search(r'\besc_\w+\s*\(', stripped) and not re.search(r'\bwp_kses', stripped):
                return i, stripped
    return None


def check_unsanitized_input(content):
    """Rule 2: Direct superglobal access without sanitization."""
    patterns = [
        r"\$_GET\[",
        r"\$_POST\[",
        r"\$_REQUEST\[",
        r"\$_SERVER\[",
    ]
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if any(re.search(p, stripped) for p in patterns):
            if not re.search(r'\bsanitize_\w+\s*\(', stripped) and \
               not re.search(r'\babsint\s*\(', stripped) and \
               not re.search(r'\bintval\s*\(', stripped) and \
               not re.search(r'\bwp_unslash\s*\(', stripped) and \
               not re.search(r'\bwp_verify_nonce\s*\(', stripped) and \
               not re.search(r'\bcheck_admin_referer\s*\(', stripped) and \
               not re.search(r'\bcheck_ajax_referer\s*\(', stripped) and \
               stripped.startswith("//"):
                continue
            if not re.search(r'\bsanitize_\w+\s*\(', stripped) and \
               not re.search(r'\babsint\s*\(', stripped) and \
               not re.search(r'\bintval\s*\(', stripped) and \
               not re.search(r'\bwp_unslash\s*\(', stripped) and \
               not re.search(r'\bwp_verify_nonce\s*\(', stripped) and \
               not re.search(r'\bcheck_admin_referer\s*\(', stripped) and \
               not re.search(r'\bcheck_ajax_referer\s*\(', stripped) and \
               not stripped.startswith("//") and \
               not stripped.startswith("*") and \
               not stripped.startswith("/*"):
                return i, stripped
    return None


def check_missing_nonce(content):
    """Rule 3: $_POST handling without nonce verification nearby."""
    if "$_POST" not in content and "$_REQUEST" not in content:
        return None

    has_post_handling = bool(re.search(r'\$_POST\[|\$_REQUEST\[', content))
    has_nonce = bool(re.search(
        r'wp_verify_nonce|check_admin_referer|check_ajax_referer',
        content,
    ))

    if has_post_handling and not has_nonce:
        # Find the first $_POST line
        lines = content.split("\n")
        for i, line in enumerate(lines, 1):
            stripped = line.strip()
            if re.search(r'\$_POST\[|\$_REQUEST\[', stripped) and \
               not stripped.startswith("//") and \
               not stripped.startswith("*"):
                return i, stripped
    return None


def check_raw_sql(content):
    """Rule 4: $wpdb queries without ->prepare()."""
    patterns = [
        r'\$wpdb\s*->\s*query\s*\(',
        r'\$wpdb\s*->\s*get_results\s*\(',
        r'\$wpdb\s*->\s*get_row\s*\(',
        r'\$wpdb\s*->\s*get_var\s*\(',
        r'\$wpdb\s*->\s*get_col\s*\(',
    ]
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if any(re.search(p, stripped) for p in patterns):
            if not re.search(r'->\s*prepare\s*\(', stripped) and \
               not re.search(r'\bprepare\b', content[max(0, content.find(stripped) - 200):content.find(stripped)]):
                # Check a wider context — maybe prepare() is on a preceding line
                start = max(0, i - 5)
                context_lines = lines[start:i]
                context_block = "\n".join(context_lines)
                if "prepare(" not in context_block:
                    return i, stripped
    return None


def check_missing_capability(content):
    """Rule 5: AJAX/admin action handlers without current_user_can."""
    # Look for wp_ajax_ or admin_post_ action registrations
    handler_pattern = r"add_action\s*\(\s*['\"](?:wp_ajax_|admin_post_)"
    if not re.search(handler_pattern, content):
        return None

    has_cap_check = bool(re.search(r'current_user_can\s*\(', content))
    if not has_cap_check:
        lines = content.split("\n")
        for i, line in enumerate(lines, 1):
            if re.search(handler_pattern, line.strip()):
                return i, line.strip()
    return None


def check_unsafe_file_ops(content):
    """Rule 6: Direct file operations with variable paths."""
    patterns = [
        r'file_get_contents\s*\(\s*\$',
        r'file_put_contents\s*\(\s*\$',
        r'include\s+\$',
        r'include_once\s+\$',
        r'require\s+\$',
        r'require_once\s+\$',
    ]
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if any(re.search(p, stripped) for p in patterns):
            if not stripped.startswith("//") and not stripped.startswith("*"):
                return i, stripped
    return None


def check_direct_header(content):
    """Rule 7: header('Location:') instead of wp_safe_redirect."""
    pattern = r"header\s*\(\s*['\"]Location:"
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if re.search(pattern, stripped, re.IGNORECASE):
            if not stripped.startswith("//") and not stripped.startswith("*"):
                return i, stripped
    return None


def check_direct_json(content):
    """Rule 8: echo json_encode instead of wp_send_json."""
    pattern = r'echo\s+json_encode\s*\('
    lines = content.split("\n")
    for i, line in enumerate(lines, 1):
        stripped = line.strip()
        if re.search(pattern, stripped):
            if not stripped.startswith("//") and not stripped.startswith("*"):
                return i, stripped
    return None


CHECKERS = {
    "unescaped_echo": check_unescaped_echo,
    "unsanitized_input": check_unsanitized_input,
    "missing_nonce": check_missing_nonce,
    "raw_sql": check_raw_sql,
    "missing_capability": check_missing_capability,
    "unsafe_file_ops": check_unsafe_file_ops,
    "direct_header": check_direct_header,
    "direct_json": check_direct_json,
}


def get_php_content(tool_input):
    """Extract file path and PHP content from tool input."""
    file_path = tool_input.get("file_path", "")

    if not file_path.endswith(".php"):
        return None, None

    # For Write tool, content is in "content"
    content = tool_input.get("content", "")

    # For Edit tool, content is in "new_string"
    if not content:
        content = tool_input.get("new_string", "")

    return file_path, content


def format_block_message(rule_id, rule, line_num, line_content):
    """Format a human-readable block message."""
    return (
        f"\n{'=' * 60}\n"
        f"BLOCKED: {rule['title']}\n"
        f"{'=' * 60}\n"
        f"Rule: {rule_id}\n"
        f"Line {line_num}: {line_content[:120]}\n\n"
        f"Issue: {rule['description']}\n"
        f"Fix: {rule['fix']}\n"
        f"{'=' * 60}\n"
    )


def main():
    try:
        raw = sys.stdin.read()
        tool_input = json.loads(raw)
    except (json.JSONDecodeError, ValueError) as e:
        log.error("Failed to parse tool input: %s", e)
        sys.exit(0)

    log.debug("Tool input keys: %s", list(tool_input.keys()))

    file_path, content = get_php_content(tool_input)

    if file_path is None:
        log.debug("Not a PHP file, passing through")
        sys.exit(0)

    if not content:
        log.debug("No content to check, passing through")
        sys.exit(0)

    log.debug("Checking PHP file: %s", file_path)

    # Determine project directory
    project_dir = os.environ.get("CLAUDE_PROJECT_DIR", "")
    if not project_dir:
        project_dir = os.getcwd()

    if not is_wordpress_project(project_dir):
        log.debug("Not a WordPress project (%s), passing through", project_dir)
        sys.exit(0)

    log.info("WordPress project detected, scanning: %s", file_path)

    # Load session state
    warned = load_state()

    # Run all checks
    for rule_id, checker in CHECKERS.items():
        result = checker(content)
        if result is not None:
            line_num, line_content = result
            log.warning("Violation [%s] at line %d: %s", rule_id, line_num, line_content[:80])

            if rule_id in warned:
                log.info("Rule %s already warned this session, allowing", rule_id)
                continue

            # First offense — block
            warned.add(rule_id)
            save_state(warned)

            msg = format_block_message(rule_id, RULES[rule_id], line_num, line_content)
            print(msg, file=sys.stderr)
            sys.exit(2)

    log.debug("All checks passed for: %s", file_path)
    sys.exit(0)


if __name__ == "__main__":
    main()
