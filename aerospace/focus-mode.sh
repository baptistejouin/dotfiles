#!/bin/bash
# Pick the binding mode for the focused window.
# 'passthrough' leaves alt-hjkl unbound so the app receives them (Ghostty splits, Helium tabs).
# Usage: focus-mode.sh          -> apply the right mode
#        focus-mode.sh toggle   -> flip the mode for the focused workspace; toggle again = back to auto

AERO="$HOME/.homebrew/bin/aerospace"
STATE="$HOME/.cache/aerospace/override" # one file per workspace, containing the forced mode

ws=$("$AERO" list-workspaces --focused)

case "$("$AERO" list-windows --focused --format '%{app-bundle-id}' 2>/dev/null)" in
    com.mitchellh.ghostty | net.imput.helium) auto=passthrough ;;
    *) auto=main ;;
esac

if [ "$1" = toggle ]; then
    if [ -e "$STATE/$ws" ]; then
        rm "$STATE/$ws"
    else
        mkdir -p "$STATE"
        [ "$auto" = main ] && echo passthrough >"$STATE/$ws" || echo main >"$STATE/$ws"
    fi
fi

mode=$(cat "$STATE/$ws" 2>/dev/null || echo "$auto")
"$AERO" mode "$mode"
