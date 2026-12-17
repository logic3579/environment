.DEFAULT_GOAL := help

APPFILES := $(CURDIR)/appfiles
DOTFILES := $(CURDIR)/dotfiles
SCRIPTS := $(CURDIR)/scripts
OS_NAME := $(shell uname -s)
SHELL := /bin/bash


# Check OS and setting package
ifeq ($(OS_NAME),Linux)
    BREW := $(or $(shell command -v brew 2>/dev/null),/home/linuxbrew/.linuxbrew/bin/brew)

    # PKG_INSTALLED succeeds when package $$p is installed (used in a recipe loop)
    ifneq ($(strip $(shell grep -i debian /etc/*release 2>/dev/null)),)
        PACKAGE_CMD := sudo apt install -y
        BOOTSTRAP_PKGS := build-essential procps curl file git fontconfig zsh
        PKG_INSTALLED = [ "$$(dpkg-query -W -f='$${db:Status-Status}' "$$p" 2>/dev/null)" = installed ]
    else ifneq ($(strip $(shell grep -i fedora /etc/*release 2>/dev/null)),)
        PACKAGE_CMD := sudo dnf install -y
        BOOTSTRAP_PKGS := gcc gcc-c++ make procps-ng curl file git fontconfig zsh
        PKG_INSTALLED = rpm -q --quiet "$$p"
    else
        $(error Unsupported operating system: $(OS_NAME))
    endif
else ifeq ($(OS_NAME),Darwin)
    BREW := $(or $(shell command -v brew 2>/dev/null),/opt/homebrew/bin/brew)
else
    $(error Unsupported operating system: $(OS_NAME))
endif

# Idempotent symlink helper: skips correct links, backs up real files/directories
LINK := $(SCRIPTS)/link.sh

# Homebrew environments for this host; the first one is the default.
ifeq ($(OS_NAME),Linux)
    BREW_SUPPORTED_ENVS := linux-common
    BREW_DUMP_FLAGS := --no-winget
else
    BREW_SUPPORTED_ENVS := macos macos-work
    BREW_DUMP_FLAGS :=
endif

# BREW_ENV precedence: command line / environment > saved .brew-env > prompt (once) > default.
# Resolved lazily and only once, so only targets that use it can prompt.
ifeq ($(origin BREW_ENV),undefined)
    BREW_ENV = $(eval BREW_ENV := $$(shell $(SCRIPTS)/brew-env.sh $(BREW_SUPPORTED_ENVS)))$(BREW_ENV)
    BREW_ENV_PREVIEW = $(shell $(SCRIPTS)/brew-env.sh -n $(BREW_SUPPORTED_ENVS))
else
    BREW_ENV_PREVIEW = $(BREW_ENV)
endif

BREWFILE ?= $(CURDIR)/homebrew/Brewfile-$(BREW_ENV)

# Validate BREW_ENV when it selects the Brewfile; an explicit BREWFILE skips the check.
ifeq ($(origin BREWFILE),file)
    BREWFILE_PREVIEW = $(CURDIR)/homebrew/Brewfile-$(BREW_ENV_PREVIEW)
    CHECK_BREW_ENV = case " $(BREW_SUPPORTED_ENVS) " in *" $(strip $(BREW_ENV)) "*) [ $(words $(BREW_ENV)) -eq 1 ] ;; *) false ;; esac || { echo "Unsupported BREW_ENV '$(BREW_ENV)' for $(OS_NAME); choose $(BREW_SUPPORTED_ENVS)" >&2; exit 1; }
else
    BREWFILE_PREVIEW = $(BREWFILE)
    CHECK_BREW_ENV = true
endif


.PHONY: all application clean brew_install brew_dump test bootstrap git_config dot_config bash zsh help
all: test bootstrap git_config brew_install dot_config clean ## Step: test bootstrap git_config brew_install dot_config clean

bootstrap: ## Install Homebrew and Linux bootstrap packages
	@echo "##### Bootstrap start #####"
ifeq ($(OS_NAME),Linux)
	@missing=""; \
	for p in $(BOOTSTRAP_PKGS); do \
		$(PKG_INSTALLED) || missing="$$missing $$p"; \
	done; \
	if [ -n "$$missing" ]; then \
		echo ">>> Installing bootstrap packages:$$missing"; \
		$(PACKAGE_CMD)$$missing; \
	else \
		echo ">>> Bootstrap packages already installed"; \
	fi
endif
	@if ! command -v brew >/dev/null 2>&1 && [ ! -x "$(BREW)" ]; then \
		echo ">>> Installing Homebrew"; \
		/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; \
	fi
	@echo "##### Bootstrap end   #####"

git_config: ## Install git config (global ignore / identity prompt)
	@echo "##### Install git_config start #####"
	@$(LINK) $(DOTFILES)/git/ignore $(HOME)/.config/git/ignore
	@$(SCRIPTS)/git-identity.sh
	@echo "##### Install git_config end   #####"

brew_install: bootstrap ## Install packages from the selected Brewfile
	@echo "##### Install package start #####"
	@[ -x "$(BREW)" ] || { echo "brew not found at $(BREW)"; exit 1; }
	@$(CHECK_BREW_ENV)
	@echo ">>> Installing from $(BREWFILE)"
	@test -f "$(BREWFILE)" || { echo "Brewfile not found: $(BREWFILE)"; exit 1; }
	@eval "$$("$(BREW)" shellenv)" && brew bundle install --file="$(BREWFILE)"
ifeq ($(OS_NAME),Linux)
	@fc-cache -f
endif
	@echo "##### Install package end   #####"

brew_dump: ## Dump installed packages into the selected Brewfile
	@echo "##### Dump package start #####"
	@[ -x "$(BREW)" ] || { echo "brew not found at $(BREW)"; exit 1; }
	@$(CHECK_BREW_ENV)
	@echo ">>> Dumping to $(BREWFILE)"
	@eval "$$("$(BREW)" shellenv)" && brew bundle dump -f $(BREW_DUMP_FLAGS) --file="$(BREWFILE)"
	@echo "##### Dump package end   #####"

dot_config: ## Install dot configs (editor / terminal / multiplexer / coding-agent)
	@echo "##### Install dot_config start #####"
	@echo ">>> editor"
	@mkdir -p $(HOME)/.vim/bundle
	@$(LINK) $(DOTFILES)/nvim $(HOME)/.config/nvim
	@$(LINK) $(DOTFILES)/vim $(HOME)/.config/vim
	@test -d $(HOME)/.vim/bundle/Vundle.vim || \
		git clone https://github.com/VundleVim/Vundle.vim.git $(HOME)/.vim/bundle/Vundle.vim
	@if command -v nvim >/dev/null 2>&1; then \
		nvim --headless +Lazy +qall; \
	else \
		echo ">>> nvim not installed, skipping Lazy sync"; \
	fi
	@if command -v vim >/dev/null 2>&1; then \
		vim -u $(HOME)/.config/vim/vimrc +PluginInstall +qall; \
	else \
		echo ">>> vim not installed, skipping PluginInstall"; \
	fi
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
	@if [ -d $(HOME)/.oh-my-bash ]; then \
		echo "oh-my-bash already installed"; \
	else \
		bash -c "$$(curl -fsSL https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)" --unattended; \
	fi
	@$(LINK) $(DOTFILES)/bashrc/bashrc $(HOME)/.bashrc
	@echo "##### Install oh-my-bash end   #####"
	@echo ">>> Please run 'source ~/.bashrc' to apply changes."

zsh: ## Install oh-my-zsh, Powerlevel10k, and link ~/.zshrc / ~/.p10k.zsh
	@echo "##### Install oh-my-zsh start #####"
	@if [ -d $(HOME)/.oh-my-zsh ]; then \
		echo "oh-my-zsh already installed"; \
	else \
		sh -c "$$(curl -fsSL https://install.ohmyz.sh/)" "" --unattended; \
	fi
	@test -d "$${ZSH_CUSTOM:-$$HOME/.oh-my-zsh/custom}/themes/powerlevel10k" || \
		git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$${ZSH_CUSTOM:-$$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
	@test -d $(HOME)/.oh-my-zsh/custom/plugins/zsh-autosuggestions || \
		git clone https://github.com/zsh-users/zsh-autosuggestions $(HOME)/.oh-my-zsh/custom/plugins/zsh-autosuggestions
	@test -d $(HOME)/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting || \
		git clone https://github.com/zsh-users/zsh-syntax-highlighting.git $(HOME)/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
	@$(LINK) $(DOTFILES)/zshrc/p10k.zsh $(HOME)/.p10k.zsh
	@$(LINK) $(DOTFILES)/zshrc/zshrc $(HOME)/.zshrc
	@$(SCRIPTS)/login-shell.sh zsh
	@echo "##### Install oh-my-zsh end   #####"
	@echo ">>> Please run 'source ~/.zshrc' to apply changes."

test: ## Run the tests
	@echo "##### Test start #####"
	@echo APPFILES is $(APPFILES)
	@echo DOTFILES is $(DOTFILES)
	@echo BREW_ENV is $(BREW_ENV_PREVIEW)
	@echo BREW_SUPPORTED_ENVS is $(BREW_SUPPORTED_ENVS)
	@echo BREW_DUMP_FLAGS is $(BREW_DUMP_FLAGS)
	@echo BREWFILE is $(BREWFILE_PREVIEW)
	@echo BREW is $(BREW)
	@echo OS_NAME is $(OS_NAME)
	@echo PACKAGE_CMD is $(PACKAGE_CMD)
	@echo BOOTSTRAP_PKGS is $(BOOTSTRAP_PKGS)
	@echo "##### Test end   #####"

clean: ## Clean up broken symlinks in XDG_CONFIG directory.
	@echo "##### Clean start #####"
	@find $(HOME)/.config -maxdepth 1 -type l ! -exec test -e {} \; -print -delete 2>/dev/null || true
	@echo "##### Clean end   #####"

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
