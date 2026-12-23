# ube-hyprland 🍠

> *It started at 2 a.m., with speakers that sounded like they were drowning.*
>
> *A G14 glowing in a dark room. A terminal the color of midnight. And one stubborn
> question that wouldn't let go: why does turning the volume **down** have to mean
> turning the quality **down** with it? The answer was buried deep — past PipeWire,
> past the codec, inside two tiny Cirrus amplifiers that only sang when fed a hot
> signal. One by one the dials were dragged into the light and tested by ear, until
> a single violet glow flickered on — the color of **ube**, of warm halaya on a cold
> night — and the little machine finally sounded the way it was always meant to.*

A dark [Hyprland](https://hypr.land) rice the color of **ube** (Philippine purple yam):
near-black surfaces, one deep-violet accent, and an audio pipeline rebuilt from the
ALSA mixer up so loudness never costs you quality.

**Tested on the ASUS ROG Zephyrus G14 (2025, GA403)** running CachyOS, with its dual
Cirrus Logic **CS35L56** smart amplifiers.

Built on top of [**end-4/dots-hyprland**](https://github.com/end-4/dots-hyprland)
(the *illogical-impulse* Quickshell setup) — install that first, then layer this on.

---

## 📸 Screenshots

**The M1 / M2 volume keys** — one key moves all five ALSA playback dials together, so loudness changes without the smart-amp DSP muddying the signal (purple OSD, naturally):

![volume keys demo](images/volume-keys.gif)

**The terminal** — kitty on the ube palette, running on the G14 itself:

![terminal](images/terminal.png)

**The login greeter** — note the purple password border:

![login greeter](images/greeter.png)

**`kb-audio-deck`** — the live ALSA control deck used to find the clean loudness levers by ear:

![audio deck](images/audio-deck.png)

---

## 🎨 The palette

Inspired by Viber's dark theme — pure black with a single purple accent.

| role | color |
|------|-------|
| accent (ube violet) | `#5345ae` |
| accent light | `#8b7ee0` |
| surfaces / background | `#000000` |
| text | `#e6e0ec` / `#ffffff` |

Applied across the Quickshell palette (`theme/colors.json`), the shell appearance
(`config.json`), the kitty terminal (`theme/kitty-theme.conf`), the hyprbars
titlebars (`titlebars.lua`), and the login greeter's password border.

---

## 🔊 Audio: loudness without quality loss  *(the whole reason this exists)*

On the G14, the two CS35L56 amps sound **best fed a hot, full-scale signal**. Lowering
the normal system volume attenuates the digital path *into* the amps, and their DSP
sounds muffled/"in a cave" when it's starved. So the usual slider traded quality for
quietness — unusable.

**The fix:** don't touch PipeWire at all. Move loudness in the **hardware mixer**
instead, all five playback dials together (proportionally), so the gain staging stays
balanced and clean at every level:

```
Master · Speaker · PCM · AMP1 Speaker · AMP2 Speaker   →  moved together
```

### Keys & remapping

| key | action |
|-----|--------|
| **M1** (`XF86AudioRaiseVolume`) | loudness **+5%** (all 5 dials) |
| **M2** (`XF86AudioLowerVolume`) | loudness **−5%** (all 5 dials) |
| top-bar scroll | same loudness control |
| **Mute** (`XF86AudioMute`) | normal sink mute; any volume press auto-unmutes |

- `bin/kb-spkvol` — the control (`up` / `down` / `set N` / `restore`); moves all 5
  ALSA dials together, stores one 0–100 level in `~/.config/kb-spkvol.level`. PipeWire
  is left clean at 100% (bit-perfect) and never touched.
- `bin/kb-audio-deck` — a live GTK slider deck for **every** raw ALSA control on the
  card (how the right levers were found, by ear).
- `systemd/kb-spkvol-restore.service` — re-applies your level on login and after any
  PipeWire/WirePlumber restart.

Wire the keys by editing end-4's `keybinds.lua` — see [`end4-overrides/`](end4-overrides/).

---

## 📦 Install (sketch)

1. Install [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) and get it running.
2. Copy `.config/hypr/custom/`, `.config/hypr/titlebars.lua`,
   `.config/illogical-impulse/config.json`, and `.config/kitty/kitty.conf` into `~/.config/`.
3. Apply the palette: `theme/colors.json` →
   `~/.local/state/quickshell/user/generated/colors.json`, and `theme/kitty-theme.conf`
   → `~/.local/state/quickshell/user/generated/terminal/`.
4. Audio: `install -m755 bin/kb-spkvol bin/kb-audio-deck ~/.local/bin/`,
   `systemctl --user enable --now kb-spkvol-restore` (after copying the unit), and apply
   the [`end4-overrides/`](end4-overrides/).
5. *(optional)* Greeter purple border: `greeter/greeter.py`.

> Paths assume the end-4 layout. Back up your own configs first.

---

## 🙏 Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) — the base framework.
- Everything in this repo (theme, scripts, remapping) is MIT-licensed — see [LICENSE](LICENSE).
