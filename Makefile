.POSIX:
.SUFFIXES:

# State directory: XDG_STATE_HOME or fallback to ~/.local/state
STATE_DIR := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)/cakuki-dotfiles

# Default target
.PHONY: all
all: git

# Include all config-specific makefiles
include config/git/Makefile

# Utility targets
.PHONY: clean
clean:
	rm -rf "$(STATE_DIR)"

.PHONY: status
status:
	@echo "State directory: $(STATE_DIR)"
	@ls -lh "$(STATE_DIR)" 2>/dev/null || echo "No state files yet"

.PHONY: rollback
rollback:
	@./bin/rollback-config

.PHONY: backups
backups:
	@echo "Available backups:"
	@./bin/list-backups

.PHONY: cleanup-backups
cleanup-backups:
	@./bin/cleanup-backups

