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

-- Alt+Tab switches between the windows of the current workspace only, in
-- most-recently-used order, like Windows/macOS. A quick Alt+Tab flips to the last window; keep Alt held and
-- tap Tab to go further back, Shift+Tab to step forward again. The order is
-- frozen when the hold starts and released with Alt.
local alttab = { list = nil, index = 0, at = 0 }

local function alttab_step(dir)
  -- Start a fresh hold, or recover if an Alt release was ever missed.
  if not alttab.list or os.time() - alttab.at > 3 then
    local ws = hl.get_active_workspace()
    if not ws then return end
    local list = {}
    for _, w in ipairs(hl.get_windows()) do
      if w.mapped and not w.hidden and w.workspace and w.workspace.id == ws.id then
        table.insert(list, w)
      end
    end
    if #list < 2 then return end
    table.sort(list, function(a, b) return a.focus_history_id < b.focus_history_id end)
    alttab.list, alttab.index = list, 1 -- 1 = the window focused now
  end
  alttab.at = os.time()
  local n = #alttab.list
  alttab.index = (alttab.index - 1 + dir) % n + 1
  local target = alttab.list[alttab.index]
  hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))
  hl.dispatch(hl.dsp.window.bring_to_top())
end

hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
hl.bind("ALT + TAB", function() alttab_step(1) end, { description = "Next most recently used window" })
hl.bind("ALT + SHIFT + TAB", function() alttab_step(-1) end, { description = "Previous most recently used window" })

local alttab_release_opts = { release = true, transparent = true, ignore_mods = true, non_consuming = true }
hl.bind("Alt_L", function() alttab.list = nil end, alttab_release_opts)
hl.bind("Alt_R", function() alttab.list = nil end, alttab_release_opts)

-- Open whatever is missing from the workspace-1 set and snap it back into place.
o.bind("SUPER + ALT + W", "Workspace 1 layout", "ws1-layout")
-- Same set, carried over to the external monitor's own workspace 1.
o.bind("SUPER + ALT + SHIFT + W", "Workspace 1 layout on external monitor", "ws1-layout --external")
