# end-4 overrides

These are files from [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)
with small modifications for this theme. Copy them over the matching paths in a
working end-4 install:

| file | goes to | change |
|------|---------|--------|
| `BarContent.qml` | `~/.config/quickshell/ii/modules/ii/bar/BarContent.qml` | brightness/volume scroll-hints hidden; top-bar scroll drives the speaker loudness (`kb-spkvol`); purple control button |
| `LeftSidebarButton.qml` | `~/.config/quickshell/ii/modules/ii/bar/LeftSidebarButton.qml` | Arch logo top-left opens a dropdown: **About my System** (GNOME About panel), **Task Manager** (Resources), **Lock Screen**. Click-outside dismisses |
| `Media.qml` | `~/.config/quickshell/ii/modules/ii/bar/Media.qml` | publishes the now-playing button item to `GlobalStates`, so its popup can anchor under it |
| `MediaControls.qml` | `~/.config/quickshell/ii/modules/ii/mediaControls/MediaControls.qml` | media popup opens centred **under the bar's Media button** (via `mapToGlobal`), not pinned to screen centre; the "no player" placeholder is centred too |
| `GlobalStates.qml` | `~/.config/quickshell/ii/GlobalStates.qml` | adds `mediaButtonItem` — a handle to the bar's Media button for popup anchoring |

Also edit `~/.config/hypr/hyprland/keybinds.lua` so the volume keys call the
loudness control instead of PipeWire:

```lua
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("$HOME/.local/bin/kb-spkvol up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("$HOME/.local/bin/kb-spkvol down"), { locked = true, repeating = true })
```
