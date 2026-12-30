omarchy4mac_path="${PATH:-}"
for omarchy4mac_dir in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.cargo/bin" \
  "${HOMEBREW_PREFIX:-/opt/homebrew}/bin" /opt/homebrew/bin /opt/homebrew/sbin /usr/local/bin /usr/local/sbin; do
  case ":$omarchy4mac_path:" in
    *":$omarchy4mac_dir:"*) ;;
    *) omarchy4mac_path="$omarchy4mac_path:$omarchy4mac_dir" ;;
  esac
done
PATH="$omarchy4mac_path"
unset omarchy4mac_path omarchy4mac_dir
export PATH


omarchy_usage() {
  local omarchy_usage_name="$1"
  shift
  if [ "$#" -eq 0 ]; then
    printf 'usage: %s\n' "$omarchy_usage_name"
  else
    printf 'usage: %s %s\n' "$omarchy_usage_name" "$*"
  fi
}

omarchy_refuse() {
  printf '%s: unknown argument: %s\n' "$1" "$2" >&2
  exit 1
}

omarchy_no_args() {
  local omarchy_no_args_name="$1"
  shift
  case "${1:-}" in
    -h|--help) omarchy_usage "$omarchy_no_args_name"; exit 0 ;;
  esac
  if [ "$#" -ne 0 ]; then
    omarchy_refuse "$omarchy_no_args_name" "$1"
  fi
}
