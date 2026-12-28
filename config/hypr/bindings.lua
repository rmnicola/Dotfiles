-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable only the preinstalled app/webapp bindings, set this in the same
-- place in ~/.config/hypr/hyprland.lua:
--   omarchy_preinstalled_bindings = false

-- Add a new binding. xdg-terminal-exec opens the default terminal.
-- o.bind("SUPER + SHIFT + R", "SSH", "xdg-terminal-exec -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Captura sem Print Screen (teclado 61%): PRINT -> SUPER+P, resto em SUPER+ALT+letra
hl.unbind("PRINT")
o.bind("SUPER + P", "Screenshot", "omarchy-capture-screenshot")
hl.unbind("ALT + PRINT")
o.bind("SUPER + ALT + R", "Screenrecording", "omarchy-capture-screenrecording --stop-recording || omarchy-menu toggle trigger.capture.screenrecord")
hl.unbind("SUPER + CTRL + PRINT")
o.bind("SUPER + ALT + T", "Extract text (OCR) from screenshot", "omarchy-capture-text")
hl.unbind("SUPER + PRINT")
o.bind("SUPER + ALT + C", "Color picker", "pkill hyprpicker || hyprpicker -a")

-- Chat (Rust nativos, ver modulo apps do setup)
hl.unbind("SUPER + SHIFT + Y") -- webapp stock do YouTube: removido (bloatware, ver apps.md)
o.bind("SUPER + SHIFT + Y", "Discord (Yapfast)", { launch = "yapfast", focus = "^io\\.github\\.yapfast\\.Yapfast$" })
o.bind("SUPER + SHIFT + Z", "WhatsApp (ZapFast)", { launch = "zapfast", focus = "^zapfast$" })

-- Todoist (OmaTasks): Quick Add em SUPER+SHIFT+T, registrado pelo plugin;
-- o bind do Activity (btop) sai daí de vez — btop segue pelo menu/launcher.
hl.unbind("SUPER + SHIFT + T")

-- Gravity sem gamepad: ALT+clique direito abre no cursor em qualquer
-- janela (o bind consome o clique, nada chega à janela — igual ao
-- Super+direito de resize); já aberto, o mesmo gesto fecha.
o.bind("ALT + mouse:273", "Gravity", "omarchy-shell gravity toggle", { mouse = true })

-- Alternar tela monitor <-> TV (D de display; o rn-pad-tv decide o lado).
o.bind("SUPER + SHIFT + D", "Alternar tela (monitor/TV)", "rn-pad-tv toggle")
