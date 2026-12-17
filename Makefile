.DEFAULT_GOAL := help

APPFILES := $(CURDIR)/appfiles
DOTFILES := $(CURDIR)/dotfiles
SCRIPTS := $(CURDIR)/scripts
OS_NAME := $(shell uname -s)
SHELL := /bin/bash


# First-run setup (system packages, Homebrew, Git identity, Brewfile choice) is
# scripts/init.sh; every target here assumes it has run and never prompts,
# except brew_install / brew_dump when no Brewfile choice is saved yet.
ifeq ($(OS_NAME),Linux)
    BREW := $(or $(shell command -v brew 2>/dev/null),/home/linuxbrew/.linuxbrew/bin/brew)
    BREW_DUMP_FLAGS := --no-winget
else ifeq ($(OS_NAME),Darwin)
    BREW := $(or $(shell command -v brew 2>/dev/null),/opt/homebrew/bin/brew)
    BREW_DUMP_FLAGS :=
else
    $(error Unsupported operating system: $(OS_NAME))
endif
# Recipes see brew-installed tools (nvim, ...) even if this shell never ran `brew shellenv`
ifneq ($(wildcard $(BREW)),)
    export PATH := $(patsubst %/,%,$(dir $(BREW))):$(PATH)
endif
BREW_MISSING := { echo "brew not found at $(BREW); run scripts/init.sh first" >&2; exit 1; }

# Idempotent symlink helper: skips correct links, backs up real files/directories
LINK := $(SCRIPTS)/link.sh

# $(call RUN_INSTALLER,<shell>,<url>,<args>): download a remote installer to a
# temp file first, so a failed download fails the recipe instead of `sh -c ""`
# silently succeeding.
RUN_INSTALLER = tmp="$$(mktemp)" && trap 'rm -f "$$tmp"' EXIT && curl -fsSL "$(2)" -o "$$tmp" && $(1) "$$tmp" $(3)

# $(call SHELL_FRAMEWORK,<dir>,<marker file>,<shell>,<url>): install unless the
# marker exists; move an incomplete directory (failed earlier run) aside first.
define SHELL_FRAMEWORK
if [ -f "$(1)/$(2)" ]; then \
		echo "$(patsubst .%,%,$(notdir $(1))) already installed"; \
	else \
		if [ -e "$(1)" ]; then \
			bak="$(1).bak.$$(date +%Y%m%d%H%M%S)"; \
			[ ! -e "$$bak" ] && [ ! -L "$$bak" ] || { echo "backup target exists: $$bak" >&2; exit 1; }; \
			mv "$(1)" "$$bak" || exit 1; \
			echo "backup  incomplete $(1) -> $$bak"; \
		fi; \
		$(call RUN_INSTALLER,$(3),$(4),--unattended); \
	fi
endef

# BREW_ENV precedence: command line / environment > saved .brew-env > prompt (once) > default.
# scripts/brew-env.sh owns the per-host environment list. Resolved lazily and
# only once, so only targets that use it can prompt. Dry runs (make -n / --dry-run /
# --just-print, which put `n` in MAKEFLAGS' first word) use the read-only preview:
# they never prompt or save .brew-env.
DRY_RUN := $(findstring n,$(firstword -$(MAKEFLAGS)))
ifeq ($(origin BREW_ENV),undefined)
    BREW_ENV_PREVIEW = $(eval BREW_ENV_PREVIEW := $$(shell $(SCRIPTS)/brew-env.sh -n))$(BREW_ENV_PREVIEW)
    ifeq ($(DRY_RUN),)
        BREW_ENV = $(eval BREW_ENV := $$(shell $(SCRIPTS)/brew-env.sh))$(BREW_ENV)
    else
        BREW_ENV = $(BREW_ENV_PREVIEW)
    endif
else
    BREW_ENV_PREVIEW = $(BREW_ENV)
endif

BREWFILE ?= $(CURDIR)/homebrew/Brewfile-$(BREW_ENV)

# Validate BREW_ENV when it selects the Brewfile; an explicit BREWFILE skips the check.
ifeq ($(origin BREWFILE),file)
    BREWFILE_PREVIEW = $(CURDIR)/homebrew/Brewfile-$(BREW_ENV_PREVIEW)
    CHECK_BREW_ENV = $(SCRIPTS)/brew-env.sh -c "$(BREW_ENV)"
else
    BREWFILE_PREVIEW = $(BREWFILE)
    CHECK_BREW_ENV = true
endif


.PHONY: all application clean brew_install brew_dump test dot_config bash zsh help
all: test brew_install dot_config clean ## Step: test brew_install dot_config clean (run scripts/init.sh first)

brew_install: ## Install packages from the selected Brewfile
	@echo "##### Install package start #####"
	@[ -x "$(BREW)" ] || $(BREW_MISSING)
	@$(CHECK_BREW_ENV)
	@echo ">>> Installing from $(BREWFILE)"
	@test -f "$(BREWFILE)" || { echo "Brewfile not found: $(BREWFILE)"; exit 1; }
	@brew_env="$$("$(BREW)" shellenv)" && eval "$$brew_env" && brew bundle install --file="$(BREWFILE)"
ifeq ($(OS_NAME),Linux)
	@fc-cache -f
endif
	@echo "##### Install package end   #####"

brew_dump: ## Dump installed packages into the selected Brewfile
	@echo "##### Dump package start #####"
	@[ -x "$(BREW)" ] || $(BREW_MISSING)
	@$(CHECK_BREW_ENV)
	@echo ">>> Dumping to $(BREWFILE)"
	@brew_env="$$("$(BREW)" shellenv)" && eval "$$brew_env" && brew bundle dump -f $(BREW_DUMP_FLAGS) --file="$(BREWFILE)"
	@echo "##### Dump package end   #####"

