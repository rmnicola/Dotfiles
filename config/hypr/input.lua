-- Personal keyboard input, ported from the old Hyprland config
-- (Dotfiles-main hypr/input.conf). Loaded after Omarchy's defaults via
-- require("hypr.input") in hypr/hyprland.lua.
--
-- kb_variant = "intl" is load-bearing for config/keyd/default.conf: the
-- keyd space_layer accent macros (e.g. ~a, ^e, `a) rely on us-intl dead
-- keys to compose ã/ê/à. With the plain "us" variant they would type the
-- accent and the letter separately. kb_options = "compose:paus" restores
-- the old Compose key (Pause) instead of Omarchy's shift-caps compose,
-- which keyd intercepts as CapsLock tap/hold anyway.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input

hl.config({
  input = {
    kb_layout = "us",
    kb_variant = "intl",
    kb_options = "compose:paus",

    -- Change speed of keyboard repeat.
    repeat_rate = 50,
    repeat_delay = 350,

    -- Start with numlock on by default.
    numlock_by_default = true,
  },
})
