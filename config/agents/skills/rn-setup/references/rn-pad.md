# RN-pad, TV/display e descanso

## Daemon
- Repo público `rmnicola/rn-pad`; daemon **passivo** (não graba o evdev —
  o jogo recebe o controle direto). Perfil **DInput**: M1–M4, chords e OSK
  só existem como evdev nesse modo (XInput quebraria tudo).
- Serviço: `rn-pad.service` (usuário), binário `~/.local/bin/rn-pad`
  (step `apps` instala release latest com sha256), log em
  `~/.local/state/rn-pad/daemon.log`, config em `~/.config/rn-pad/config.json`
  (linkado do Dotfiles).
- **Release/tag só sob mando explícito do usuário** — nunca automático por
  commit/fix.

## Chords e botões (config versionada é a fonte)
- `toggle_game` **M1+R3** (manual, único jeito de entrar/sair do modo jogo).
- `tv_switch` **M3+R3** → display TV↔monitor.
- `tv_power` **M2+L3** → `rn-pad-tv power` (liga/desliga conforme o estado).
- `rest` **M4+L3** → `rn-pad-rest` (descanso manual; ignora Stay Awake).
- `enter_key` **RB+A** → Enter (wtype). `A` sozinho = **Espaço** no desktop.
- Pickers: temas **M1+◀/▶**, wallpapers **M3+◀/▶** (summon do shell).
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
  `3840x2160@120` scale 3 10-bit SDR com `disabled=true` nominal; monitor
  `2560x1440@240` scale 1.6. Desktop SDR em ambas; **HDR só no gamescope
  da TV**; VRR via `--adaptive-sync` nas duas saídas.
- Workspaces por blocos de 10 (monitor 1–10, TV 11–20); o daemon cicla só
  os primeiros 5 de cada bloco. Migração preserva slot; destino nunca é
  renumerado (incoming pega slot livre ou primeiro livre; sem ids temporários
  pra workspace ocupada).
- Toggle inteligente: TV trará imagem primeiro quando já está em standby
  com EDID (roteia, manda WOL, não espera rede); SSAP mudo ≠ painel apagado
  (Wi-Fi pode estar fora) — sem rollback: chord de novo volta pro monitor.
- Notificação **“Ligando TV”/“Desligando TV”** a cada transição real de energia.
- Áudio default do sistema fica sempre no analógico; `rn-pad-steam-audio`
  avisa se sair disso. Steam abre via `rn-pad-steam` (Big Picture/gamescope).

## Descanso (tela preta OLED)
- Manual pelo chord M4+L3 (ignora Stay Awake) ou automático pelo clone
  `rnicola.idle`, que lança `rn-pad-rest` no `idle.screensaver` do
  `shell.json` (180s, `lock: 0`). Stay Awake ligado suprime só o automático.
- Superfície: wallpaper **atual** do tema (resolvido a cada lançamento de
  `~/.local/state/omarchy/current/background`) em fade fantasma
  (opacidade 0.35), com pan/zoom lentos de períodos distintos — nenhum
  pixel parado (anti burn-in). Cursor com `BlankCursor` sobre a superfície.
- Wake por evdev de qualquer device legível (teclado, mouse, **gamepad**
  incl. stick): key-press, movimento relativo e eixo além do deadband;
  releases/repeats ignorados (o próprio chord não acorda). Caveat: uso só
  de gamepad não reseta o timer Wayland do idle — ao entrar o rest, o
  próximo input do controle acorda na hora.
