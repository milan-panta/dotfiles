-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
omarchy_preinstalled_bindings = false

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
-- Steam window sizing (overrides Omarchy's default 1100x700 on 4K)
o.window({ class = "steam", title = "Steam" }, { center = true, size = { 1600, 1000 } })
o.window({ class = "steam", title = "Friends List" }, { size = { 500, 900 } })

-- Webcam mirror (~/.local/bin/mirror): float at 16:9 so there are no black bars
o.window({ class = "^mirror$" }, {
  tag = "-default-opacity",
  opacity = "1 1",
  float = true,
  center = true,
  size = { "(monitor_h*16/15)", "(monitor_h*3/5)" },
})

-- qalc calculator (Super+Ctrl+Q): float centered, portrait like a calculator app
o.window({ class = "^org.omarchy.qalc$" }, { float = true, center = true, size = { 380, 600 } })

-- Put ~/.local/bin ahead of Omarchy's bin dir so personal wrappers win, e.g.
-- ~/.local/bin/omarchy-agent, which starts Claude in bypassPermissions (Super+`).
do
  local home = os.getenv("HOME")
  local first = { home .. "/.local/bin", (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/bin" }
  local path = { first[1], first[2] }
  for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
    if entry ~= first[1] and entry ~= first[2] then table.insert(path, entry) end
  end
  hl.env("PATH", table.concat(path, ":"))
end
