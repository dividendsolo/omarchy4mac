if [ -n "${OMARCHY_PATH_ONLY:-}" ]; then return 0; fi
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
