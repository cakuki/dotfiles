# Get all config files except Makefile itself
GIT_CONFIG_FILES := $(filter-out %/Makefile,$(wildcard config/git/*))

# State file path
GIT_STATE := $(STATE_DIR)/git

# Phony target for applying git config
.PHONY: git
git: $(GIT_STATE)

# State file depends on config files and processing scripts
$(GIT_STATE): $(GIT_CONFIG_FILES) bin/check-template-vars bin/apply-config
	@echo "Applying git configuration..."
	@./bin/check-template-vars config/git
	@./bin/apply-config config/git
	@mkdir -p $(dir $@)
	@touch $@
	@echo "Git configuration applied successfully."

# Show what would be updated
.PHONY: git-check
git-check:
	@echo "Git config files:"
	@ls -lh $(GIT_CONFIG_FILES)
	@echo ""
	@echo "State file:"
	@ls -lh $(GIT_STATE) 2>/dev/null || echo "  Not yet applied"
