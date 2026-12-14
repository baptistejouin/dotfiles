#!/bin/bash

GRAY=$'\033[38;2;113;124;180m'
GREEN=$'\033[38;2;195;232;141m'
RED=$'\033[38;2;240;113;120m'
CYAN=$'\033[38;2;137;221;255m'
LIGHTBLUE=$'\033[38;2;130;170;255m'
RESET=$'\033[0m'

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir')
dir_name=$(basename "$cwd")
cd "$cwd" 2>/dev/null || exit 0

branch=$(git --no-optional-locks branch --show-current 2>/dev/null)

# OSC 8 hyperlink helper: osc8_link <url> <text>
osc8_link() { printf '\033]8;;%s\033\\%s\033]8;;\033\\' "$1" "$2"; }

# Convert a git remote URL (ssh or https) to a plain https URL, no .git suffix
to_https() {
  local url="$1"
  case "$url" in
    git@*)      url=$(sed -E 's#^git@([^:]+):(.+)#https://\1/\2#' <<< "$url") ;;
    ssh://git@*) url=$(sed -E 's#^ssh://git@([^/]+)/(.+)#https://\1/\2#' <<< "$url") ;;
  esac
  echo "${url%.git}"
}

# Click copies the path to the clipboard (handled by ~/Applications/CopyPath.app, copypath:// scheme)
dir_segment=$(osc8_link "copypath://copy/$(jq -rn --arg p "$cwd" '$p|@uri')" "$dir_name")

remote_url=$(git --no-optional-locks remote get-url origin 2>/dev/null)
https_url=$( [ -n "$remote_url" ] && to_https "$remote_url" )


# Ahead/behind counts vs upstream tracking branch
upstream=$(git --no-optional-locks rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)
sync_segment=""
if [ -n "$upstream" ]; then
  read ahead behind <<< "$(git --no-optional-locks rev-list --left-right --count HEAD..."$upstream" 2>/dev/null)"
  if [ -n "$ahead" ] && [ "$ahead" -gt 0 ]; then
    sync_segment="${sync_segment}${GREEN}↑${ahead}${RESET}"
  fi
  if [ -n "$behind" ] && [ "$behind" -gt 0 ]; then
    sync_segment="${sync_segment} ${RED}↓${behind}${RESET}"
  fi
fi

branch_segment="$branch"
if [ -n "$branch" ] && [ -n "$https_url" ]; then
  branch_segment=$(osc8_link "${https_url}/tree/${branch}" "$branch")
fi

# PR shown inside the branch: main[#342: title]
pr_number=$(echo "$input" | jq -r '.pr.number // empty')
if [ -n "$pr_number" ]; then
  pr_title=$(echo "$input" | jq -r '.pr.title // empty')
  if [ -z "$pr_title" ]; then
    # Title not provided by Claude Code: cache it from gh, refreshed in background
    cache_dir="$HOME/.cache/claude-statusline"
    mkdir -p "$cache_dir"
    cache_file="$cache_dir/pr-$(printf '%s' "${https_url:-$cwd}#${pr_number}" | shasum | cut -c1-16)"
    [ -f "$cache_file" ] && pr_title=$(cat "$cache_file")
    if [ ! -f "$cache_file" ] || [ $(( $(date +%s) - $(stat -f %m "$cache_file") )) -gt 600 ]; then
      ( t=$(gh pr view "$pr_number" --json title -q .title 2>/dev/null) && [ -n "$t" ] && printf '%s' "$t" > "$cache_file" ) >/dev/null 2>&1 &
    fi
  fi
  if [ ${#pr_title} -gt 50 ]; then pr_title="${pr_title:0:49}…"; fi
  pr_text="#${pr_number}${pr_title:+: ${pr_title}}"
  [ -n "$https_url" ] && pr_text=$(osc8_link "${https_url}/pull/${pr_number}" "$pr_text")
  branch_segment="${branch_segment}[${pr_text}]"
fi

if [ -n "$sync_segment" ]; then
  branch_segment="${branch_segment} ${sync_segment}"
fi

read files added removed <<< "$(git --no-optional-locks diff --shortstat HEAD 2>/dev/null | \
  awk '{for(i=1;i<=NF;i++){if($i=="file"||$i=="files") fc=$(i-1); if($i=="insertion,"||$i=="insertion(s),"||$i ~ /^insertion/) ins=$(i-1); if($i=="deletion,"||$i=="deletion(s)"||$i ~ /^deletion/) del=$(i-1)}} END{print (fc?fc:0), (ins?ins:0), (del?del:0)}')"

five_hour_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_hour_resets_at=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
model_name=$(echo "$input" | jq -r '.model.display_name // empty')

rate_segment=""
if [ -n "$five_hour_pct" ]; then
  now=$(date +%s)
  remaining=$(( ${five_hour_resets_at%.*} - now ))
  if [ "$remaining" -lt 0 ]; then remaining=0; fi
  rem_h=$(( remaining / 3600 ))
  rem_m=$(( (remaining % 3600) / 60 ))
  time_left=$(printf "%dh%02dm" "$rem_h" "$rem_m")
  paren="$time_left"
  [ -n "$model_name" ] && paren="${paren} · ${model_name}"
  rate_segment=$(printf "%s%% (%s)${RESET}" "${five_hour_pct%.*}" "$paren")
fi

if git --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  # Diff stats as a GitHub-style mini bar; hidden on a clean tree
  diff_segment=""
  added=${added:-0}; removed=${removed:-0}; files=${files:-0}
  if [ "$files" -gt 0 ]; then
    total=$(( added + removed ))
    bar=""
    if [ "$total" -gt 0 ]; then
      green=$(( (added * 5 + total / 2) / total ))
      # keep at least one block for a non-zero side
      [ "$added" -gt 0 ] && [ "$green" -eq 0 ] && green=1
      [ "$removed" -gt 0 ] && [ "$green" -eq 5 ] && green=4
      for i in 1 2 3 4 5; do
        if [ "$i" -le "$green" ]; then bar="${bar}${GREEN}■"; else bar="${bar}${RED}□"; fi
      done
      bar=" ${bar}${RESET}"
    fi
    [ "$files" -eq 1 ] && unit="file" || unit="files"
    diff_segment=" · ${GREEN}+${added}${RESET} ${RED}-${removed}${RESET}${bar} (${files} ${unit})"
  fi
  printf "%s · %s (${LIGHTBLUE}%s${RESET})%s\n" \
    "$rate_segment" "$dir_segment" "$branch_segment" "$diff_segment"
else
  printf "%s · %s\n" "$rate_segment" "$dir_segment"
fi
