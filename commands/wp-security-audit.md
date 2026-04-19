---
description: "Run a comprehensive WordPress security audit on the current project"
allowed-tools: ["Read", "Glob", "Grep", "Bash", "Task"]
---

# /wp-security-audit

Run a comprehensive security audit on the current WordPress project.

## Instructions

Load the `wordpress-security` skill for security patterns and vulnerability identification.

Delegate the audit to the `wp-security-auditor` agent by using the Task tool with the following prompt:

"Perform a comprehensive WordPress security audit on the current project. Scan all PHP files and check for:

1. **Unescaped output** — `echo $var`, `<?= $var` without `esc_html`/`esc_attr`/`esc_url`/`wp_kses`
2. **Unsanitized input** — Direct `$_GET`/`$_POST`/`$_REQUEST`/`$_SERVER` without `sanitize_*`
3. **Missing nonces** — Form/POST handling without `wp_verify_nonce`/`check_admin_referer`
4. **Raw SQL** — `$wpdb->query()`/`$wpdb->get_*()` without `$wpdb->prepare()`
5. **Missing capability checks** — `wp_ajax_`/`admin_post_` handlers without `current_user_can()`
6. **Unsafe file operations** — `file_get_contents($var)`/`include $var` instead of WP_Filesystem
7. **Direct redirects** — `header('Location:')` instead of `wp_safe_redirect()`
8. **Direct JSON** — `echo json_encode()` instead of `wp_send_json_success/error()`
9. **Hardcoded credentials** — API keys, passwords, secrets in source code
10. **Debug mode** — `WP_DEBUG` set to `true` in production configs
11. **Directory traversal** — Path manipulation without `realpath()` validation
12. **REST API auth** — Endpoints with `__return_true` as `permission_callback`

Output a structured report with:
- Severity levels: CRITICAL, WARNING, INFO
- File path and line number for each finding
- Description of the issue
- Suggested fix with code snippet
- Summary statistics (total findings by severity)

Sort findings by severity (CRITICAL first)."

After the agent completes, present the results to the user in a clear, organized format.
