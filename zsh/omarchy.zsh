export EDITOR="${EDITOR:-nvim}"
export BAT_THEME=ansi
export MANROFFOPT="-c"
export MANPAGER="sh -c 'col -bx | bat -l man -p'"

alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
alias eff='$EDITOR -- "$(ff)"'

eval "$(zoxide init zsh)"
zd() {
  if (( $# == 0 )); then
    builtin cd ~ || return
  elif [[ -d $1 ]]; then
    builtin cd "$1" || return
  else
    z "$@" || { echo "Error: Directory not found"; return 1; }
    printf "\U000F17A9 "
    pwd
  fi
}
alias cd='zd'

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

alias d='docker'
alias r='rails'
alias t='tmux attach || tmux new -s Work'
alias h='herdr'
alias mup='MISE_MINIMUM_RELEASE_AGE=0 mise up'
n() { if [ "$#" -eq 0 ]; then command nvim . ; else command nvim "$@"; fi; }

alias g='git'
alias gcm='git commit -m'
alias gcam='git commit -a -m'
alias gcad='git commit -a --amend'


_herdr_ratio() {
  emulate -L ksh
  awk -v a="$1" -v b="$2" 'BEGIN { printf "%.4f", a / b }'
}

_herdr_split() {
  emulate -L ksh
  herdr pane split "$1" --direction "$2" --ratio "$3" --cwd "$4" --no-focus |
    jq -r '.result.pane.pane_id'
}

hdl() {
  emulate -L ksh
  [[ -z $1 ]] && { echo "Usage: hdl <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
  [[ -z $HERDR_PANE_ID ]] && { echo "You must start herdr to use hdl."; return 1; }

  local current_dir="${PWD}"
  local editor_pane ai_pane ai2_pane
  local ai="$1"
  local ai2="${2:-}"

  editor_pane="$HERDR_PANE_ID"

  herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null

  _herdr_split "$editor_pane" down 0.85 "$current_dir" >/dev/null

  ai_pane=$(_herdr_split "$editor_pane" right 0.7 "$current_dir")

  if [[ -n $ai2 ]]; then
    ai2_pane=$(_herdr_split "$ai_pane" down 0.5 "$current_dir")
    herdr pane run "$ai2_pane" "$ai2" >/dev/null
  fi

  herdr pane run "$ai_pane" "$ai" >/dev/null

  herdr pane run "$editor_pane" "$EDITOR ." >/dev/null
}

hds() {
  emulate -L ksh
  [[ -n $1 ]] && { echo "Usage: hds"; return 1; }
  [[ -z $HERDR_PANE_ID ]] && { echo "You must start herdr to use hds."; return 1; }

  local current_dir="${PWD}"
  local editor_pane diff_pane terminal_pane opencode_pane

  editor_pane="$HERDR_PANE_ID"

  herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null

  terminal_pane=$(_herdr_split "$editor_pane" down 0.5 "$current_dir")
  diff_pane=$(_herdr_split "$editor_pane" right 0.5 "$current_dir")
  opencode_pane=$(_herdr_split "$terminal_pane" right 0.5 "$current_dir")

  herdr pane run "$editor_pane" "nvim ." >/dev/null
  herdr pane run "$diff_pane" "hunk diff --watch" >/dev/null
  herdr pane run "$opencode_pane" "opencode" >/dev/null
}

hdlm() {
  emulate -L ksh
  [[ -z $1 ]] && { echo "Usage: hdlm <c|cx|codex|other_ai> [<second_ai>]"; return 1; }
  [[ -z $HERDR_PANE_ID ]] && { echo "You must start herdr to use hdlm."; return 1; }

  local ai="$1"
  local ai2="${2:-}"
  local base_dir="$PWD"
  local first=true
  local hdl_command

  herdr workspace rename "$HERDR_WORKSPACE_ID" "$(basename "$base_dir")" >/dev/null

  for dir in "$base_dir"/*/; do
    [[ -d $dir ]] || continue
    local dirpath="${dir%/}"

    printf -v hdl_command 'hdl %q' "$ai"
    [[ -n $ai2 ]] && printf -v hdl_command '%s %q' "$hdl_command" "$ai2"

    if $first; then
      printf -v hdl_command 'cd %q && %s' "$dirpath" "$hdl_command"
      herdr pane run "$HERDR_PANE_ID" "$hdl_command" >/dev/null
      first=false
    else
      local pane_id
      pane_id=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$dirpath" --no-focus |
        jq -r '.result.root_pane.pane_id')
      herdr pane run "$pane_id" "$hdl_command" >/dev/null
    fi
  done
}

hsl() {
  emulate -L ksh
  [[ -z $1 || -z $2 ]] && { echo "Usage: hsl <pane_count> <command>"; return 1; }
  [[ -z $HERDR_PANE_ID ]] && { echo "You must start herdr to use hsl."; return 1; }

  local count="$1"
  local cmd="$2"
  local current_dir="${PWD}"
  local -a columns panes

  herdr tab rename "$HERDR_TAB_ID" "$(basename "$current_dir")" >/dev/null

  local cols=1
  while (( cols * cols < count )); do ((cols++)); done

  columns=("$HERDR_PANE_ID")
  local k
  for (( k = 1; k < cols; k++ )); do
    columns+=("$(_herdr_split "${columns[-1]}" right "$(_herdr_ratio 1 $((cols - k + 1)))" "$current_dir")")
  done

  local col index rows j last
  for (( index = 0; index < cols; index++ )); do
    col="${columns[index]}"
    rows=$(( count / cols ))
    (( index < count % cols )) && (( rows++ ))
    panes+=("$col")
    last="$col"
    for (( j = 1; j < rows; j++ )); do
      last=$(_herdr_split "$last" down "$(_herdr_ratio 1 $((rows - j + 1)))" "$current_dir")
      panes+=("$last")
    done
  done

  local pane
  for pane in "${panes[@]}"; do
    herdr pane run "$pane" "$cmd" >/dev/null
  done
}

_omarchy_complete() {
  _compskip=all
  local cmd=$words[1]
  local pos=$(( CURRENT - 1 ))
  local -a list
  local item dir
  case "$cmd:$pos" in
    omarchy-network:1) list=(wifi ethernet bluetooth) ;;
    omarchy-network:2) list=(on off) ;;
    omarchy-gestures:1) list=(on off status) ;;
    omarchy-workspace-layout:1) list=(cycle back restore) ;;
    omarchy-notice:1) list=(time weather battery) ;;
    omarchy-appearance:1) list=(transparency corners) ;;
    omarchy-appearance:2)
      case "$words[2]" in
        transparency) list=(opaque transparent glassy) ;;
        corners) list=(theme sharp rounded) ;;
      esac ;;
    omarchy-region:1) list=(timezone timezones measurement weekday date) ;;
    omarchy-region:2)
      case "$words[2]" in
        measurement) list=(metric us) ;;
        weekday) list=(sunday monday tuesday wednesday thursday friday saturday) ;;
        date) list=(iso us day-first region) ;;
      esac ;;
    omarchy-agent:1) list=(claude codex grok hermes openclaw) ;;
    omarchy-agent-usage:1) list=(claude codex grok) ;;
    omarchy-agent-usage:2) list=(--force) ;;
    omarchy-default-agent:1) list=(--list --install claude codex grok hermes openclaw) ;;
    omarchy-editor:1) list=(--list) ;;
    omarchy-ollama:1) list=(--list --pulled --install --run --serve) ;;
    omarchy-chromium-setup:1) list=(--keep-settings) ;;
    omarchy-bg-set:1)
      compadd -- --login --reapply --power
      _files
      return 0
      ;;
    theme:1)
      dir="$HOME/.config/theme-switcher/cache"
      [[ -d $dir ]] || return 0
      for item in "$dir"/*(N); do
        [[ -d $item ]] && list+=("${item:t}")
      done
      ;;
  esac
  (( ${#list[@]} )) || return 0
  compadd -- "${list[@]}"
}

_omarchy_bin_dir=${${(%):-%x}:A:h:h}/bin
_omarchy_register_completions() {
  local f
  local -a cmds
  for f in "$_omarchy_bin_dir"/*(N); do
    [[ -f $f && $f != *.swift ]] || continue
    [[ ${f:t} == omarchy-* ]] && continue
    cmds+=("${f:t}")
  done
  compdef _omarchy_complete -p 'omarchy-*'
  compdef _omarchy_complete "${cmds[@]}"
}

if ! (( $+functions[compdef] )); then
  autoload -Uz compinit && compinit -i
fi
if (( $+functions[compdef] )); then
  _omarchy_register_completions
fi

omarchy_up_to_date() {
  local dir="${OMARCHY4MAC_DIR:-${${(%):-%x}:A:h:h}}"
  local state="$HOME/.local/state/omarchy4mac"
  local head ref applied file name line
  [[ -f "$state/applied-commit" ]] || return 1
  [[ -f "$dir/.git/HEAD" ]] || return 1
  head="$(<"$dir/.git/HEAD")"
  if [[ "$head" == ref:\ * ]]; then
    ref="${head#ref: }"
    if [[ -f "$dir/.git/$ref" ]]; then
      head="$(<"$dir/.git/$ref")"
    else
      head=""
      if [[ -f "$dir/.git/packed-refs" ]]; then
        while IFS= read -r line; do
          if [[ "$line" == *" $ref" ]]; then head="${line%% *}"; break; fi
        done < "$dir/.git/packed-refs"
      fi
      [[ -n "$head" ]] || return 1
    fi
  fi
  applied="$(<"$state/applied-commit")"
  [[ "${head//[[:space:]]/}" == "${applied//[[:space:]]/}" ]] || return 1
  [[ -f "$HOME/Library/LaunchAgents/com.omarchy-mac.update.plist" ]] || return 1
  for file in "$dir"/bin/*; do
    [[ -e "$file" ]] || continue
    name="${file##*/}"
    case "$name" in
      *.swift)
        name="${name%.swift}"
        [[ -e "$HOME/.local/bin/$name" ]] || return 1
        ;;
      *)
        [[ -L "$HOME/.local/bin/$name" ]] || return 1
        ;;
    esac
  done
  return 0
}

if [[ -z ${_omarchy4mac_out_of_date_checked:-} ]]; then
  _omarchy4mac_out_of_date_checked=1
  if ! omarchy_up_to_date; then
    print -r -- "omarchy4mac is out of date, run omarchy4mac-update"
  fi
fi

