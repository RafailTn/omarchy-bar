#!/bin/bash

# Installs the bar: copies the plugins into ~/.config/omarchy/plugins and
# replaces the "bar" section of ~/.config/omarchy/shell.json. Dock, idle and
# every other setting are left as they are.
#
#   ./install.sh               install, then restart the Omarchy shell
#   ./install.sh --no-restart  install without restarting the shell

set -euo pipefail

fail() {
  echo "install: $*" >&2
  exit 1
}

restart=1
for arg in "$@"; do
  case "$arg" in
  --no-restart) restart=0 ;;
  -h | --help)
    sed -n '3,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *) fail "unknown option: $arg" ;;
  esac
done

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config="$HOME/.config/omarchy"
plugins="$config/plugins"
shell_json="$config/shell.json"
backup="$config/radam-bar-backup/current"

command -v jq >/dev/null || fail "jq is required"
command -v omarchy >/dev/null || fail "this needs Omarchy (the omarchy command was not found)"

# A backup that is still there means the bar is already installed: update the
# plugins and the layout, and keep the backup of the setup from before it.
update=0
[[ -f $backup/shell.json ]] && update=1

mkdir -p "$plugins" "$backup"

if [[ ! -f $shell_json ]]; then
  default="${OMARCHY_PATH:-/usr/share/omarchy}/config/omarchy/shell.json"
  [[ -f $default ]] || fail "no $shell_json and no default to start from"
  cp "$default" "$shell_json"
fi
((update)) || cp -p "$shell_json" "$backup/shell.json"

for plugin in "$here"/plugins/*/; do
  id=$(basename "$plugin")
  if [[ -e $plugins/$id || -L $plugins/$id ]]; then
    if ((update)); then
      rm -rf "${plugins:?}/$id"
    else
      mkdir -p "$backup/plugins"
      mv "$plugins/$id" "$backup/plugins/$id"
    fi
  fi
  cp -r "$plugin" "$plugins/$id"
done
chmod +x "$plugins/radam.sysstats/stats.sh"

# Swap in the bar, keeping the tray settings (pinned and hidden icons) already
# there, and let radam.menu stand in for the built-in menu.
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
jq --slurpfile bar "$here/bar.json" '
  ([(.bar.layout // {}) | .[]? | .[]? | select(type == "object" and .id == "omarchy.tray")][0]) as $tray
  | .bar = $bar[0]
  | if $tray then
      .bar.layout.left |= map(if .id == "omarchy.tray" then $tray else . end)
    else . end
  | .disabledPlugins = ((.disabledPlugins // []) + ["omarchy.menu"] | unique)
  | .cloneSourceRestores = ((.cloneSourceRestores // []) + ["radam.menu"] | unique)
' "$shell_json" >"$tmp"
cat "$tmp" >"$shell_json"

echo "Installed. Your previous setup is saved in $backup"
if ((restart)); then
  omarchy restart shell
else
  echo "Restart the shell to see it: omarchy restart shell"
fi
