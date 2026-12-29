-- Personal window rules.

-- Omarchy already keeps idle inhibited for fullscreen windows tagged "game".
-- Steam Big Picture and the games it launches run inside this gamescope
-- fullscreen window, which does not carry the game tag: keep the native idle
-- screensaver from interrupting them.
o.window("gamescope", { idle_inhibit = "fullscreen" })

-- VRR só em jogo fullscreen. Com misc.vrr = 2 (monitors.lua) o Hyprland liga
-- o VRR para qualquer fullscreen -- inclusive vídeo, que pisca no OLED.
-- Não há regra positiva "ligar VRR": o misc.vrr é a porta e o no_vrr fecha
-- a porta para quem não é jogo. Lista de jogos não funciona (o Steam lança
-- o exe dentro do gamescope; o Hyprland só vê a janela gamescope), então a
-- lista é a inversa: os apps de vídeo/navegador, poucos e estáveis.
-- Todo fullscreen que sobrar (gamescope, Proton, jogo nativo/Hydra) mantém VRR.
o.window({ content = "video" }, { no_vrr = true })
o.window({ tag = "chromium-based-browser" }, { no_vrr = true })
o.window({ tag = "firefox-based-browser" }, { no_vrr = true })
-- Kodi's window class is "Kodi" (capital K), so the pattern needs [Kk]odi*.
o.window("([Kk]odi.*|mpv|vlc)", { no_vrr = true })
-- Big Picture do Steam: mesma janela gamescope, título "Steam". A UI varia
-- de FPS e pisca no OLED com VRR; ao lançar o jogo o título vira o do jogo
-- e o VRR volta sozinho.
o.window({ class = "^gamescope$", title = "^Steam( Big Picture)?$" }, { no_vrr = true })
