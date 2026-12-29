# RN-pad, TV/display e descanso

## Daemon
- Repo público `rmnicola/rn-pad`; daemon **passivo com a ponte de rumble
  desligada** (não graba o evdev — o jogo recebe o controle direto). Com
  `controller.rumble_bridge=true` (perfil DInput) ele graba e repassa
  (abaixo). M1–M4, chords e OSK só existem como evdev nesse modo.
- Serviço: `rn-pad.service` (usuário), binário `~/.local/bin/rn-pad`
  (step `apps` instala release latest com sha256), log em
  `~/.local/state/rn-pad/daemon.log`, config em `~/.config/rn-pad/config.json`
  (linkado do Dotfiles).
- **Fallback 8BitDo em máquina nova exige a próxima release:** a step `apps`
  baixa o asset da release latest do GitHub; um build local é preservado
  quando `rn-pad --version` >= tag, mas o fallback (Vader→8BitDo, remap,
  perfil por dispositivo, precedência de chords) só chega a um setup novo
  depois de publicar a release nova — decisão explícita do usuário; nunca
  criar tag/release automática.
- **Release/tag só sob mando explícito do usuário** — nunca automático por
  commit/fix.

## Chords e botões (config versionada é a fonte)
- `toggle_game` **M1+R3** (manual; no Kodi em passthrough, religa os
  atalhos até o foco sair — ver abaixo).
- `tv_switch` **M3+R3** → display TV↔monitor.
- `tv_power` **M2+L3** → `rn-pad-tv power` (liga/desliga conforme o estado).
- `rest` **M4+L3** → `rn-pad-rest` (descanso manual; ignora Stay Awake).
- `enter_key` **RB+A** → Enter (wtype). `A` sozinho = **Espaço** no desktop.
- Pickers: temas **M1+◀/▶**, wallpapers **M3+◀/▶** (summon do shell).
- Ditado: **LB+A** (`chords.hold.dictation`). Segredos: **LB+RB+R3**
  (Bitwarden, step manual própria).
- O daemon depende do pacote `steam-devices` (`/dev/uinput`), instalado
  pela step `apps`.
- LB/RB com `on_release` (só disparam no key-up, sem repeat; chord completo
  cancela o pendente). Ajuste de rumble: **M3+M4 + stick ↑/↓** (passos de
  20%, não persiste — volta ao `rumble_scale` no restart).
- OSK (L3): A=seleciona, Y=Espaço, X=Backspace, RT=Enter+fecha,
  LB segurado=símbolos, RB=caps, LT segurado=shift, d-pad navega;
  supressão do RT tardio após confirmar.

## Rumble em DInput
- O kernel expõe `ff: 0` em DInput; o daemon faz a ponte: gamepad virtual
  uinput idêntico (VID:PID, FF_RUMBLE) com grab no físico e repasse
  (report `0x0F` a cada 15 ms). Flag `controller.rumble_bridge` só no perfil
  dinput; `controller.rumble_scale` (0–100, padrão 100 = teto do protocolo,
  sem rebaixamento global por decisão do usuário).

## TV e display (`rn-pad-tv`, fora do daemon)
- Script externo `config/local/bin/rn-pad-tv`: WOL + SSAP (porta 3000),
  host `sua-tv.local` (o real só na máquina), client-key em
  `~/.local/state/rn-pad/`.
- Modos moram no Hyprland (`config/hypr/monitors.lua`): TV
  `3840x2160@120` scale 3 10-bit SDR, ligada/desligada pelo flag dinâmico
  `use_tv` (lido de `$XDG_RUNTIME_DIR/rn-pad-tv.display`); monitor
  `2560x1440@240` scale 1.6 (o simétrico). Desktop SDR em ambas; **HDR só
  no gamescope da TV**. VRR: `misc.vrr = 2` global com `no_vrr` pra vídeo,
  navegadores, Kodi/mpv/vlc (apps.lua) — VRR efetivo só em fullscreen de jogo.
