-- Scale, resolution and arrangement are set from the monitor panel in the top
-- bar, as are refresh rate and rotation, and saved for each monitor in
-- ~/.local/state/omarchy/monitors/settings. This file is for what the panel
-- doesn't cover, and it loads after Omarchy's defaults. A choice made in the
-- panel still wins for that monitor, unless the panel's choices are switched
-- off below.
--
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

-- Ignore the monitor panel's saved choices, so this file alone sets every
-- monitor, such as to keep the same setup in your dotfiles across machines.
-- The panel's changes then last only until Hyprland reloads. With the panel
-- off, match a monitor by its description rather than the port it's in:
-- hl.monitor({ output = "desc:Dell Inc. DELL U2723QE", mode = "preferred", position = "auto", scale = 1.5 })
-- omarchy_monitor_panel_settings = false

-- Scale every monitor without a choice of its own (Omarchy picks "auto").
-- hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.6 })

-- GTK and XWayland scale, a whole number (Omarchy sets 2 until a scale is
-- chosen in the panel, then follows the lowest monitor scale).
-- hl.env("GDK_SCALE", "1")

-- Keep a monitor off, such as the phantom output an Apple 6K XDR can show.
-- hl.monitor({ output = "DP-3", disabled = true })

-- Run a mode the panel doesn't offer: a resolution below 1080p or of another
-- shape, a fast rate at a resolution other than the current one, or a scale
-- outside its presets.
-- hl.monitor({ output = "DP-2", mode = "2560x1440@144", position = "auto", scale = 1.5 })

-- 10-bit color.
-- hl.monitor({ output = "DP-2", mode = "preferred", position = "auto", scale = 1, bitdepth = 10 })

-- Variable refresh rate (0 = off, 1 = always, 2 = fullscreen only, 3 = fullscreen games/video).
-- Modo 2 + regras no_vrr em apps.lua: VRR em fullscreen de jogo, nunca em
-- vídeo/navegador (fullscreen de vídeo piscava no OLED).
hl.config({ misc = { vrr = 2 } })

-- HDR automático em fullscreen: conteúdo HDR (PQ/HLG) em fullscreen pede
-- HDR na saída; desktop e conteúdo SDR continuam em SDR (srgb). Usado pelo
-- mpv/Jellyfin MPV Shim p/ passthrough HDR na TV sem trocar o modo do desktop.
hl.config({ render = { cm_auto_hdr = 1 } })

-- TV (LG WebOS) profile ------------------------------------------------------
-- The TV is identified by its EDID description, not by the HDMI connector.
local function is_tv_monitor(monitor)
  return monitor ~= nil and (monitor.description or ""):find("LG TV", 1, true) ~= nil
end

-- Every reload (theme, bar background, ...) reads this file again, so it has to
-- know which output rn-pad-tv left on, or the picture jumps back to the monitor.
-- The choice lives in the runtime dir: a new boot starts on the monitor. It only
-- counts while the TV is connected, so there is always one output on.
local function tv_in_use()
  local dir = os.getenv("XDG_RUNTIME_DIR")
  local file = dir and io.open(dir .. "/rn-pad-tv.display", "r")
  if not file then return false end
  local choice = file:read("l")
  file:close()
  if choice ~= "tv" then return false end
  for _, monitor in ipairs(hl.get_monitors()) do
    if is_tv_monitor(monitor) then return true end
  end
  return false
end
local use_tv = tv_in_use()

-- Default scale for the TV when the display panel has no saved choice.
-- A choice saved in the panel still wins, as that is applied after this file.
-- Desktop is SDR on every output (srgb transfer, no HDR metadata). The TV
-- keeps 10-bit color depth for smoother gradients, just without HDR.
-- HDR is requested per-surface: render.cm_auto_hdr = 1 below turns on HDR
-- automatically for fullscreen HDR content (mpv/Jellyfin MPV Shim, jogos
-- com HDR).
hl.monitor({
  output = "desc:LG Electronics LG TV SSCR2 0x01010101",
  mode = "3840x2160@120",
  position = "auto",
  scale = 3,
  disabled = not use_tv,
  bitdepth = 10,
  cm = "srgb",
})

-- Desktop monitor (AOC Q27G4ZDR): same idea — 10-bit color depth, SDR
-- transfer; VRR só em fullscreen de jogo (no_vrr p/ vídeo/navegador em apps.lua).
hl.monitor({
  output = "DP-1",
  mode = "2560x1440@240",
  position = "auto",
  scale = 1.6,
  disabled = use_tv,
  bitdepth = 10,
  cm = "srgb",
})

-- TV workspaces: no window gaps or borders, so a window fills the screen.
local tv_workspace_rules = {}

local function apply_tv_workspace_rules()
  if not o.workspaces or not o.workspaces.workspace_id then return end
  for _, monitor in ipairs(hl.get_monitors()) do
    if is_tv_monitor(monitor) then
      for slot = 1, o.workspaces.slots do
        local id = o.workspaces.workspace_id(monitor, slot)
        if id and not tv_workspace_rules[id] then
          tv_workspace_rules[id] = hl.workspace_rule({
            workspace = tostring(id),
            gaps_in = 0,
            gaps_out = 0,
            border_size = 0,
          })
        end
      end
    end
  end
end

apply_tv_workspace_rules()

for _, event in ipairs({
  "hyprland.start",
  "config.reloaded",
  "monitor.added",
}) do
  hl.on(event, function()
    apply_tv_workspace_rules()
  end)
end
