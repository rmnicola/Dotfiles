-- Change the default Omarchy look'n'feel.

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
-- hl.config({
--   general = {
--     -- No gaps between windows or borders.
--     gaps_in = 0,
--     gaps_out = 0,
--     border_size = 0,
--
--     -- Change to niri-like side-scrolling layout.
--     layout = "scrolling",
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
-- hl.config({
--   decoration = {
--     -- Use round window corners.
--     rounding = 8,
--
--     -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
--     dim_inactive = true,
--     dim_strength = 0.15,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
-- hl.config({
--   scrolling = {
--     -- See only one column per screen instead of two.
--     column_width = 0.97,
--   },
-- })

-- RN-pad on-screen keyboard: liquid-glass surface. Hyprland blurs what is
-- behind the see-through layer while the QML draws translucent keys.
require("default.hypr.glass")()
hl.layer_rule({
  match = { namespace = "^rn-pad-osk$" },
  blur = true,
  ignore_alpha = 0.2,
  no_anim = true,
  animation = "none",
})

-- Browsers stay opaque; the glassy toggle's window fade applies to the rest.
local function browser_opaque()
  o.window("^(google-chrome|firefox|org\\.mozilla\\.firefox)$", { opacity = "1.0 1.0" })
end
for _, event in ipairs({ "hyprland.start", "config.reloaded" }) do
  hl.on(event, browser_opaque)
end
