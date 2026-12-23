-- Floating desktop (oxblood): no tiling — every window floats and opens centred.
-- NOTE: under Hyprland's lua config provider these rules apply at login/startup,
-- NOT on `hyprctl reload`. The live enforcer is ~/.local/bin/kb-float-all.
hl.window_rule({ match = { class = ".*" }, float = true })
hl.window_rule({ match = { class = ".*" }, center = true })
