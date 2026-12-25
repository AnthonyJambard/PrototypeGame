# Shared functions for the helpers. Source this file; do not run it.
set -euo pipefail

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE_DIR="${PG_CACHE:-$TOOLS_DIR/cache}"
INSTALL_DIR="${PG_HOME:-$HOME/.local/share/pgtools}"
# shellcheck source=../versions.env
source "$TOOLS_DIR/versions.env"

log() { printf '[%s] %s\n' "$(basename "$0")" "$*" >&2; }
die() { log "ERROR: $1"; exit "${2:-2}"; }

# Print the header comment of the calling script as its help text.
usage() { sed -n '2,/^$/s/^# \{0,1\}//p' "$0" >&2; exit 2; }

# Print the path of the Godot binary. GODOT overrides it (for example in CI).
godot_bin() {
  local bin="${GODOT:-$INSTALL_DIR/godot/godot}"
  [[ -x "$bin" ]] || die "Godot is not installed. Run: bash $TOOLS_DIR/setup.sh godot"
  printf '%s\n' "$bin"
}

require_project() {
  [[ -f "$1/project.godot" ]] || die "No project.godot in: $1"
}

# Point Godot at a temporary user data folder, so real settings are never used.
isolate_user_data() {
  export XDG_DATA_HOME="$1/data" XDG_CONFIG_HOME="$1/config" XDG_CACHE_HOME="$1/cache"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
}

# Import assets and build the class_name cache. Args: project, log file.
import_project() {
  local godot status=0; godot="$(godot_bin)"
  timeout "${IMPORT_TIMEOUT:-600}" "$godot" --headless --path "$1" --import >"$2" 2>&1 || status=$?
  if ((status != 0)) || grep -qE 'SCRIPT ERROR|Parse Error|Failed loading resource' "$2"; then
    grep -E 'ERROR|Parse Error|at:' "$2" | head -30 >&2 || true
    log "Import failed (exit $status): $1"
    return 1
  fi
}
