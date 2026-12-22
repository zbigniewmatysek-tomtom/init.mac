#!/bin/sh
# shellcheck disable=SC3010
# shellcheck disable=SC3043
# shellcheck disable=SC2016

set -eu

DEBUG=0
FAILED=""
if [ "${1-}" = "--debug" ]; then
    DEBUG=1
    echo "Running in debug mode"
fi

# Where configs (aerospace, hammerspoon, swiftbar, marta) are downloaded from.
BASE_URL="${INITMAC_BASE_URL:-https://raw.githubusercontent.com/zbigniewmatysek-tomtom/init.mac/main}"


is_installed() {
    command -v "$1" >/dev/null 2>&1
}

is_app_installed() {
    [[ -d "/Applications/$1.app" ]]
}

install_fonts() {
    url="$1"
    dest_dir="$2"

    tmp_zip="$(mktemp).zip"
    tmp_dir="$(mktemp -d)"

    mkdir -p "$dest_dir"

    curl -sSL -o "$tmp_zip" "$url"
    unzip -q "$tmp_zip" -d "$tmp_dir"
    cp "$tmp_dir"/*.ttf "$dest_dir"/

    rm -rf "$tmp_zip" "$tmp_dir"
}

run_command() {
    if [ "$DEBUG" = "1" ]; then
        "$@"
    else
        "$@" >/dev/null 2>&1
    fi
}

append_config_line() {
    local config="$1"
    local file="$2"

    [[ -f "$file" ]] || return 0

    if ! grep -Fxq "$config" "$file"; then
        echo "$config" >> "$file"
    fi
}

# install_cask "<App name in /Applications>" <cask>
install_cask() {
    local app="$1"
    local cask="$2"

    if ! is_app_installed "$app"; then
        printf "Installing %s... " "$app"
        if run_command brew install --cask "$cask"; then
            echo "Done!"
        else
            echo "Failed!"
            FAILED="$FAILED $app"
        fi
    fi
}

# install_formula <command> <formula> "<Display name>"
install_formula() {
    local cmd="$1"
    local formula="$2"
    local name="$3"

    if ! is_installed "$cmd"; then
        printf "Installing %s... " "$name"
        if run_command brew install "$formula"; then
            echo "Done!"
        else
            echo "Failed!"
            FAILED="$FAILED $name"
        fi
    fi
}

# download_config <path in repo> <destination>; keeps an existing file
download_config() {
    local path="$1"
    local dest="$2"

    if [[ ! -f "$dest" ]]; then
        mkdir -p "$(dirname "$dest")"
        run_command curl -fsSL -o "$dest" "$BASE_URL/$path"
    fi
}


ensure_supported_os() {
    if [[ "$(uname -s)" != "Darwin" ]]; then
        echo "Awesometools does not support $(uname -s) yet"
        exit
    fi
}

echo "
   ▘  ▘▗
██ ▌▛▌▌▜▘  ▛▛▌▀▌▛▘
██ ▌▌▌▌▐▖▗ ▌▌▌█▌▙▖

"


# Setup
ensure_supported_os
export HOMEBREW_NO_ANALYTICS=1
export HOMEBREW_NO_AUTO_UPDATE=1

printf "Installing Nerd Fonts... "
install_fonts \
  "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/0xProto.zip" \
  "$HOME/Library/Fonts"
echo "Done!"

if ! is_installed mise; then
    printf "Installing Mise... "
    run_command curl https://mise.run | sh
    echo "Done!"
fi

if ! is_installed brew; then
    printf "Installing Homebrew... "
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo "Done!"
fi
# A fresh Homebrew install is not on PATH yet
if ! is_installed brew && [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

if ! is_installed starship; then
    printf "Installing Starship... "
    run_command curl -sS https://starship.rs/install.sh | sh -s -- --yes
    echo "Done!"
fi

install_cask Ghostty ghostty


# Window management
install_cask SwiftBar swiftbar
defaults write com.ameba.SwiftBar PluginDirectory "$HOME/.swiftbar"
download_config configs/swiftbar/aerospace.10s.sh "$HOME/.swiftbar/aerospace.10s.sh"
download_config configs/swiftbar/aerospace-organize.sh "$HOME/.swiftbar/aerospace-organize.sh"
chmod +x "$HOME/.swiftbar/aerospace.10s.sh" "$HOME/.swiftbar/aerospace-organize.sh"

if ! is_installed aerospace; then
    printf "Installing AeroSpace... "
    run_command brew install --cask nikitabobko/tap/aerospace
    echo "Done!"
fi
download_config configs/aerospace.toml "$HOME/.aerospace.toml"

install_cask Hammerspoon hammerspoon
download_config configs/hammerspoon/init.lua "$HOME/.hammerspoon/init.lua"


# File manager
install_cask Marta marta
download_config configs/marta/conf.marco "$HOME/Library/Application Support/org.yanex.marta/conf.marco"


# Development tools
install_cask Docker docker-desktop
install_formula nvim neovim Neovim
install_cask "T3 Code (Beta)" t3-code
install_cask Bruno bruno

if ! is_installed claude; then
    printf "Installing Claude Code... "
    run_command curl -fsSL https://claude.ai/install.sh | bash
    echo "Done!"
fi


# AI, design and communication
install_cask Claude claude
install_cask ChatGPT chatgpt
install_cask Figma figma
install_cask Signal signal


# Browsers
install_cask Firefox firefox
install_cask "Google Chrome" google-chrome


printf "Configuring shell... "
append_config_line "alias n=nvim" "$HOME/.zshrc"
append_config_line 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.zshrc"
append_config_line "keybind = global:ctrl+\`=toggle_quick_terminal" "$HOME/Library/Application Support/com.mitchellh.ghostty/config"
append_config_line 'eval "$(starship init zsh)"' "$HOME/.zshrc"
append_config_line 'eval "$(~/.local/bin/mise activate zsh)"' "$HOME/.zshrc"
echo "Done!"


# Javascript
if ! is_installed node; then
    printf "Installing NodeJS... "
    run_command mise use --global node@lts
    echo "Done!"
fi

if ! is_installed pnpm; then
    printf "Installing PNPM... "
    run_command mise use --global pnpm
    echo "Done!"
fi

# Python
if ! is_installed python; then
    printf "Installing Python... "
    run_command mise use --global python@latest
    echo "Done!"
fi

if ! is_installed uv; then
    printf "Installing uv... "
    run_command mise use --global uv
    echo "Done!"
fi

# Bash
if ! is_installed shellcheck; then
    printf "Installing ShellCheck... "
    run_command mise use --global shellcheck
    echo "Done!"
fi

install_formula git git Git
install_formula gh gh "GitHub CLI"
install_formula rg ripgrep ripgrep
install_formula jq jq jq

if ! is_installed delta; then
    printf "Installing git-delta... "
    run_command brew install git-delta
    echo "Done!"
    printf "Configuring git-delta... "
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.side-by-side true
    git config --global delta.line-numbers true
    echo "Done!"
fi

install_formula tldr tlrc tlrc

if ! is_installed lsd; then
    printf "Installing lsd... "
    run_command brew install lsd
    append_config_line "alias ls='lsd'" "$HOME/.zshrc"
    echo "Done!"
fi

# Final message
echo ""
if [ -n "$FAILED" ]; then
    echo "Finished with errors. These failed to install:$FAILED"
    echo "Re-run with --debug to see why."
else
    echo "All done!"
fi
echo ""
echo "To see changes immediately, run: source ~/.zshrc"
echo ""
echo "Next steps:"
echo "  - Open AeroSpace, Hammerspoon and SwiftBar once and grant Accessibility access"
echo "    (System Settings > Privacy & Security > Accessibility)."
echo "  - To make Marta the default file manager instead of Finder, run:"
echo "    curl -fsSL $BASE_URL/scripts/marta-default.sh | sh"
