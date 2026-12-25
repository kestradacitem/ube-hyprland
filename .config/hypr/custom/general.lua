require("titlebars")

-- kb: fix right-click context menus landing far from the pointer.
-- end-4 defaults xwayland.force_zero_scaling = true. That is a known Hyprland
-- bug (hyprwm/Hyprland #2879 / #2880 / #2552): with it on, XWayland context
-- menus are placed at the wrong spot, the error growing the further from the
-- origin -- which is why it hit Thorium (XWayland) and VMware but not
-- left-clicks. This display is scale=1, so zero-scaling buys nothing here.
hl.config({
    xwayland = {
        force_zero_scaling = false
    }
})
