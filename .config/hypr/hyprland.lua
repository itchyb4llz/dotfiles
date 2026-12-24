-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Keep Discord, TradingView, Cursor and Notion fully opaque (no default transparency).
o.window("discord", { tag = "-default-opacity", opacity = "1 1" })
o.window("tradingview", { tag = "-default-opacity", opacity = "1 1" })
o.window("cursor", { tag = "-default-opacity", opacity = "1 1" })
o.window("notion", { tag = "-default-opacity", opacity = "1 1" })

-- Keep Brave at full opacity and undimmed even when unfocused.
o.window("brave-browser", { opacity = "1 1", no_dim = true })

-- Always open Spotify on the focused monitor's own workspace 9 (Super + 9).
-- A fixed "9" is only right on the laptop panel: Omarchy gives each monitor a
-- block of ten, and the mini PC's HDMI monitor owns 11-20. Spotify can name its
-- class only after it maps, so watch rule updates too, and move each window
-- once so it stays put after a manual move.
local monitor_workspaces = require("default.hypr.monitor-workspaces")
local spotify_placed = {}

local function place_spotify(window)
  if not window or spotify_placed[window.address] then
    return
  end
  if not (window.class or ""):match("^[sS]potify$") then
    return
  end
  local monitor = hl.get_active_monitor()
  if not monitor then
    return
  end
  spotify_placed[window.address] = true
  local id = monitor_workspaces.workspace_id(monitor, 9)
  hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = false, window = "address:" .. window.address }))
end

hl.on("window.open", place_spotify)
hl.on("window.update_rules", place_spotify)
hl.on("window.destroy", function(window)
  if window then
    spotify_placed[window.address] = nil
  end
end)

-- Always use the floating layout on workspace 1. Set here rather than in the
-- saved state under ~/.local/state, so a layout toggle only lasts until reload.
-- Workspace 11 is the HDMI monitor's workspace 1 (Omarchy gives each monitor
-- a block of ten, and block 0 stays reserved for the laptop panel), which is
-- the main workspace 1 on the mini PC, so float it too.
for _, ws in ipairs({ "1", "11" }) do
  o.workspace_mode({ workspace = ws, mode = "floating" })
end

-- Omarchy's floating mode switches to click-to-focus (follow_mouse = 0) on
-- floating workspaces. Keep focus-on-hover everywhere instead: re-apply it just
-- after Omarchy's own workspace/monitor handlers run.
local function keep_hover_focus()
  hl.timer(function()
    hl.config({ input = { follow_mouse = 1 } })
  end, { type = "oneshot", timeout = 1 })
end
hl.on("workspace.active", keep_hover_focus)
hl.on("monitor.focused", keep_hover_focus)
keep_hover_focus()

-- The Android emulator draws its own phone frame and keeps its toolbar in a
-- second window beside it. Leave both bare, at the size and place it gives them.
o.window("^Emulator$", {
  float = true,
  border_size = 0,
  rounding = 0,
  no_shadow = true,
  no_blur = true,
  no_anim = true,
  ["hyprbars:no_bar"] = true,
})
-- The space around the phone's corners is black on Wayland, so round it off.
-- 55 fits the phone at 405x864; use a bit less than 1/7 of its width for other sizes.
o.window({ class = "^Emulator$", title = "^Android Emulator.*" }, { rounding = 55 })

-- Use the Bibata cursor theme.
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "16")
hl.env("HYPRCURSOR_SIZE", "16")
