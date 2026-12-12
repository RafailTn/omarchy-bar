# Omarchy top bar

A custom top bar for the [Omarchy](https://omarchy.org/) shell: a bar layout and
five plugins. Needs Omarchy 4 (made on 4.6.0).

## Install

```sh
git clone <this repo's URL> radam-omarchy-bar
cd radam-omarchy-bar
./install.sh
```

The installer:

- copies the plugins into `~/.config/omarchy/plugins/`
- replaces the `bar` section of `~/.config/omarchy/shell.json`, keeping your
  tray's pinned and hidden icons
- turns off the built-in `omarchy.menu`, because `radam.menu` replaces it
- saves your previous `shell.json` in `~/.config/omarchy/radam-bar-backup/`
- restarts the shell (`./install.sh --no-restart` skips that)

Your dock, idle and lock settings, theme and everything else stay as they are.

Plugins run as code inside the Omarchy shell, so read them before installing.

## Uninstall

```sh
./uninstall.sh
```

This puts back the `shell.json` saved when the bar was installed and removes
the plugins.

To update, `git pull` and run `./install.sh` again.

## What's in it

- `bar.json`: the bar layout (widget order, position, background)
- `plugins/radam.menu`: app menu with a logo button
- `plugins/radam.rightpill`: one rounded capsule behind the widgets after it
- `plugins/radam.clock`: clock with a calendar panel
- `plugins/radam.workspaces`: workspace indicator
- `plugins/radam.sysstats`: CPU, RAM, GPU and VRAM usage

The `omarchy.*` widgets in the layout (power, network, audio and so on) come
with Omarchy.

## Notes

- `radam.sysstats` reads the CPU temperature from Intel's `coretemp` sensor and
  GPU figures from `nvidia-smi`. On other hardware the temperature shows 0 and
  the GPU is left out.
- The bar was made with a text size of 11: `omarchy display text size 11`.
- `radam.menu`, `radam.clock` and `radam.workspaces` are copies of Omarchy's
  built-in plugins as of December 2026, with changes. They do not follow later
  Omarchy updates to those plugins.
