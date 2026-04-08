# CKK's dotfiles

My workstation setup. I aspire to make it reproducible and idempotent.

## Features

- **Makefile-based configuration management** with timestamp-based change detection
- **Environment variable templating** using `envsubst`
- **Smart variable management** - prompts only when needed, stores for reuse
- **Defensive variable validation** - refuses to apply if required variables are missing
- **Automatic backup system** - every run creates a backup before applying changes
- **Multi-level rollback** - restore any previous state with `make rollback`
- **Idempotent** - safe to run multiple times, only applies changes when needed

## Quick Start

```bash
# Apply git configuration
make git

# Check status
make status

# Clean state and reapply
make clean
make git
```

## How It Works

### Configuration Structure

```
config/
├── .known-vars           # Well-known env vars (HOME, USER, etc.)
└── git/
    ├── Makefile          # Git-specific build rules
    ├── gitconfig         # Config with frontmatter + variables
    └── gitignore_global  # Global gitignore patterns
```

### Variable Management

**Repository**: `config/.known-vars` - Common variables like `$HOME`, `$USER`, `$PATH`  
**User Config**: `~/.config/cakuki-dotfiles/git` - Config-specific variables (e.g., `EMAIL`)  
**Common User Config**: `~/.config/cakuki-dotfiles/common` - Shared variables across configs

Variables are:
1. Extracted from config files (e.g., `${EMAIL}`, `${GIT_NAME}`)
2. Checked against known vars and stored vars
3. Prompted if missing (only once!)
4. Stored in `~/.config/cakuki-dotfiles/<config-name>`
5. Substituted during application using `envsubst`

### State Tracking

State files: `~/.local/state/cakuki-dotfiles/<config-name>`

Make compares timestamps:
- If state file is newer than all config files → skip (idempotent)
- If any config file is newer → reapply

### Frontmatter Format

Config files use YAML-style frontmatter:

```gitconfig
# ---
# target: $HOME/.gitconfig
# mode: 0644
# var: USER_FULL_NAME<TAB>full name to be used in git commits<TAB>Can Kutlu Kinay
# var: USER_EMAIL<TAB>email address to be used in git commits
# var: GITHUB_USER<TAB>GitHub username for git configuration
# ---
# Note: Replace <TAB> with actual tab characters

[user]
	name = ${USER_FULL_NAME}
	email = ${USER_EMAIL}
[github]
	user = ${GITHUB_USER}
```

**Supported fields**:
- `target`: Where to install (required). Supports `~` and `$VAR` expansion
- `mode`: File permissions (optional, e.g., `0600`, `0644`)
- `var`: Variable definition with description and optional default
  - Format: `# var: VAR_NAME<TAB>description<TAB>default`
  - Fields are separated by tab characters
  - Default value is optional (can be omitted or left empty)
  - Description is shown in prompts when asking for variable values
  - Default is shown in brackets `[default]` and used if user input is empty

## Workflow Examples

### First Run
```bash
$ make git
Applying git configuration...
Checking template variables in config/git...
  Missing variables detected, prompting for values...
  full name to be used in git commits
  USER_FULL_NAME [Can Kutlu Kinay]: 
  Stored USER_FULL_NAME in ~/.config/cakuki-dotfiles/git
  email address to be used in git commits
  USER_EMAIL: can.kinay@acme.com
  Stored USER_EMAIL in ~/.config/cakuki-dotfiles/git
  GitHub username for git configuration
  GITHUB_USER: cakuki
  Stored GITHUB_USER in ~/.config/cakuki-dotfiles/git
Creating backup...
Processing: config/git/gitconfig
  Target: /Users/can.kinay/.gitconfig
  ✓ Applied
Git configuration applied successfully.
```

### Second Run (Idempotent)
```bash
$ make git
make: Nothing to be done for `git'.
```

### After Modifying Config
```bash
$ echo "# comment" >> config/git/gitconfig
$ make git
Applying git configuration...
Checking template variables in config/git...
  All variables are available
Processing: config/git/gitconfig
  ✓ Applied
```

### Adding New Variable
```bash
# Edit config/git/gitconfig, add:
# var: GPG_KEY<TAB>GPG key ID for signing commits<TAB>ABCD1234
# ...
# [commit]
#   gpgsign = true
#   gpgkey = ${GPG_KEY}

$ make git
Checking template variables in config/git...
  Missing variables detected, prompting for values...
  GPG key ID for signing commits
  GPG_KEY [ABCD1234]: 
  Stored GPG_KEY in ~/.config/cakuki-dotfiles/git
Processing: config/git/gitconfig
  ✓ Applied
