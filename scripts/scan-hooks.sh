#!/bin/bash
# scan-hooks.sh — Scan PHP source for custom WordPress hooks
# Finds do_action() / apply_filters() calls, generates docs/hooks-reference.md
# Usage: scan-hooks.sh [project-dir]
#
# - Skips vendor/, node_modules/, wp-admin/, wp-includes/
# - Skips WordPress core hooks (wp_, admin_, the_, etc.)
# - Preserves manually-written descriptions in existing reference doc
# - Reports new/removed hooks to stdout
#
# Compatible with bash 3.x (macOS default) — no associative arrays.

set -euo pipefail

PROJECT_DIR="${1:-${CLAUDE_PROJECT_DIR:-$(pwd)}}"
cd "$PROJECT_DIR" 2>/dev/null || { echo "scan-hooks: cannot cd to $PROJECT_DIR" >&2; exit 1; }

DOCS_DIR="$PROJECT_DIR/docs"
HOOKS_REF="$DOCS_DIR/hooks-reference.md"

# Temp files for data storage (bash 3.x compat — no associative arrays)
TMPDIR_SCAN=$(mktemp -d)
trap 'rm -rf "$TMPDIR_SCAN"' EXIT

HOOKS_FILE="$TMPDIR_SCAN/hooks.tsv"         # name\ttype\tfile\tline\tparams\tcontext
DESCRIPTIONS_FILE="$TMPDIR_SCAN/descs.tsv"   # name\tdescription
OLD_HOOKS_FILE="$TMPDIR_SCAN/old_hooks.txt"  # one hook name per line
NEW_HOOKS_FILE="$TMPDIR_SCAN/new_hooks.txt"
REMOVED_HOOKS_FILE="$TMPDIR_SCAN/removed_hooks.txt"

touch "$HOOKS_FILE" "$DESCRIPTIONS_FILE" "$OLD_HOOKS_FILE"

# ─── Core WP hook prefixes to skip ────────────────────────────
CORE_PREFIXES=(
  "wp_" "admin_" "the_" "get_" "pre_" "post_" "edit_" "save_" "delete_"
  "add_" "remove_" "update_" "set_" "is_" "check_" "do_" "after_" "before_"
  "init" "login_" "logout_" "register_" "activate_" "deactivate_"
  "switch_" "comment_" "template_" "widgets_" "sidebar_" "dynamic_sidebar"
  "customize_" "rest_api_" "rest_" "heartbeat_" "oembed_" "auth_"
  "wp_ajax_" "wp_ajax_nopriv_" "manage_" "bulk_actions" "restrict_manage"
  "user_" "profile_" "personal_" "show_user_" "phpmailer_init"
  "muplugins_loaded" "plugins_loaded" "after_setup_theme" "shutdown"
  "all" "sanitize_" "clean_" "transition_" "parse_" "request"
  "send_headers" "posts_" "query" "pre_get_" "the_post" "loop_"
  "body_class" "post_class" "nav_menu_" "page_template"
  "attachment_" "media_" "image_" "upload_" "load-" "current_screen"
  "in_admin_" "network_admin_" "user_admin_" "admin_bar_" "admin_notices"
  "admin_menu" "admin_init" "admin_head" "admin_footer" "admin_enqueue"
  "enqueue_" "wp_enqueue_" "wp_print_" "wp_head" "wp_footer" "wp_body_open"
  "wp_loaded" "wp_dashboard_" "wp_before_admin_bar_render"
  "plugin_action_" "plugin_row_" "upgrader_" "option_" "site_option_"
  "theme_" "stylesheet_" "locale" "gettext" "ngettext" "translations_"
  "cron_" "schedule_" "wp_mail" "retrieve_password" "lostpassword_"
  "xmlrpc_" "pingback_" "trackback_" "rss_" "atom_" "rdf_" "commentsrss"
  "category_" "tag_" "term_" "taxonomy_" "registered_taxonomy"
  "registered_post_type" "post_type_" "rewrite_" "permalink_"
  "redirect_" "allowed_redirect" "wp_redirect" "auth_redirect"
)

is_core_hook() {
  local hook="$1"
  for prefix in "${CORE_PREFIXES[@]}"; do
    case "$hook" in
      "${prefix}"*) return 0 ;;
    esac
  done
  return 1
}

