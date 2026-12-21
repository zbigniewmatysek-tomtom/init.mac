#!/bin/bash
# Move all existing windows to their assigned workspaces
# (mirrors the on-window-detected rules in ~/.aerospace.toml)

AEROSPACE=/opt/homebrew/bin/aerospace

while IFS='|' read -r id bundle title; do
  ws=""
  case $bundle in
    com.anthropic.claudefordesktop) ws=1 ;;
    com.google.Chrome) ws=2 ;;
    com.tinyspeck.slackmacgap) ws=3 ;;
    com.microsoft.teams2)
      if [[ $title =~ [Mm]eeting|[Cc]all|[Ss]potkani|[Rr]ozmow ]]; then ws=4; else ws=3; fi
      ;;
  esac
  [[ -n "$ws" ]] && "$AEROSPACE" move-node-to-workspace "$ws" --window-id "$id" </dev/null 2>/dev/null
done < <("$AEROSPACE" list-windows --all --format '%{window-id}|%{app-bundle-id}|%{window-title}')

open -g "swiftbar://refreshplugin?name=aerospace"