```

## Available Commands

```bash
make git             # Apply git configuration
make git-check       # Show config files and state status
make status          # Show state directory contents
make clean           # Remove all state files (forces reapply)
make all             # Apply all configurations
make rollback        # Restore previous configuration state
make backups         # List available backups
make cleanup-backups # Remove backups that have been rolled back
```

## Adding New Configurations

1. Create directory: `config/<name>/`
2. Add config files with frontmatter
3. Create `config/<name>/Makefile`:

```makefile
<NAME>_CONFIG_FILES := $(filter-out %/Makefile,$(wildcard config/<name>/*))
<NAME>_STATE := $(STATE_DIR)/<name>

.PHONY: <name>
<name>: $(<NAME>_STATE)

$(<NAME>_STATE): $(<NAME>_CONFIG_FILES) bin/check-template-vars bin/apply-config
	@echo "Applying <name> configuration..."
	@./bin/check-template-vars config/<name>
	@./bin/apply-config config/<name>
	@mkdir -p $(dir $@)
	@touch $@
	@echo "<name> configuration applied successfully."
```

4. Include in main `Makefile`: `include config/<name>/Makefile`

## Backup & Rollback System

Every configuration run automatically creates a backup before making changes:

```bash
# Backups are stored in: ~/.local/state/cakuki-dotfiles/backups/<timestamp>/
# Each backup includes:
#   - .manifest: List of files that were backed up
#   - Actual backup files (or .nonexistent markers for files that didn't exist)
#   - .current: Marker pointing to the most recent backup

# Rollback to previous state
$ make rollback
Rolling back from backup: 20260408-120031
  Restored: /Users/can.kinay/.gitconfig
  Restored: /Users/can.kinay/.config/git/ignore
Rollback completed successfully

# You can rollback multiple times to go back through history
$ make rollback  # Go back one more level
$ make rollback  # And another...

# List all available backups (current marked with *)
$ make backups
Available backups:
  20260408-120031
* 20260408-120008  ← current backup
  20260408-115946

# Clean up rolled-back backups (ones newer than current)
$ make cleanup-backups
Current backup: 20260408-120008

The following rolled-back backups will be deleted:
  - 20260408-120031

Delete these backups? (y/N) y
  Deleted: 20260408-120031
Cleanup completed. 1 backup(s) removed.

# After cleanup, only current and older backups remain
$ make backups
Available backups:
* 20260408-120008
  20260408-115946
```

**Important Notes:**
- Backups are created automatically on every configuration apply
- If a file didn't exist before, rollback will remove it
- Backups persist across `make clean` (they're in a separate directory)
- Each rollback moves the "current" pointer back one step

### Cleaning Up Rolled-Back Backups

After rolling back, you may have backups that are newer than your current state (i.e., "future" backups you've rolled back from). These can be cleaned up to save space:

```bash
$ make cleanup-backups
```

The cleanup tool:
- Identifies backups newer than the current pointer
- Prompts for confirmation before deletion
- Safely removes only the rolled-back backups
- Preserves the current backup and all older backups

**When to use:** After one or more rollbacks, when you're confident you won't need to "roll forward" again

#### Special Case: Rolling Back All Backups

If you roll back all the way (past the oldest backup), the system marks the current state as `NONE`:

```bash
$ make rollback  # Keep rolling back...
Rolled back to before any backups (all backups can now be cleaned up)

$ make backups
Available backups:
Note: Rolled back to before any backups (all backups are in the future)
  20260408-152926
  20260408-152840
  20260408-120008

$ make cleanup-backups
You have rolled back to before any backups.
All backups can be removed.

The following backups will be deleted:
  - 20260408-152926
  - 20260408-152840
  - 20260408-120008

Delete all backups? (y/N) y
Cleanup completed. 3 backup(s) removed.
All backups have been cleaned up.
```

This allows you to completely clean the slate and start fresh with backups.

### Understanding Backup Markers

The `make backups` command marks the current backup with `*`:

```bash
$ make backups
Available backups:
  20260408-152926  ← newer (rolled back)
  20260408-152840  ← newer (rolled back)
* 20260408-120008  ← current (you are here)
  20260408-115946  ← older (can roll back to)
```

**Edge cases:**
- If `.current` marker is missing, a warning is shown
- If `.current` points to a non-existent backup, a warning is shown
- If `.current` contains `NONE` (rolled back past all backups), a note is shown
- Without a current marker, no backup is marked with `*`

## Defensive Variable Validation

The system strictly validates all required variables before applying configurations:

```bash
# If any required variable is missing or empty
$ make git
Error: Required variables are not set:
  - EMAIL
This is a critical error. Run 'make clean' and try again.

# This prevents partial/broken configurations from being applied
```

Variables are checked in two places:
1. **check-template-vars**: Prompts for missing variables before storing
2. **apply-config**: Verifies all required variables are set before applying

## Architecture

**bin/lib-common.sh**: Shared library functions (extract_variables, load_known_vars, etc.)  
**bin/check-template-vars**: Extracts variables from configs, checks if available, prompts if missing  
**bin/apply-config**: Validates variables, creates backup, parses frontmatter, substitutes with envsubst, applies to target  
**bin/backup-files**: Creates timestamped backups of files before modification  
**bin/rollback-config**: Restores files from most recent backup  
**config/*/Makefile**: Defines dependencies and build rules for each configuration  
**Makefile**: Main entry point, includes all config makefiles

## Requirements

- GNU Make
- Bash
- `envsubst` (GNU gettext-runtime) - for variable substitution
