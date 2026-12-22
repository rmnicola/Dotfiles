-- Personal window rules.

-- Omarchy already keeps idle inhibited for fullscreen windows tagged "game".
-- Steam Big Picture and the games it launches run inside this gamescope
-- fullscreen window, which does not carry the game tag: keep the native idle
-- screensaver from interrupting them.
o.window("gamescope", { idle_inhibit = "fullscreen" })