# ─── Detect project prefix from plugin header or CLAUDE.md ────
detect_prefix() {
  local main_file
  main_file=$(grep -rl "Plugin Name:" ./*.php 2>/dev/null | head -1 || true)
  if [[ -z "$main_file" ]]; then
    main_file=$(grep -rl "Plugin Name:" ./wp-content/plugins/*/*.php 2>/dev/null | head -1 || true)
  fi

  if [[ -n "$main_file" ]]; then
    local text_domain
    text_domain=$(grep -i "Text Domain:" "$main_file" 2>/dev/null | head -1 | sed 's/.*Text Domain:[[:space:]]*//' | tr -d '[:space:]' | tr '-' '_')
    if [[ -n "$text_domain" ]]; then
      echo "$text_domain"
      return
    fi
  fi

  if [[ -f "CLAUDE.md" ]]; then
    local prefix
    prefix=$(grep -iE "hook.prefix|function.prefix|plugin.prefix" CLAUDE.md 2>/dev/null | head -1 | sed 's/.*:[[:space:]]*//' | tr -d '[:space:]' || true)
    if [[ -n "$prefix" ]]; then
      echo "$prefix"
      return
    fi
  fi

  echo ""
}

PROJECT_PREFIX=$(detect_prefix)

# ─── Load existing descriptions from reference doc ────────────
load_existing_descriptions() {
  if [[ ! -f "$HOOKS_REF" ]]; then return; fi

  while IFS= read -r line; do
    # Match table rows: | `hook_name` | ... | description |
    if echo "$line" | grep -qE '^\|[[:space:]]*`[a-zA-Z0-9_]+`'; then
      local hook_name desc
      hook_name=$(echo "$line" | sed -n 's/^|[[:space:]]*`\([a-zA-Z0-9_]*\)`.*/\1/p')
      # Extract last content column (description)
      desc=$(echo "$line" | awk -F'|' '{print $(NF-1)}' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
      if [[ -n "$hook_name" && -n "$desc" && "$desc" != "<!-- TODO: describe -->" ]]; then
        printf '%s\t%s\n' "$hook_name" "$desc" >> "$DESCRIPTIONS_FILE"
      fi
    fi
  done < "$HOOKS_REF"
}

load_existing_descriptions

# Helper: look up a saved description
get_description() {
  local hook="$1"
  local desc
  desc=$(grep -m1 "^${hook}	" "$DESCRIPTIONS_FILE" 2>/dev/null | cut -f2-)
  if [[ -n "$desc" ]]; then
    echo "$desc"
  else
    echo "<!-- TODO: describe -->"
  fi
}

# Helper: check if hook already recorded
hook_exists() {
  grep -q "^${1}	" "$HOOKS_FILE" 2>/dev/null
}

# ─── Scan PHP files for hooks ─────────────────────────────────
scan_hooks() {
  local pattern='(do_action|do_action_ref_array|apply_filters|apply_filters_ref_array)[[:space:]]*\('

  while IFS= read -r grep_line; do
    # Split on first colon (file), second colon (line number), rest (match)
    local file line_num match
    file=$(echo "$grep_line" | cut -d: -f1)
    line_num=$(echo "$grep_line" | cut -d: -f2)
    match=$(echo "$grep_line" | cut -d: -f3-)

    # Extract hook name — first string argument in single or double quotes
    # Use awk to avoid bash/sed quote-escaping issues
    local hook_name
    hook_name=$(echo "$match" | awk -F"'" '{if(NF>=3) print $2}')
    if [[ -z "$hook_name" ]]; then
      # Try double quotes
      hook_name=$(echo "$match" | awk -F'"' '{if(NF>=3) print $2}')
    fi
    # Validate: must be a valid identifier (letters, numbers, underscores only)
    if [[ -z "$hook_name" ]] || ! echo "$hook_name" | grep -qE '^[a-zA-Z_][a-zA-Z0-9_]*$'; then
      continue
    fi

    # Skip dynamic hooks (variable in hook name position)
    if echo "$match" | grep -qE "(do_action|apply_filters)[[:space:]]*\([[:space:]]*\\$"; then continue; fi

    # Skip core WP hooks
    if is_core_hook "$hook_name"; then continue; fi

    # Determine type
    local hook_type="action"
    if echo "$match" | grep -q "apply_filters"; then
      hook_type="filter"
    fi

    # Extract parameters (everything after hook name in the call)
    local params
    params=$(echo "$match" | sed "s/.*['\"][a-zA-Z0-9_]*['\"][[:space:]]*,[[:space:]]*//" | sed 's/[[:space:]]*)[[:space:]]*;.*//' | sed 's/[[:space:]]*$//')
    if [[ "$params" == *"$hook_name"* ]] || [[ -z "$params" ]]; then
      params="-"
    fi

    # Try to find enclosing function name
    local context="-"
    if [[ -f "$file" ]]; then
      local func_line
      func_line=$(head -n "$line_num" "$file" 2>/dev/null | grep -n "function " | tail -1 || true)
      if [[ -n "$func_line" ]]; then
        context=$(echo "$func_line" | sed -n 's/.*function[[:space:]]*\([a-zA-Z0-9_]*\).*/\1/p' | head -1)
        [[ -z "$context" ]] && context="-"
      fi
    fi

    # Clean up file path (relative)
    file="${file#./}"

    # Store (first occurrence wins — dedup by name)
    if ! hook_exists "$hook_name"; then
      printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$hook_name" "$hook_type" "$file" "$line_num" "$params" "$context" >> "$HOOKS_FILE"
    fi

  done < <(grep -rnE "$pattern" \
    --include="*.php" \
    --exclude-dir=vendor \
    --exclude-dir=node_modules \
    --exclude-dir=wp-admin \
    --exclude-dir=wp-includes \
    . 2>/dev/null | grep -v "wp-content/uploads" || true)
}

scan_hooks

# ─── Diff against existing hooks ──────────────────────────────
if [[ -f "$HOOKS_REF" ]]; then
  while IFS= read -r line; do
    if echo "$line" | grep -qE '^\|[[:space:]]*`[a-zA-Z0-9_]+`'; then
      local_hook=$(echo "$line" | sed -n 's/^|[[:space:]]*`\([a-zA-Z0-9_]*\)`.*/\1/p')
      if [[ -n "$local_hook" ]]; then
        echo "$local_hook" >> "$OLD_HOOKS_FILE"
      fi
    fi
  done < "$HOOKS_REF"
fi

# New hooks = in HOOKS_FILE but not in OLD_HOOKS_FILE
cut -f1 "$HOOKS_FILE" | sort > "$TMPDIR_SCAN/current_sorted.txt"
sort "$OLD_HOOKS_FILE" > "$TMPDIR_SCAN/old_sorted.txt"

comm -23 "$TMPDIR_SCAN/current_sorted.txt" "$TMPDIR_SCAN/old_sorted.txt" > "$NEW_HOOKS_FILE" 2>/dev/null || true
comm -23 "$TMPDIR_SCAN/old_sorted.txt" "$TMPDIR_SCAN/current_sorted.txt" > "$REMOVED_HOOKS_FILE" 2>/dev/null || true

# ─── Generate docs/hooks-reference.md ─────────────────────────
HOOK_COUNT=$(wc -l < "$HOOKS_FILE" | tr -d '[:space:]')

if [[ "$HOOK_COUNT" -eq 0 ]]; then
  if [[ -f "$HOOKS_REF" ]]; then
    echo "    No custom hooks found in PHP source."
  fi
  exit 0
fi

mkdir -p "$DOCS_DIR"

NEW_COUNT=$(wc -l < "$NEW_HOOKS_FILE" | tr -d '[:space:]')

{
  echo "# Custom Hooks Reference"
  echo ""
  echo "<!-- Auto-generated by scan-hooks.sh — manual descriptions are preserved -->"
  echo "<!-- Last scanned: $(date '+%Y-%m-%d %H:%M:%S') -->"
  if [[ -n "$PROJECT_PREFIX" ]]; then
    echo "<!-- Project prefix: ${PROJECT_PREFIX} -->"
  fi
  echo ""
  echo "## Actions"
  echo ""
  echo "| Hook | File | Line | Function | Description |"
  echo "|------|------|------|----------|-------------|"

  while IFS=$'\t' read -r name type file line params context; do
    if [[ "$type" != "action" ]]; then continue; fi
    local_desc=$(get_description "$name")
    echo "| \`$name\` | \`$file\` | $line | \`$context\` | $local_desc |"
  done < "$HOOKS_FILE"

  echo ""
  echo "## Filters"
  echo ""
  echo "| Hook | File | Line | Function | Description |"
  echo "|------|------|------|----------|-------------|"

  while IFS=$'\t' read -r name type file line params context; do
    if [[ "$type" != "filter" ]]; then continue; fi
    local_desc=$(get_description "$name")
    echo "| \`$name\` | \`$file\` | $line | \`$context\` | $local_desc |"
  done < "$HOOKS_FILE"

  echo ""
  echo "---"
  echo ""
  echo "*${HOOK_COUNT} custom hooks found (${NEW_COUNT} new since last scan)*"
} > "$HOOKS_REF"

# ─── Report changes ───────────────────────────────────────────
changes=0

if [[ -s "$NEW_HOOKS_FILE" ]]; then
  new_list=$(tr '\n' ' ' < "$NEW_HOOKS_FILE")
  echo "    + New hooks: $new_list"
  changes=1
fi

if [[ -s "$REMOVED_HOOKS_FILE" ]]; then
  removed_list=$(tr '\n' ' ' < "$REMOVED_HOOKS_FILE")
  echo "    - Removed hooks: $removed_list"
  changes=1
fi

if [[ $changes -eq 0 ]]; then
  if [[ "${SCAN_HOOKS_VERBOSE:-0}" == "1" ]]; then
    echo "    No hook changes detected (${HOOK_COUNT} hooks documented)"
  fi
fi

exit 0
