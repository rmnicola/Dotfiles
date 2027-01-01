-- Personal window rules.

-- Omarchy já inibe idle em fullscreen de janelas com tag "game" e na janela
-- do Steam (steam.lua); jogos diretos fora do Steam (PengVIn/GTA, Longshot/
-- Zelda) não ganham a tag automaticamente — mesma inibição por classe.
o.window({ class = "^(pengvin-title|dev\\.magicbean\\.Longshot)$" }, { idle_inhibit = "fullscreen" })

-- VRR só em jogo fullscreen. Com misc.vrr = 2 (monitors.lua) o Hyprland liga
-- o VRR para qualquer fullscreen -- inclusive vídeo, que pisca no OLED.
-- Não há regra positiva "ligar VRR": o misc.vrr é a porta e o no_vrr fecha
-- a porta para quem não é jogo. A lista é a inversa: os apps de vídeo/
-- navegador, poucos e estáveis.
-- Todo fullscreen que sobrar (jogo Steam/Proton, jogo nativo/Hydra) mantém VRR.
o.window({ content = "video" }, { no_vrr = true, idle_inhibit = "fullscreen" })
o.window({ tag = "chromium-based-browser" }, { no_vrr = true })
o.window({ tag = "firefox-based-browser" }, { no_vrr = true })
o.window("(mpv|vlc|com\\.github\\.iwalton3\\.jellyfin-mpv-shim)", { no_vrr = true, idle_inhibit = "fullscreen" })
