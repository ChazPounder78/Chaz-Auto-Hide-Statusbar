# Auto-Hide Status Bar

Auto-hide the Omarchy status bar unless the pointer is over its edge. A bar icon
toggles auto-hide on/off and opens a settings menu with edge sensitivity,
hide-delay and show-delay sliders, plus an optional animated hide/show.

Runs as a lightweight Python daemon (systemd user unit, near-zero idle CPU) plus
a bar widget with an English UI. MIT licensed.

## Features

- Auto-hide the bar; the pointer near the bar's edge reveals and holds it
- Toggle from the bar icon (right-click to flip on/off directly)
- Settings menu: on/off, show distance, hide delay, show delay
- Optional animated hide/show (slide / slide+fade / fade) with adjustable duration
- Menu auto-closes after 1 minute without interaction (never blocks the idle screensaver)
- English UI
- Tiny footprint: one Python process (stdlib only), state files under `~/.local/state/omarchy`

## Requirements

- Omarchy (Hyprland + Quickshell shell) — provides the bar, widget APIs and the `omarchy` CLI
- Python 3 (standard library only, no third-party packages)
- systemd user services (`systemctl`, `systemd-run`)

No external services, accounts or root access are needed.

## Installation

### Option A — from Omarchy plugins (recommended)

```sh
omarchy plugin add https://github.com/ChazPounder78/Chaz-Auto-Hide-Statusbar --enable
omarchy restart shell
```

Then make sure the widget is on the bar: if the bar layout doesn't pick it up
automatically, add it with:

```sh
omarchy plugin enable chaz.bar-autohide
```

Click the bar icon and toggle **Auto-hide** on. The daemon is started and managed
by the plugin itself (via `systemd-run --user`), so no autostart line or extra
service files are required.

### Option B — manual install

```sh
git clone https://github.com/ChazPounder78/Chaz-Auto-Hide-Statusbar.git /tmp/chaz-bar-autohide
mkdir -p ~/.config/omarchy/plugins/chaz.bar-autohide
cp -r /tmp/chaz-bar-autohide/{manifest.json,BarWidget.qml,Panel.qml,lang.js,bin} ~/.config/omarchy/plugins/chaz.bar-autohide/
```

Add `chaz.bar-autohide` to the bar layout (`bar.layout.right` in
`~/.config/omarchy/shell.json` or via `omarchy plugin enable chaz.bar-autohide`),
restart the shell, and toggle auto-hide on from the bar icon.

## Usage

- **Bar icon**: click to open/close the settings menu; right-click to toggle auto-hide.
- **Scripting** (the widget calls these itself; useful for keybinds):
  - `bin/omarchy-bar-autohide-ctl status` — `on` / `off` / `starting`
  - `bin/omarchy-bar-autohide-ctl on|off|toggle` — enable / disable / flip
  - `bin/omarchy-bar-autohide-ctl ensure` — start the daemon iff enabled (used at load)
  - `bin/omarchy-bar-autohide-ctl hold on|off` — pause/resume the hide countdown
  - `bin/omarchy-bar-autohide-ctl config get` — print the current config as JSON
  - `bin/omarchy-bar-autohide-ctl config set strip=… grace=… showdelay=… anim.on=… anim.style=… anim.ms=…`

  `ctl` finds its daemon next to itself (the plugin's `bin/`) on load.

- Config persists in `~/.config/omarchy/bar-autohide.conf`; the enable flag lives
  in `~/.local/state/omarchy/toggles/bar-autohide`.

## Optional: animate the system bar

By default the bar appears/disappears instantly. To animate Omarchy's own
`Bar.qml` (glide/fade instead of instant hide), apply the optional patch:

```sh
./scripts/patch-bar-anim.sh
```

It is idempotent, keeps the original under
`~/.local/state/omarchy/bar-autohide-backup/` and restores it via the generated
`uninstall.sh`.

## Uninstall

```sh
omarchy plugin disable chaz.bar-autohide
omarchy plugin remove chaz.bar-autohide      # or omarchy plugin remove --yes
```

Optional, to also clear state/config:

```sh
rm -f ~/.config/omarchy/bar-autohide.conf
rm -f ~/.local/state/omarchy/toggles/bar-autohide*
```

If the bar animation patch was applied, restore `Bar.qml` first:
`~/.local/state/omarchy/bar-autohide-backup/uninstall.sh`.

## Repository layout

```
manifest.json        Omarchy plugin manifest (schema version 1, bar-widget kind)
BarWidget.qml        Bar icon widget (toggle, menu, daemon handoff)
Panel.qml            Settings menu (quickshell KeyboardPanel)
lang.js              UI strings (English)
bin/                 Daemon (python) + ctl (bash) — self-contained, sibling-aware
scripts/             Optional bar-animation patch
preview.png          Menu screenshot
```

## Development

Validate a folder against the plugin schema:

```sh
omarchy plugin validate ~/Chaz-Auto-Hide-Statusbar
```

## Changelog

- **v0.1.1** — English-only UI (removed the localised/Swedish strings).
- **v0.1.0** — Marketplace-ready release: flat repo layout (manifest at root),
  self-locating daemon/ctl (works from the plugin dir or `~/.local/bin`),
  daemon auto-start on load, author/description updates, rewritten README.

## License

MIT © 2026 ChazPounder78