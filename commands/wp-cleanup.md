---
description: "Find and clean up unused PHP code, Composer dependencies, imports, and dead code in WordPress projects"
argument-hint: "[scan|fix|deps|imports|unused-code|config|init]"
allowed-tools: ["Bash", "Read", "Grep", "Glob", "Edit", "Write"]
---

# /wp-cleanup

Find and remove unused code, dependencies, imports, and dead code in PHP/WordPress projects.

Load the `php-cleanup` skill for tool configuration, WordPress hook-aware false positive handling, and safe removal workflows.

## Usage
```
/wp-cleanup [scan|fix|deps|imports|unused-code|config|init]
```

## Arguments

Parse `$ARGUMENTS` to extract the subcommand:
- **scan** (default) — Full audit across all tools with consolidated report
- **fix** — Interactive guided cleanup in safe order
- **deps** — Focus on unused and missing Composer dependencies
- **imports** — Focus on unused `use` statements with auto-fix
- **unused-code** — Focus on dead classes, methods, functions, and properties via Psalm
- **config** — Show current tool configurations and readiness status
- **init** — Set up the full cleanup toolchain for the project

## Instructions

### Pre-flight Check

Before any subcommand:

1. Verify this is a PHP project (`composer.json` exists).
2. Check if it's a WordPress project (look for WordPress indicators: plugin headers in main PHP file, `wp-` prefixed directories, `add_action`/`add_filter` usage, `style.css` with `Theme Name:` header).
3. Check which tools are installed:
   ```bash
   composer show icanhazstring/composer-unused 2>/dev/null && echo "composer-unused: installed"
   composer show maglnet/composer-require-checker 2>/dev/null && echo "require-checker: installed"
   composer show vimeo/psalm 2>/dev/null && echo "psalm: installed"
   composer show php-stubs/wordpress-stubs 2>/dev/null && echo "wp-stubs: installed"
   composer show friendsofphp/php-cs-fixer 2>/dev/null && echo "php-cs-fixer: installed"
   ```
4. Report any missing tools and offer to install them before proceeding.

### /wp-cleanup scan

Run all available tools and present a consolidated report:

1. **Unused dependencies** (if composer-unused installed):
   ```bash
   composer unused --output-format=json 2>/dev/null
   ```

2. **Missing dependencies** (if composer-require-checker installed):
   ```bash
   vendor/bin/composer-require-checker check --output=json 2>/dev/null
   ```

3. **Unused imports** (if php-cs-fixer installed):
   ```bash
   vendor/bin/php-cs-fixer fix --dry-run --diff --rules='{"no_unused_imports": true}' 2>&1
   ```

4. **Dead code** (if Psalm installed):
   ```bash
   vendor/bin/psalm --find-unused-code --output-format=json 2>/dev/null
   ```

5. **WordPress hook cross-reference** — If this is a WordPress project and Psalm found unused code, run the hook-aware filter:
   - Grep the codebase for `add_action`, `add_filter`, `add_shortcode`, `register_rest_route`, `register_block_type`, `register_widget`, `register_activation_hook`, `register_deactivation_hook`.
   - Extract callback method/function names from those registrations.
   - Compare against Psalm's unused findings.
   - Separate results into "genuinely unused" and "hook-registered (likely valid)".

6. Present consolidated report:
   ```
   ## PHP Cleanup Scan Results

   | Category | Tool | Count | Severity |
   |----------|------|-------|----------|
   | Missing dependencies | require-checker | X | CRITICAL |
   | Unused dependencies | composer-unused | X | HIGH |
   | Unused imports | php-cs-fixer | X | LOW |
   | Unused code (genuine) | psalm | X | MEDIUM |
   | Unused code (hook callbacks) | psalm + grep | X | FALSE POSITIVE |

   ### Missing Dependencies (CRITICAL)
   [List with symbol name and where it's used]

   ### Unused Dependencies (HIGH)
   [List with package name]

   ### Genuinely Unused Code (MEDIUM)
   [List with file:line, class/method name, and type]

   ### Hook-Registered Callbacks (Filtered)
   [List of items Psalm flagged but are registered via add_action/add_filter — no action needed]

   ### Unused Imports (LOW)
   [Count of files with unused use statements]
   ```

7. Suggest next steps based on findings.

### /wp-cleanup fix

Interactive guided cleanup following the safe removal order from the php-cleanup skill:

1. **Step 1 — Missing dependencies:**
   ```bash
   vendor/bin/composer-require-checker check 2>/dev/null
   ```
   - For each missing dependency, identify the package that provides the symbol.
   - Suggest `composer require <package>` commands.
   - Ask the user to confirm before installing.

