-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

o.bind("SUPER + d", nil, "omarchy-menu")
o.bind("SUPER + q", "Close qindow", hl.dsp.window.close())

-- Unbind default SUPER+SHIFT+RETURN (was: Browser)
hl.unbind("SUPER + SHIFT + RETURN")
o.bind("SUPER + SHIFT + RETURN", "Emacs", { launch = "emacs" })

-- Backstop for the built-in lid-open handler (bindings/utilities.lua):
-- sometimes Hyprland reports the laptop panel as enabled while the kernel
-- never actually re-modeset it, leaving it physically blank. This polls
-- briefly and forces a real modeset if that mismatch shows up.
o.bind("switch:off:Lid Switch", nil, "omarchy-fix-lid-display")

-- Open whatever is missing from the workspace-1 set and snap it back into place.
o.bind("SUPER + ALT + W", "Workspace 1 layout", "ws1-layout")
