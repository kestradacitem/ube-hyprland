-- GNOME-style window controls (hyprbars). Crimson theme to match the desktop palette.
-- Required from custom/general.lua. kb-minimize plugin stays DISABLED (hot-load crashes);
-- hyprbars alone provides the buttons.
--
-- Load flow (hyprland 0.57.2-5.1 + lua 5.5): calling hl.plugin.load() DURING config eval triggers
-- a re-entrant config reload that SIGSEGVs inside liblua -> crashes the whole login. So the plugin
-- is loaded POST-STARTUP by custom/execs.lua (`hyprctl plugin load ...; hyprctl reload`). Here we
-- only APPLY the config/buttons, and only once the plugin is actually loaded. On the initial login
-- eval hyprbars isn't loaded yet -> return and do nothing; the post-startup reload re-runs this.
if not hl.plugin.hyprbars then
    return
end

local dsp = "/home/kb/.local/bin/hl-dsp "

hl.config({
    plugin = {
        hyprbars = {
            bar_height                 = 26,
            bar_color                  = "rgb(000000)",      -- Viber-dark: pure black titlebar
            col                        = { text = "rgb(e6e0ec)" }, -- soft white text
            bar_text_size              = 10,
            bar_text_font              = "Adwaita Sans",
            bar_text_weight            = "bold",
            bar_text_align             = "center",
            bar_buttons_alignment      = "right",
            bar_padding                = 10,
            bar_button_padding         = 8,
            bar_part_of_window         = true,
            bar_precedence_over_border = true,
            inactive_button_color      = "rgba(00000000)",
            on_double_click            = "/home/kb/.local/bin/kb-maximize",
        },
    },
})

-- Buttons listed right -> left, GNOME order: minimize, maximize, close.
-- Viber-dark palette: close = accent purple #5345AE, min/max = darker purple #352b6b.
hl.plugin.hyprbars.add_button({ bg_color = "rgb(5345ae)", fg_color = "rgb(ffffff)", size = 16, icon = "󰖭",
    action = "/home/kb/.local/bin/kb-close" })
hl.plugin.hyprbars.add_button({ bg_color = "rgb(352b6b)", fg_color = "rgb(e6e0ec)", size = 16, icon = "󰖯",
    action = "/home/kb/.local/bin/kb-maximize" })
hl.plugin.hyprbars.add_button({ bg_color = "rgb(352b6b)", fg_color = "rgb(e6e0ec)", size = 16, icon = "󰖰",
    action = dsp .. "'hl.dsp.window.move({workspace=\"special:minimized\",follow=false})' movetoworkspacesilent special:minimized" })

-- Apps that draw their own GNOME-style header bar + buttons: no second bar.
hl.window_rule({
    name  = "nobar-csd-apps",
    match = { class = "^(org\\.gnome\\..*|(?i:.*codium.*)|(?i:onlyoffice.*)|(?i:firefox)|(?i:discord))$" },
    ["hyprbars:no_bar"] = true,
})