2. **Step 2 — Unused dependencies:**
   ```bash
   composer unused 2>/dev/null
   ```
   - Show each unused dependency.
   - Cross-check: grep the project for any dynamic or string-based usage that composer-unused might miss:
     ```bash
     grep -rn "<package-name>" --include="*.php" --include="*.json" --include="*.yml" --include="*.yaml" .
     ```
   - For each, recommend `composer remove <package>` or explain why it's a false positive.
   - After user confirms, remove:
     ```bash
     composer remove <package1> <package2> ...
     ```

3. **Step 3 — Unused imports:**
   ```bash
   # Preview
   vendor/bin/php-cs-fixer fix --dry-run --diff --rules='{"no_unused_imports": true}'
   ```
   - Show the diff to the user.
   - After confirmation:
     ```bash
     vendor/bin/php-cs-fixer fix --rules='{"no_unused_imports": true}'
     ```

4. **Step 4 — Dead code:**
   ```bash
   vendor/bin/psalm --find-unused-code --output-format=json
   ```
   - Run the WordPress hook cross-reference to filter false positives.
   - Present only genuinely unused code grouped by type (classes, methods, functions, properties).
   - For each item, show the file path, line number, and a brief summary.
   - Do NOT auto-delete code. Present the list and let the user decide what to remove.
   - For items the user approves, remove the code using the Edit tool.

5. **Step 5 — Verify:**
   ```bash
   composer install
   vendor/bin/psalm 2>&1 | tail -10
   vendor/bin/phpunit 2>&1 | tail -10
   ```
   - If any check fails, identify what broke and suggest reverting with `git checkout -- <file>`.

6. Final re-scan:
   ```bash
   composer unused 2>/dev/null
   vendor/bin/psalm --find-unused-code 2>&1 | tail -20
   ```
   Report remaining items or confirm clean status.

### /wp-cleanup deps

Focused Composer dependency analysis:

1. **Missing dependencies:**
   ```bash
   vendor/bin/composer-require-checker check 2>/dev/null
   ```
   - For each unknown symbol, identify:
     - The file and line where it's used
     - The likely Composer package that provides it
     - Whether it's a WordPress core symbol (should be whitelisted, not installed)
   - If WordPress symbols are flagged, check for `composer-require-checker.json` and suggest adding them to the whitelist.

2. **Unused dependencies:**
   ```bash
   composer unused 2>/dev/null
   ```
   - For each unused package:
     - Show the package name and version
     - Check if it's a type stub package (e.g., `php-stubs/*`) — these are expected to appear unused
     - Check if it's used in scripts defined in `composer.json`
     - Check if it's a WordPress plugin installed via Composer (wpackagist)
   - Categorize as: safe to remove, type stubs (keep), or needs investigation

3. **Duplicate/conflicting versions** (if applicable):
   ```bash
   composer show --tree 2>/dev/null | head -50
   ```

4. Present results with recommended actions.

### /wp-cleanup imports

Focused unused `use` statement analysis and auto-fix:

1. Check if php-cs-fixer is installed. If not, check for phpcs as an alternative.

2. **Preview unused imports:**
   ```bash
   vendor/bin/php-cs-fixer fix --dry-run --diff --rules='{"no_unused_imports": true}'
   ```

3. Show a summary:
   ```
   ## Unused Imports

   | File | Unused Imports |
   |------|----------------|
   | src/Admin/Settings.php | 2 |
   | src/Frontend/Shortcodes.php | 1 |
   | ... | ... |

   Total: X unused imports across Y files
   ```

4. Show the full diff for the user to review.

5. Offer to auto-fix:
   ```bash
   vendor/bin/php-cs-fixer fix --rules='{"no_unused_imports": true}'
   ```

6. Optionally, also sort imports after cleanup:
   ```bash
   vendor/bin/php-cs-fixer fix --rules='{"no_unused_imports": true, "ordered_imports": {"sort_algorithm": "alpha"}}'
   ```

### /wp-cleanup unused-code

Focused dead code analysis via Psalm with WordPress hook awareness:

1. Check Psalm is installed and `psalm.xml` exists.

2. Run Psalm with unused code detection:
   ```bash
   vendor/bin/psalm --find-unused-code --output-format=json
   ```

3. Parse the JSON output and categorize findings:
   - **Unused classes** (`UnusedClass`)
   - **Unused methods** (`PossiblyUnusedMethod`)
   - **Unused properties** (`PossiblyUnusedProperty`)
   - **Unused functions** (`UnusedFunction` or `PossiblyUnusedFunction`)
   - **Unused variables** (`UnusedVariable`)
   - **Unused parameters** (`UnusedParam`)

