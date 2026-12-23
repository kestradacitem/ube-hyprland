
-- oxblood-style float-all: enforce floating live (window rules do not hot-reload)
hl.on("hyprland.start", function ()
    hl.exec_cmd("$HOME/.local/bin/kb-float-all")
end)

-- resident categorized app drawer (opened by the dock appgrid button)
hl.on("hyprland.start", function ()
    hl.exec_cmd("nwg-drawer -r")
end)

-- GNOME-style drag-to-edge/corner window snapping
hl.on("hyprland.start", function ()
    hl.exec_cmd("$HOME/.config/hypr/custom/scripts/edge-snap.py")
end)

-- Audio: restore saved loudness by moving the 5 playback dials together (no PipeWire lock)
hl.on("hyprland.start", function ()
    hl.exec_cmd("sleep 3; $HOME/.local/bin/kb-spkvol restore")
end)

-- Remmina system-tray applet (top-right), for quick 1-click remote access
hl.on("hyprland.start", function ()
    hl.exec_cmd("remmina -i")
end)

-- GNOME-style window titlebars (hyprbars): load AFTER startup, NOT during config eval.
-- Calling hl.plugin.load() while the lua config is being evaluated triggers a re-entrant config
-- reload that SIGSEGVs inside liblua 5.5 on hyprland 0.57.2-5.1 -> the whole login crashes.
-- Loading post-startup + reloading applies the config from titlebars.lua with no re-entrancy.
hl.on("hyprland.start", function ()
    hl.exec_cmd("sleep 1.5; hyprctl plugin load /home/kb/.local/lib/hyprland/libhyprbars.so && hyprctl reload")
end)