- Workspaces por blocos de 10 (monitor 1–10, TV 11–20); o daemon cicla só
  os primeiros 5 de cada bloco. Migração preserva slot; destino nunca é
  renumerado (incoming pega slot livre ou primeiro livre; sem ids temporários
  pra workspace ocupada).
- Toggle inteligente: com EDID presente em standby, a TV recebe a imagem
  primeiro (roteia, manda WOL, não espera rede); SSAP mudo ≠ painel apagado
  (Wi-Fi pode estar fora) — sem rollback: chord de novo volta pro monitor.
- Notificação **“Ligando TV”/“Desligando TV”** a cada transição real de energia.
- **TV nova/reinstalação (valores só na máquina, nunca commitados):** o seed
  versionado (`config/rn-pad-tv/config.json`, placeholders) é copiado pela
  step `links` para `~/.config/rn-pad-tv/config.json` só se ausente; edições
  locais são preservadas. A cada instalação: resolver o hostname mDNS
  real dela, tirar o MAC da tabela de vizinhos/ARP após um ping **na
  interface em uso** (Wi-Fi e ethernet têm MACs diferentes — o config
  guarda só um; trocou a interface, troca o MAC), gravar hostname/MAC/
  broadcast no config local e fazer o handshake com `rn-pad-tv pair`
  (aceitar o popup na TV; client-key fica em `~/.local/state/rn-pad/`).
  O setup pode assistir descoberta/pair, mas IP, MAC e chave são estado
  local por máquina. C1/webOS 6: WoL por pacote exige *TV On With Mobile
  → Turn on via Wi-Fi* ligado e *Quick Start+* **desligado**; EDID/HDMI na
  lista ≠ painel ligado — provar wake por ping/SSAP pós-boot.
- Áudio default do sistema fica sempre no analógico (decisão); os scripts
  só herdam/preservam isso: `rn-pad-steam` herda o sink padrão via
  `PULSE_SINK` (não força o analógico) e `rn-pad-steam-audio` silencia a UI
  do Steam quando a janela está em outra workspace, desfazendo apenas os
  mutes que ele próprio aplicou. Steam abre via `rn-pad-steam` (Big Picture/gamescope).

## Passthrough no Kodi
- Com a classe `kodi` em foco, os atalhos de desktop desligam (exceto
  `tv_switch`/`tv_power`); no mpv ou outra janela, voltam. M1+R3 no Kodi
  religa os atalhos até o foco sair. Exige binário pós-`619d0ec`.

## Descanso (tela preta OLED)
- Manual pelo chord M4+L3 (ignora Stay Awake) ou automático pelo clone
  `rn.idle`, que lança `rn-pad-rest` no `idle.screensaver` do
  `shell.json` (180s, `lock: 0`). Stay Awake ligado suprime só o automático.
- Superfície: começa no wallpaper **atual** e cicla pelos do tema a cada
  120s (crossfade), incluindo os pessoais do usuário, com pan/zoom lentos
  de períodos distintos — nenhum pixel parado (anti burn-in). Opacidade
  até 0.35 com teto de brilho médio de 6% na tela (imagens claras são
  reduzidas via `magick`; vídeo usa o primeiro quadro via `ffmpeg`; cache
  do preparo em `~/.cache/rn-pad-rest`). Não tingir as cores. Cursor com
  `BlankCursor` sobre a superfície.
- Wake: o script lê **todos os `/dev/input/event*` legíveis no lançamento**
  (na prática o gamepad via ACL de sessão; teclado/mouse quando legíveis):
  key-press, movimento relativo e eixo além do deadband; releases/repeats
  ignorados (o próprio chord não acorda). Pelo idle, teclado/mouse acordam
  também pelo serviço `rn.idle`; aberto pelo chord, o gamepad é o
  garantido. Caveat: uso só de gamepad não reseta o timer Wayland do idle —
  ao entrar o rest, o próximo input do controle acorda na hora.
