#!/usr/bin/env bash
# Claude Code status line, one line in the Starship prompt's style:
#   model effort │ $directory$python │ $git_branch$git_status │ context bar
# Reads the status line JSON on stdin.

export STARSHIP_CONFIG="$HOME/dotfiles/starship/.config/starship.toml"
export STARSHIP_SHELL=   # plain ANSI colours, no zsh %{ %} wrappers

# One value per line; an empty line when Claude Code didn't send it.
mapfile -t v < <(jq -r '
  (.workspace.current_dir // .cwd // ""),
  (.model.display_name // ""),
  (.context_window.used_percentage | if type == "number" then round else "" end),
  (.effort.level // "")
' 2>/dev/null)
cwd=${v[0]} model=${v[1]} ctx=${v[2]} effort=${v[3]}

off=$'\033[0m'
sep=$'  \033[90m│\033[0m  '

# Share the Claude limits with Herdr on Windows: its Agent Usage sidebar reads this folder
# every minute. The limits come from the cache that claude-statusline.mjs has just saved.
share_limits() {
  local cache=$HOME/.claude/statusline/.usage-cache.json
  local state=/mnt/c/Users/GilnE/.local/state/herdr-usage
  local file=$state/quotas/wsl-claude.json tmp
  [[ -d $state && $cache -nt $file ]] || return 0
  mkdir -p "$state/quotas" && tmp=$(mktemp "$state/quotas/.wsl-claude.XXXXXX") || return 0
  if jq -ce --argjson at "$(stat -c %Y "$cache")000" '
    def win($pct; $resets): if ($pct | type) == "number" and ($resets // 0) > $at then {pct: $pct, resets: $resets} else empty end;
    {v: 1, provider: "claude", source: "wsl", at: $at}
    + (if .acct then {acct} else {} end)
    + ({week: win(.sevenDay; .sevenDayResets)} // {})
    + ({fiveHour: win(.fiveHour; .fiveHourResets)} // {})
    | select(.week or .fiveHour)' "$cache" >"$tmp"
  then mv -f "$tmp" "$file"; else rm -f "$tmp"; fi
} 2>/dev/null

# The context bar: a thick line on a thin grey one.
# Green, yellow from 50%, red from 80%. Runs on every exit, with or without git.
finish() {
  local color=32 full bar= rest= i
  if [ -n "$ctx" ]; then
    (( ctx >= 50 )) && color=33
    (( ctx >= 80 )) && color=31
    full=$(( (ctx + 5) / 10 ))
    (( ctx > 0 && full == 0 )) && full=1
    (( full > 10 )) && full=10
    for (( i = 0; i < 10; i++ )); do
      if (( i < full )); then bar+=━; else rest+=─; fi
    done
    printf '%s' "$sep"$'\033['"${color}m$bar"$'\033[90m'"$rest$off  $ctx%"
  fi
  printf '\n'
  share_limits
}
trap finish EXIT

[ -n "$cwd" ] && cd "$cwd" 2>/dev/null || cwd=$PWD

[ -n "$model" ] && printf '%s' $'\033[1;36m'"$model$off${effort:+ $'\033[90m'$effort$off}$sep"

if ! command -v starship >/dev/null 2>&1; then
  printf '\033[1;36m%s\033[0m' "${cwd/#$HOME/\~}"
  exit 0
fi

# A Starship module's text, without its trailing space.
part() {
  local s
  s=$(starship module "$1" --path "$cwd" --logical-path "$cwd" 2>/dev/null)
  printf '%s' "${s% }"
}
part directory
python=$(part python)
[ -n "$python" ] && printf ' %s' "$python"
branch=$(part git_branch)
[ -n "$branch" ] && printf '%s' "$sep$branch"

# git_status is built here rather than by Starship, so that Git LFS can be kept
# from running and optional locks skipped.

# Value of a key in the [git_status] section of starship.toml (keeps its symbols).
symbol() {
  local line section= re="^$1[[:space:]]*=[[:space:]]*\"(.*)\""
  while IFS= read -r line; do
    line=${line%$'\r'}
    if [[ $line == \[* ]]; then
      section=$line
    elif [[ $section == '[git_status]' && $line =~ $re ]]; then
      printf '%s' "${BASH_REMATCH[1]}"
      return
    fi
  done <"$STARSHIP_CONFIG"
}

# Windows git for repositories on Windows drives, as windows_starship does.
git=git
if [[ $cwd == /mnt/[a-z]/* ]] && command -v git.exe >/dev/null 2>&1; then
  git=git.exe
  # Carry an existing GIT_CONFIG_PARAMETERS across to the Windows process.
  if [ -n "${GIT_CONFIG_PARAMETERS+set}" ]; then
    export WSLENV="${WSLENV:+$WSLENV:}GIT_CONFIG_PARAMETERS"
  fi
fi

# The -c options add to GIT_CONFIG_PARAMETERS without replacing it.
status=$(timeout 2 "$git" --no-optional-locks \
  -c core.fsmonitor=false \
  -c filter.lfs.clean= -c filter.lfs.smudge= -c filter.lfs.process= \
  -c filter.lfs.required=false \
  status --porcelain=v2 --branch 2>/dev/null) || exit 0

conflicted=0 modified=0 untracked=0 upstream=0 ahead=0 behind=0
while IFS= read -r line; do
  line=${line%$'\r'}
  case $line in
    '# branch.ab '*)
      read -r _ _ a b <<<"$line"
      upstream=1 ahead=${a#+} behind=${b#-}
      ;;
    'u '*) conflicted=1 ;;
    '? '*) untracked=1 ;;
    [12]' '?[MA]' '*) modified=1 ;;
  esac
done <<<"$status"

out=
(( conflicted )) && out+=$(symbol conflicted)
(( modified ))   && out+=$(symbol modified)
(( untracked ))  && out+=$(symbol untracked)

if (( upstream )); then
  if (( ahead && behind )); then
    s=$(symbol diverged)
    s=${s//'${ahead_count}'/$ahead}
    s=${s//'${behind_count}'/$behind}
  elif (( ahead )); then
    s=$(symbol ahead)
    s=${s//'${count}'/$ahead}
  elif (( behind )); then
    s=$(symbol behind)
    s=${s//'${count}'/$behind}
  else
    s=$(symbol up_to_date)
  fi
  out+=$s
fi

out=${out%"${out##*[![:space:]]}"}   # trailing spaces
[ -n "$out" ] && printf ' \033[36m%s\033[0m' "$out"
exit 0
