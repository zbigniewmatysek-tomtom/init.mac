#!/bin/bash
# <xbar.title>AeroSpace Workspaces</xbar.title>
# <xbar.desc>Shows all non-empty AeroSpace workspaces with their main app; focused one is bracketed.</xbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>true</swiftbar.hideSwiftBar>

AEROSPACE=/opt/homebrew/bin/aerospace
MAX_APP_LEN=9

focused=$("$AEROSPACE" list-workspaces --focused 2>/dev/null)
[[ -z "$focused" ]] && { echo "aero: off"; exit 0; }

windows=$("$AEROSPACE" list-windows --monitor all --format '%{workspace}|%{app-name}' 2>/dev/null)

workspaces=$(
  {
    echo "$windows" | cut -d'|' -f1
    echo "$focused"
  } | grep -v '^$' | sort -u
)
workspaces=$(
  grep '^[0-9]' <<<"$workspaces" | sort -n
  grep -v '^[0-9]' <<<"$workspaces"
)

apps_in() {
  echo "$windows" | awk -F'|' -v ws="$1" '$1 == ws && !seen[$2]++ { print $2 }'
}

shorten() {
  local name=$1
  case $name in
    "Google Chrome") name="Chrome" ;;
    "Visual Studio Code") name="Code" ;;
    "Claude Code") name="Claude" ;;
    "IntelliJ IDEA"*) name="IDEA" ;;
    "Microsoft "*) name="${name#Microsoft }" ;;
  esac
  echo "${name:0:$MAX_APP_LEN}"
}

DIM=$'\033[38;5;252m'
RESET=$'\033[0m'

OUTLINE_D=(① ② ③ ④ ⑤ ⑥ ⑦ ⑧ ⑨ ⑩ ⑪ ⑫ ⑬ ⑭ ⑮ ⑯ ⑰ ⑱ ⑲ ⑳)
FILLED_D=(⓵ ⓶ ⓷ ⓸ ⓹ ⓺ ⓻ ⓼ ⓽ ⓾ ⓫ ⓬ ⓭ ⓮ ⓯ ⓰ ⓱ ⓲ ⓳ ⓴)
OUTLINE_L=(Ⓐ Ⓑ Ⓒ Ⓓ Ⓔ Ⓕ Ⓖ Ⓗ Ⓘ Ⓙ Ⓚ Ⓛ Ⓜ Ⓝ Ⓞ Ⓟ Ⓠ Ⓡ Ⓢ Ⓣ Ⓤ Ⓥ Ⓦ Ⓧ Ⓨ Ⓩ)
FILLED_L=(🅐 🅑 🅒 🅓 🅔 🅕 🅖 🅗 🅘 🅙 🅚 🅛 🅜 🅝 🅞 🅟 🅠 🅡 🅢 🅣 🅤 🅥 🅦 🅧 🅨 🅩)

glyph() {
  local ws=$1 filled=$2
  if [[ "$ws" =~ ^[0-9]+$ ]] && (( ws >= 1 && ws <= 20 )); then
    if [[ $filled == yes ]]; then echo "${FILLED_D[$((ws - 1))]}"; else echo "${OUTLINE_D[$((ws - 1))]}"; fi
  elif [[ "$ws" =~ ^[A-Z]$ ]]; then
    local idx=$(( $(printf '%d' "'$ws") - 65 ))
    if [[ $filled == yes ]]; then echo "${FILLED_L[$idx]}"; else echo "${OUTLINE_L[$idx]}"; fi
  else
    echo "$ws"
  fi
}

bar=""
for ws in $workspaces; do
  apps=""
  while IFS= read -r app; do
    [[ -z "$app" ]] && continue
    apps+="$(shorten "$app"),"
  done < <(apps_in "$ws")
  if [[ "$ws" == "$focused" ]]; then
    label=$(glyph "$ws" yes)
    [[ -n "$apps" ]] && label+=" ${apps%,}"
    bar+="$label  "
  else
    label=$(glyph "$ws" no)
    [[ -n "$apps" ]] && label+=" ${apps%,}"
    bar+="${DIM}${label}${RESET}  "
  fi
done

echo "${bar%  } | ansi=true"
echo "---"
echo "⇅ Organize windows | bash=$HOME/.swiftbar/aerospace-organize.sh terminal=false refresh=true"
echo "---"
for ws in $workspaces; do
  marker=""
  [[ "$ws" == "$focused" ]] && marker=" ✓"
  echo "Workspace $ws$marker | bash=$AEROSPACE param1=workspace param2=$ws terminal=false refresh=true"
  echo "$windows" | awk -F'|' -v ws="$ws" '$1 == ws { print "--" $2 }' | sort -u
done
