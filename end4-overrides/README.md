# end-4 overrides

These are files from [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)
with small modifications for this theme. Copy them over the matching paths in a
working end-4 install (`~/.config/quickshell/ii/` unless noted).

| file | goes to | change |
|------|---------|--------|
| `BarContent.qml` | `modules/ii/bar/BarContent.qml` | brightness/volume scroll-hints hidden; top-bar scroll drives the speaker loudness (`kb-spkvol`); purple control button; **persistent mic on/off icon** by the wifi/bluetooth cluster |
| `ClockWidget.qml` | `modules/ii/bar/ClockWidget.qml` | full date format (`HH:MM · Weekday · DD Month · YYYY`); **click opens the calendar + agenda dropdown** instead of a hover popup |
| `ClockDropdown.qml` | `modules/ii/bar/ClockDropdown.qml` | **new** — two-pane dropdown: left monthly calendar (today/busy/free), right agenda for the next 21 days with Teams/Zoom **Join** or **map** buttons. Auto-fetches on open via `bin/kb-agenda-fetch` |
| `BatteryIndicator.qml` | `modules/ii/bar/BatteryIndicator.qml` | battery pill shows `NN%` (with sign) plus **time remaining** beside it |
| `Resource.qml` | `modules/ii/bar/Resource.qml` | RAM/Swap/CPU numbers carry a `%` sign |
| `Resources.qml` | `modules/ii/bar/Resources.qml` | **right-click** shows the resources popup (hover disabled via `tooltips.clickToShow`) |
| `StyledPopup.qml` | `modules/ii/bar/StyledPopup.qml` | adds `manualShow` + a `HyprlandFocusGrab` so bar popups open on **right-click** and dismiss on click-outside |
| `SysTrayMenu.qml` | `modules/ii/bar/SysTrayMenu.qml` | solid `m3surfaceContainer` card (matches the native popups) |
| `LeftSidebarButton.qml` | `modules/ii/bar/LeftSidebarButton.qml` | Arch logo dropdown (**About my System**, **Task Manager**, **Lock Screen**), click-outside dismiss; solid `m3surfaceContainer` card |
| `Media.qml` | `modules/ii/bar/Media.qml` | publishes the now-playing button to `GlobalStates`; **inline prev / play-pause / next** transport icons |
| `MediaControls.qml` | `modules/ii/mediaControls/MediaControls.qml` | media popup opens centred **under the bar's Media button**; "no player" placeholder centred too |
| `GlobalStates.qml` | `GlobalStates.qml` | adds `mediaButtonItem` — a handle to the bar's Media button for popup anchoring |
| `Appearance.qml` | `modules/common/Appearance.qml` | wider bar centre modules (`barCenterSideModuleWidth` 450→500) so the full clock + util buttons + battery fit without overlap |
| `KbDashboard.qml` | `modules/ii/sidebarRight/KbDashboard.qml` | **new** — oxblood-style control center: header (user + uptime + power/reboot/logout/suspend + caffeine), 8-tile quick-launch grid, wifi/bluetooth/DND/volume/mic toggles, XDG places, CPU/RAM/disk bars, Docker containers (start·stop·restart + **click to open web UI**), notifications. All live Material-You (ube) tokens. Power buttons **confirm "OK?" on first click**; the Record tile toggles `bin/kb-screenrec` and **turns red while recording**; the remote-desktop tile launches Remmina. Container web-UI open needs `kb-container-open` (from the oxblood `kb-dotfiles`). |
| `SidebarRight.qml` | `modules/ii/sidebarRight/SidebarRight.qml` | right sidebar (SUPER+N) loads `KbDashboard` in place of the stock `SidebarRightContent` |

The calendar dropdown reads a **private** published-iCal URL from
`~/.config/kb-calendar/outlook.ics.url` (never committed). `bin/kb-agenda-fetch`
writes `~/.cache/quickshell/kb-agenda/events.json`, which the dropdown renders.

Also edit `~/.config/hypr/hyprland/keybinds.lua` so the volume keys call the
loudness control instead of PipeWire:

```lua
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("$HOME/.local/bin/kb-spkvol up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("$HOME/.local/bin/kb-spkvol down"), { locked = true, repeating = true })
```

`kb-spkvol`: a single **tap = ±1%**, **holding = ±5%**; it moves the PipeWire sink
volume (which drives the codec Master/Speaker/PCM and the OSD) together with the
Cirrus **AMP1/AMP2** gains.

## Folder icons — Tela-circle-ube (#C7BFFF)

Nautilus folders are recolored to the live ube accent (`#C7BFFF`, the bar pill
colour) so they match the rest of the theme. The theme itself is a ~100 MB
generated copy and is **not** committed; regenerate it from Tela-circle-purple:

```bash
cd ~/.local/share/icons
cp -a Tela-circle-purple Tela-circle-ube
# recolor only the folder/places glyphs (purple #7e57c2 -> accent #c7bfff)
find Tela-circle-ube -type f -path '*/places/*.svg' -exec grep -l 7e57c2 {} + \
  | while read -r f; do sed -i 's/7e57c2/c7bfff/gi' "$f"; done
sed -i 's/^Name=.*/Name=Tela circle ube/' Tela-circle-ube/index.theme
gtk-update-icon-cache -f -t Tela-circle-ube

# activate
gsettings set org.gnome.desktop.interface icon-theme 'Tela-circle-ube'
sed -i 's/^gtk-icon-theme-name=.*/gtk-icon-theme-name=Tela-circle-ube/' \
  ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini
nautilus -q
```

Revert: `gsettings set org.gnome.desktop.interface icon-theme 'Tela-circle-purple'`.
