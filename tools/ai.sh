# AI coding tools. Sourced by install-tools.sh, which provides the helpers.
# shellcheck shell=bash

# Claude Code
install_claude() { curl -fsSL https://claude.ai/install.sh | "$BASH"; }

# OpenAI Codex CLI
install_codex() { curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh; }

# Switches between Codex CLI accounts: github.com/Loongphy/codex-auth
install_codex_auth() {
    ensure node
    # The unscoped codex-auth package is another switcher with the same command
    if npm ls -g codex-auth >/dev/null 2>&1; then
        npm_global_remove codex-auth
    fi
    npm_global @loongphy/codex-auth
}
installed_codex_auth() { has codex-auth && npm ls -g @loongphy/codex-auth >/dev/null 2>&1; }

# Code knowledge graph for AI agents
install_codegraph() {
    ensure node
    npm_global @colbymchenry/codegraph
}

# Spec-driven development for AI agents
install_openspec() {
    ensure node
    npm_global @fission-ai/openspec@latest
}

# Agent skill: architecture diagrams from a codebase
install_archify() {
    ensure node
    npx -y skills add tt-a1i/archify --skill archify --agent claude-code codex --global --yes
}
installed_archify() { [ -e "$HOME/.claude/skills/archify" ]; }

# Architecture as Markdown in git
install_groma() {
    ensure node
    npm_global groma.md
}

# Agent skill: design vocabulary for building and polishing interfaces
install_impeccable() {
    ensure node
    npx -y skills add pbakaus/impeccable --skill impeccable --agent claude-code codex --global --yes
}
installed_impeccable() { [ -e "$HOME/.claude/skills/impeccable" ]; }

# Web search and scraping for AI agents, as clean markdown
install_ketch() {
    if is_mac; then brew_install ketch; return; fi
    local version arch
    version=$(gh_latest 1broseidon/ketch)
    version=${version#v}
    arch=$(uname -m | sed -e 's/aarch64/arm64/')
    enter_tmp
    curl -fsSLo ketch.tar.gz \
        "https://github.com/1broseidon/ketch/releases/download/v$version/ketch_${version}_linux_$arch.tar.gz"
    tar xf ketch.tar.gz ketch
    sudo install ketch -D -t /usr/local/bin/
}
