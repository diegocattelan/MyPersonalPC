# Start tmux from interactive terminal shells.
if [[ $- != *i* ]] \
  || [[ -n "${TMUX:-}" ]] \
  || [[ -n "${NO_AUTO_TMUX:-}" ]] \
  || ! [[ -t 0 && -t 1 ]] \
  || ! command -v tmux >/dev/null 2>&1; then
  return 0
fi

# A sandboxed shell must not seed the shared server with NoNewPrivs, which
# would also disable sudo in panes opened later by unrestricted terminals.
_tmux_autostart_allowed_linux() {
  if command grep -q '^NoNewPrivs:[[:space:]]*1$' /proc/self/status; then
    return 1
  fi

  local server_pid
  server_pid=$(tmux -N display-message -p '#{pid}' 2>/dev/null) || return 0
  if [[ $server_pid =~ ^[0-9]+$ ]] \
    && [[ -r /proc/$server_pid/status ]] \
    && command grep -q '^NoNewPrivs:[[:space:]]*1$' "/proc/$server_pid/status"; then
    printf '%s\n' 'tmux: auto-start skipped; the existing server has NoNewPrivs=1 (sudo blocked).' >&2
    return 1
  fi
  return 0
}

_tmux_autostart_allowed_macos() {
  return 0
}

_tmux_autostart_allowed() {
  case ${OSTYPE:-} in
    linux*) _tmux_autostart_allowed_linux ;;
    darwin*) _tmux_autostart_allowed_macos ;;
    *) return 0 ;;
  esac
}

if _tmux_autostart_allowed; then
  unset -f _tmux_autostart_allowed _tmux_autostart_allowed_linux _tmux_autostart_allowed_macos
else
  unset -f _tmux_autostart_allowed _tmux_autostart_allowed_linux _tmux_autostart_allowed_macos
  return 0
fi

if [[ -n "${SSH_TTY:-}" || -n "${SSH_CONNECTION:-}" ]]; then
  [[ -n "${NO_SSH_TMUX:-}" ]] && return 0
  exec tmux new-session -A -s ssh
fi

exec tmux new-session