4. **WordPress hook cross-reference:**
   - Grep for all hook registration patterns in the codebase.
   - Extract every callback method/function name registered via `add_action`, `add_filter`, `add_shortcode`, `register_rest_route`, `register_block_type`, `register_widget`, `register_activation_hook`, `register_deactivation_hook`.
   - Remove any Psalm finding that matches a hook-registered callback.
   - Also check for:
     - Methods referenced in REST route `callback` and `permission_callback` arrays
     - Methods referenced in `register_block_type` render callbacks
     - Classes used in `register_widget()` calls
     - Functions passed to WordPress cron hooks

5. Present two separate lists:

   **Genuinely Unused Code:**
   ```
   | Type | Name | File | Line |
   |------|------|------|------|
   | Method | OldHelper::format_date() | src/Helpers/OldHelper.php | 45 |
   | Class | DeprecatedWidget | src/Widgets/DeprecatedWidget.php | 1 |
   | ... | ... | ... | ... |
   ```

   **Hook-Registered (Filtered — No Action Needed):**
   ```
   | Method | Registered Via | Hook |
   |--------|---------------|------|
   | Admin::enqueue_scripts() | add_action | admin_enqueue_scripts |
   | Ajax::handle_save() | add_action | wp_ajax_my_save |
   | ... | ... | ... |
   ```

6. For genuinely unused items, offer guidance:
   - Unused private methods/properties: safe to remove
   - Unused public methods: may be part of public API — flag for review
   - Unused classes with no references: likely safe to remove entirely
   - Unused parameters: usually leave alone unless doing a major refactor

### /wp-cleanup config

Show current tool configuration and readiness:

1. **Tool availability:**
   ```
   | Tool | Status | Version |
   |------|--------|---------|
   | composer-unused | Installed | X.X.X |
   | composer-require-checker | Not installed | — |
   | psalm | Installed | X.X.X |
   | wordpress-stubs | Installed | X.X.X |
   | php-cs-fixer | Installed | X.X.X |
   ```

2. **Configuration files:**
   Check for and display status of:
   - `psalm.xml` or `psalm.xml.dist`
   - `.php-cs-fixer.php` or `.php-cs-fixer.dist.php`
   - `composer-unused.php`
   - `composer-require-checker.json`
   - `phpcs.xml` or `phpcs.xml.dist`

3. **WordPress detection:**
   - Is this a WordPress plugin? (check plugin headers)
   - Is this a WordPress theme? (check `style.css` header)
   - Are WordPress stubs installed?
   - Is `psalm.xml` configured with WordPress stubs?

4. **Recommendations:**
   - Missing tools to install
   - Missing config files to create
   - WordPress stubs not configured in Psalm
   - Suggested `composer.json` scripts to add

### /wp-cleanup init

Set up the full cleanup toolchain for the project:

1. **Detect project type:**
   - WordPress plugin vs theme vs generic PHP
   - Existing Composer setup
   - PHP version from `composer.json` or `php -v`

2. **Install tools:**
   ```bash
   composer require --dev \
     icanhazstring/composer-unused \
     maglnet/composer-require-checker \
     vimeo/psalm \
     friendsofphp/php-cs-fixer
   ```
   If WordPress project:
   ```bash
   composer require --dev php-stubs/wordpress-stubs
   ```
   Ask the user to confirm before installing.

3. **Generate Psalm config** (if `psalm.xml` doesn't exist):
   ```bash
   vendor/bin/psalm --init src/ 4
   ```
   Then modify `psalm.xml` to:
   - Set `findUnusedCode="true"`
   - Add WordPress stubs if applicable
   - Configure `<projectFiles>` to match the project's source directories
   - Add `<ignoreFiles>` for vendor, node_modules, build, tests

4. **Generate PHP-CS-Fixer config** (if not present):
   Create `.php-cs-fixer.php` with the `no_unused_imports` and `ordered_imports` rules, scoped to the project's source directories.

5. **Generate composer-require-checker config** (if WordPress project):
   Create `composer-require-checker.json` with the WordPress symbol whitelist from the php-cleanup skill.

6. **Add Composer scripts:**
   Add to `composer.json` `scripts` section if not already present:
   ```json
   {
     "scripts": {
       "unused": "composer-unused",
       "check-deps": "composer-require-checker check",
       "psalm": "psalm",
       "psalm:unused": "psalm --find-unused-code",
       "cs:fix": "php-cs-fixer fix",
       "cs:check": "php-cs-fixer fix --dry-run --diff",
       "cleanup": [
         "@check-deps",
         "@unused",
         "@cs:check",
         "@psalm:unused"
       ]
     }
   }
   ```

7. **Run initial scan:**
   ```bash
   composer run cleanup
   ```
   Review output and adjust configs for any obvious false positives.

8. Show the user the final configuration and initial scan summary.
