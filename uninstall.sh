#!/bin/bash

# Removes the bar: puts back the shell.json and any plugins that install.sh
# saved when the bar was first installed, and deletes the plugins it added.
#
#   ./uninstall.sh               uninstall, then restart the Omarchy shell
#   ./uninstall.sh --no-restart  uninstall without restarting the shell

set -euo pipefail

fail() {
  echo "uninstall: $*" >&2
  exit 1
}

restart=1
for arg in "$@"; do
  case "$arg" in
  --no-restart) restart=0 ;;
  -h | --help)
    sed -n '3,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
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
[[ -f $backup/shell.json ]] || fail "the bar is not installed (no backup in $backup)"

# Keep the config as it is now, in case something changed since the install.
cp -p "$shell_json" "$backup/shell.json.before-uninstall"
cat "$backup/shell.json" >"$shell_json"

for plugin in "$here"/plugins/*/; do
  id=$(basename "$plugin")
  rm -rf "${plugins:?}/$id"
  if [[ -e $backup/plugins/$id ]]; then
    mv "$backup/plugins/$id" "$plugins/$id"
  fi
done

# Set the used backup aside, so the next install saves a fresh one.
restored="$config/radam-bar-backup/restored-$(date +%Y%m%d-%H%M%S)"
mv "$backup" "$restored"

echo "Restored your previous setup. The backup is now in $restored"
if ((restart)); then
  omarchy restart shell
else
  echo "Restart the shell to see it: omarchy restart shell"
fi