dot_config: ## Install dot configs (editor / git / terminal / multiplexer / coding-agent)
	@echo "##### Install dot_config start #####"
	@echo ">>> editor"
	@mkdir -p $(HOME)/.vim/bundle
	@$(LINK) $(DOTFILES)/nvim $(HOME)/.config/nvim
	@$(LINK) $(DOTFILES)/vim $(HOME)/.config/vim
	@test -d $(HOME)/.vim/bundle/Vundle.vim || \
		git clone https://github.com/VundleVim/Vundle.vim.git $(HOME)/.vim/bundle/Vundle.vim
# Lazy! restore: wait for plugins to reach lazy-lock.json revisions (missing ones are
# installed at startup first; lazy.nvim itself is bootstrapped at its locked commit by
# core/lazynvim.lua). Unlike sync it never moves plugins past the lockfile; it rewrites
# the lockfile through the symlink with the same pinned commits, so git stays clean.
	@if command -v nvim >/dev/null 2>&1; then \
		nvim --headless "+Lazy! restore" +qa; \
	else \
		echo ">>> nvim not installed, skipping Lazy restore"; \
	fi
	@if command -v vim >/dev/null 2>&1; then \
		vim -u $(HOME)/.config/vim/vimrc +PluginInstall +qall; \
	else \
		echo ">>> vim not installed, skipping PluginInstall"; \
	fi
	@echo ">>> git"
	@$(LINK) $(DOTFILES)/git/ignore $(HOME)/.config/git/ignore
	@echo ">>> terminal"
	@$(LINK) $(DOTFILES)/alacritty $(HOME)/.config/alacritty
	@$(LINK) $(DOTFILES)/ghostty $(HOME)/.config/ghostty
	@$(LINK) $(DOTFILES)/wezterm $(HOME)/.config/wezterm
	@echo ">>> multiplexer"
	@$(LINK) $(DOTFILES)/herdr/config.toml $(HOME)/.config/herdr/config.toml
	@$(LINK) $(DOTFILES)/tmux $(HOME)/.config/tmux
	@echo ">>> coding-agent"
	@$(LINK) $(DOTFILES)/claude/settings.json $(HOME)/.claude/settings.json
	@$(LINK) $(DOTFILES)/codex/config.toml $(HOME)/.codex/config.toml
	@$(LINK) $(DOTFILES)/opencode/opencode.json $(HOME)/.config/opencode/opencode.json
	@$(LINK) $(DOTFILES)/pi/settings.json $(HOME)/.pi/agent/settings.json
	@echo "##### Install dot_config end   #####"

bash: ## Install oh-my-bash and link ~/.bashrc
	@echo "##### Install oh-my-bash start #####"
	@$(call SHELL_FRAMEWORK,$(HOME)/.oh-my-bash,oh-my-bash.sh,bash,https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)
	@$(LINK) $(DOTFILES)/bashrc/bashrc $(HOME)/.bashrc
	@echo "##### Install oh-my-bash end   #####"
	@echo ">>> Please run 'source ~/.bashrc' to apply changes."

zsh: ## Install oh-my-zsh, Powerlevel10k, and link ~/.zshrc / ~/.p10k.zsh
	@echo "##### Install oh-my-zsh start #####"
	@$(call SHELL_FRAMEWORK,$(HOME)/.oh-my-zsh,oh-my-zsh.sh,sh,https://install.ohmyz.sh/)
	@test -d "$${ZSH_CUSTOM:-$$HOME/.oh-my-zsh/custom}/themes/powerlevel10k" || \
		git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$${ZSH_CUSTOM:-$$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
	@test -d $(HOME)/.oh-my-zsh/custom/plugins/zsh-autosuggestions || \
		git clone https://github.com/zsh-users/zsh-autosuggestions $(HOME)/.oh-my-zsh/custom/plugins/zsh-autosuggestions
	@test -d $(HOME)/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting || \
		git clone https://github.com/zsh-users/zsh-syntax-highlighting.git $(HOME)/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
	@$(LINK) $(DOTFILES)/zshrc/p10k.zsh $(HOME)/.p10k.zsh
	@$(LINK) $(DOTFILES)/zshrc/zshrc $(HOME)/.zshrc
	@$(SCRIPTS)/login-shell.sh zsh </dev/null
	@echo "##### Install oh-my-zsh end   #####"
	@echo ">>> Please run 'source ~/.zshrc' to apply changes."

test: ## Run the tests
	@echo "##### Test start #####"
	@echo APPFILES is $(APPFILES)
	@echo DOTFILES is $(DOTFILES)
	@echo BREW_ENV is $(BREW_ENV_PREVIEW)
	@echo BREW_SUPPORTED_ENVS is $(shell $(SCRIPTS)/brew-env.sh -l)
	@echo BREW_DUMP_FLAGS is $(BREW_DUMP_FLAGS)
	@echo BREWFILE is $(BREWFILE_PREVIEW)
	@echo BREW is $(BREW)
	@echo OS_NAME is $(OS_NAME)
	@echo "##### Test end   #####"

clean: ## Clean up broken symlinks in XDG_CONFIG directory.
	@echo "##### Clean start #####"
	@find $(HOME)/.config -maxdepth 1 -type l ! -exec test -e {} \; -print -delete 2>/dev/null || true
	@echo "##### Clean end   #####"

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
