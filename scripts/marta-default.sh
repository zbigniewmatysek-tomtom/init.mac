#!/bin/sh
# Makes Marta the default file manager instead of Finder.
# "Reveal in Finder", "Show in Finder" and folder opens from other apps go to Marta.
# Finder keeps running (macOS needs it for the desktop), it just stops being the target.
#
# Usage:
#   sh marta-default.sh            # set Marta as default
#   sh marta-default.sh --revert   # go back to Finder

set -eu

MARTA_APP="/Applications/Marta.app"
MARTA_ID="org.yanex.marta"

if [ "${1-}" = "--revert" ]; then
    defaults delete -g NSFileViewer 2>/dev/null || true
    rm -f "$HOME/.local/bin/marta"
    echo "Finder is the default file manager again. Log out and back in to apply."
    exit 0
fi

if [ ! -d "$MARTA_APP" ]; then
    echo "Marta is not installed. Run: brew install --cask marta"
    exit 1
fi

defaults write -g NSFileViewer -string "$MARTA_ID"

# `marta <path>` opens a folder in Marta from the terminal
mkdir -p "$HOME/.local/bin"
ln -sf "$MARTA_APP/Contents/Resources/Launcher" "$HOME/.local/bin/marta"

echo "Marta is now the default file manager."
echo "Log out and back in (or restart) to apply."
echo "To undo: sh marta-default.sh --revert"
