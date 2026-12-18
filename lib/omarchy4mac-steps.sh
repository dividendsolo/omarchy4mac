link() {
  local src="$DIR/$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    if [ "${DRY:-0}" = 1 ]; then echo "    ok: ${dst/#$HOME/${TILDE:-~}} already linked"; fi
    return 0
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    say "  backing up $dst -> $dst.bak-$STAMP"
    run mv "$dst" "$dst.bak-$STAMP"
  fi
  if [ "${DRY:-0}" != 1 ]; then mkdir -p "$(dirname "$dst")"; fi
  run ln -s "$src" "$dst"
}

omarchy_link_bin() {
  local root="${1:-$DIR}" file name
  for file in "$root"/bin/*; do
    [ -e "$file" ] || continue
    name="${file##*/}"
    case "$name" in *.swift) continue ;; esac
    link "bin/$name" "$HOME/.local/bin/$name"
  done
}

omarchy_build_swift() {
  local root="${1:-$DIR}" name="$2"
  run mkdir -p "$HOME/.local/bin"
  run swiftc -O -o "$HOME/.local/bin/$name" "$root/bin/$name.swift"
}

omarchy_agent_program() {
  plutil -extract ProgramArguments json -o - "$1" 2>/dev/null
}

omarchy_retire_duplicates() {
  local ours="$1" program other
  program="$(omarchy_agent_program "$ours")"
  [ -n "$program" ] || return 0
  for other in "$HOME/Library/LaunchAgents"/*.plist; do
    [ -e "$other" ] && [ "$other" != "$ours" ] || continue
    [ "$(omarchy_agent_program "$other")" = "$program" ] || continue
    say "  retiring ${other##*/}: it starts the same program as ${ours##*/}"
    launchctl unload "$other" 2>/dev/null || true
    rm -f "$other"
  done
}

omarchy_record_applied() {
  local root="${1:-$DIR}" state="$HOME/.local/state/omarchy4mac"
  mkdir -p "$state"
  git -C "$root" rev-parse HEAD > "$state/applied-commit"
}

omarchy_load_launchd() {
  local root="${1:-$DIR}" file name dst
  run mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
  for file in "$root"/launchd/*.plist; do
    [ -e "$file" ] || continue
    name="${file##*/}"
    dst="$HOME/Library/LaunchAgents/$name"
    case "$name" in
      *theme-appearance*) [ "${LISTENER:-0}" = 1 ] || continue ;;
      *background-power*) [ "${PLAYER:-0}" = 1 ] || continue ;;
    esac
    if [ "${DRY:-0}" = 1 ]; then echo "    would: install ${dst/#$HOME/${TILDE:-~}} and launchctl load it"; continue; fi
    sed "s|/Users/YOU|$HOME|g" "$file" > "$dst"
    omarchy_retire_duplicates "$dst"
    [ "$name" = "${RUNNING_AGENT:-}" ] && continue
    launchctl unload "$dst" 2>/dev/null || true
    launchctl load "$dst"
  done
}
