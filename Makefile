.DEFAULT_GOAL := help

APPFILES := $(CURDIR)/appfiles
DOTFILES := $(CURDIR)/dotfiles
SCRIPTS := $(CURDIR)/scripts
OS_NAME := $(shell uname -s)
SHELL := /bin/bash


# Check OS and setting package
ifeq ($(OS_NAME),Linux)
    BREW := $(or $(shell command -v brew 2>/dev/null),/home/linuxbrew/.linuxbrew/bin/brew)
    LN_DIR := ln -svfn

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
    LN_DIR := ln -svF
else
    $(error Unsupported operating system: $(OS_NAME))
endif
LN_FILE := ln -svf

# Select the package environment; work Macs opt in with BREW_ENV=macos-work.
ifeq ($(OS_NAME),Linux)
    BREW_ENV ?= linux-common
    BREW_SUPPORTED_ENVS := linux-common
    BREW_DUMP_FLAGS := --no-winget
else
    BREW_ENV ?= macos
    BREW_SUPPORTED_ENVS := macos macos-work
    BREW_DUMP_FLAGS :=
endif

ifneq ($(words $(BREW_ENV)),1)
    $(error BREW_ENV must name exactly one environment)
endif
ifeq ($(filter $(BREW_SUPPORTED_ENVS),$(BREW_ENV)),)
    $(error Unsupported BREW_ENV '$(BREW_ENV)' for $(OS_NAME); choose $(BREW_SUPPORTED_ENVS))
endif

BREWFILE ?= $(CURDIR)/homebrew/Brewfile-$(BREW_ENV)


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
	@mkdir -p $(HOME)/.config/git
	$(LN_FILE) $(DOTFILES)/git/ignore $(HOME)/.config/git/ignore
	@$(SCRIPTS)/git-identity.sh
	@echo "##### Install git_config end   #####"

brew_install: bootstrap ## Install packages from the selected Brewfile
	@echo "##### Install package start #####"
	@[ -x "$(BREW)" ] || { echo "brew not found at $(BREW)"; exit 1; }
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
	@echo ">>> Dumping to $(BREWFILE)"
	@eval "$$("$(BREW)" shellenv)" && brew bundle dump -f $(BREW_DUMP_FLAGS) --file="$(BREWFILE)"
	@echo "##### Dump package end   #####"

dot_config: ## Install dot configs (editor / terminal / multiplexer / coding-agent)
	@echo "##### Install dot_config start #####"
	@echo ">>> editor"
	@mkdir -p $(HOME)/.config $(HOME)/.vim/bundle
	$(LN_DIR) $(DOTFILES)/nvim $(HOME)/.config/nvim
	$(LN_DIR) $(DOTFILES)/vim $(HOME)/.config/vim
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
	$(LN_DIR) $(DOTFILES)/alacritty $(HOME)/.config/alacritty
	$(LN_DIR) $(DOTFILES)/ghostty $(HOME)/.config/ghostty
	$(LN_DIR) $(DOTFILES)/wezterm $(HOME)/.config/wezterm
	@echo ">>> multiplexer"
	@mkdir -p $(HOME)/.config/herdr
	$(LN_FILE) $(DOTFILES)/herdr/config.toml $(HOME)/.config/herdr/config.toml
	$(LN_DIR) $(DOTFILES)/tmux $(HOME)/.config/tmux
	@echo ">>> coding-agent"
	@mkdir -p $(HOME)/.claude $(HOME)/.codex $(HOME)/.config/opencode $(HOME)/.pi/agent/extensions
	$(LN_FILE) $(DOTFILES)/claude/settings.json $(HOME)/.claude/settings.json
	$(LN_FILE) $(DOTFILES)/codex/config.toml $(HOME)/.codex/config.toml
	$(LN_FILE) $(DOTFILES)/opencode/opencode.json $(HOME)/.config/opencode/opencode.json
	$(LN_FILE) $(DOTFILES)/pi/openai-proxy.ts $(HOME)/.pi/agent/extensions/openai-proxy.ts
	$(LN_FILE) $(DOTFILES)/pi/settings.json $(HOME)/.pi/agent/settings.json
	@echo "##### Install dot_config end   #####"

bash: ## Install oh-my-bash and link ~/.bashrc
	@echo "##### Install oh-my-bash start #####"
	@if [ -d $(HOME)/.oh-my-bash ]; then \
		echo "oh-my-bash already installed"; \
	else \
		bash -c "$$(curl -fsSL https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)"; \
	fi
	@[ ! -L $(HOME)/.bashrc ] || rm -f $(HOME)/.bashrc
	$(LN_FILE) $(DOTFILES)/bashrc/bashrc $(HOME)/.bashrc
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
	@[ ! -L $(HOME)/.p10k.zsh ] || rm -f $(HOME)/.p10k.zsh
	$(LN_FILE) $(DOTFILES)/zshrc/p10k.zsh $(HOME)/.p10k.zsh
	@[ ! -L $(HOME)/.zshrc ] || rm -f $(HOME)/.zshrc
	$(LN_FILE) $(DOTFILES)/zshrc/zshrc $(HOME)/.zshrc
	@$(SCRIPTS)/login-shell.sh zsh
	@echo "##### Install oh-my-zsh end   #####"
	@echo ">>> Please run 'source ~/.zshrc' to apply changes."

test: ## Run the tests
	@echo "##### Test start #####"
	@echo APPFILES is $(APPFILES)
	@echo DOTFILES is $(DOTFILES)
	@echo BREW_ENV is $(BREW_ENV)
	@echo BREW_DUMP_FLAGS is $(BREW_DUMP_FLAGS)
	@echo BREWFILE is $(BREWFILE)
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
