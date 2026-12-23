hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- kb: toggle floating/tiling for the focused window (oxblood used Super+T)
hl.bind("SUPER+T", hl.dsp.window.float(), {description = "Toggle floating"} )
