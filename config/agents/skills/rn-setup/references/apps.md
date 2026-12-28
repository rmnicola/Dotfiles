# Aplicativos

Manifesto de apps fica na step `apps` do rn-setup; versões sempre **latest**.
Método nativo primeiro (Omarchy/`pacman`/AUR); bundle oficial só quando não
há pacote mantido (Quill).

## Chat (AUR -bin)
- **ZapFast** (`zapfast-bin`, mantido pelo autor upstream `crmne`):
  WhatsApp em Rust. Tema `system` (segue o Omarchy sozinho); hook
  `99-rn-pad-chat-theme` força `notifications: false` +
  `notification_content: false`. Sons desligados direto no settings
  (`message_sound`/`mention_sound: none` — token válido é `none`;
  `off` derruba o arquivo pro default — `group_sounds: false`).
- **YapFast** (`yapfast-bin`, mantido por terceiro `land_lmao`, 0 votos):
  Discord em Rust, **provisório**. Tema custom `Omarchy` gerado pelo hook
  99 (contraste ≥4.5:1, `yapfast theme check` verde); o hook reinicia o app
  se estiver aberto (ele não relê o layout). Notificações pela UI dele.
  **AVISO (check a cada setup):** se o Discord oficial em Rust (Phoenix)
  liberou sem Nitro, trocar o `yapfast-bin` por ele e abandonar o YapFast.
- Atalhos: `Super+Shift+D` = Discord, `Super+Shift+Z` = ZapFast
  (`config/hypr/bindings.lua`).
- Nunca copiar binário manual pra `~/.local/bin` por cima dos pacotes AUR
  (sombreia `/usr/bin`).

## Quill (Telegram)
- Bundle oficial em `~/.local/opt/quill` (install.sh do release
  `shinycake/quill`), **só instala se ausente** — atualiza pela própria GUI.
- AUR `quill-telegram-bin` existe mas está abandonado/defasado; não usar.
- Segue o tema do Omarchy nativamente (`follow_omarchy`); não criar hook de
  cores. Depois de reinstalar, rodar `omarchy-themed-icons` (o install.sh
  recopia o ícone original).

## Firefox
- Tema **System auto** (`default-theme@mozilla.org` via `user.js` do perfil):
  segue o light/dark do GNOME que o Omarchy troca a cada tema.
- Perfil/cache XDG pinados por `MOZ_LEGACY_PROFILES=0` (`config/uwsm/env.d/20-user`).
- Cores de paleta por tema **não** são possíveis no FF release (testado:
  userchrome.css não carrega no 162; tema .xpi não-assinado é removido).

## Outros
- **SuperWhisper:** backend de ditado do Omarchy (push-to-talk Right Alt via
  Omarchy; depende do layout intl — ver hw-desktop/keyd).
- **Kodi/Emby:** `kodi-gles` + `kodi-addon-peripheral-joystick`; mapa do
  Vader em `config/kodi/userdata/` (links); login do Emby é manual na UI
  (`servers_*.json` com token nunca versiona); passthrough HDR na TV ainda
  não testado.
- **Hydra Launcher:** AUR (`hydra-launcher-bin`); downloads em `~/Games`
  (nunca `~/Downloads`); EA FC 27 exige GE-Proton11-19 no registro do jogo.
- **qBittorrent:** permanente (`extra`); reproduzir com
  `omarchy pkg add qbittorrent` enquanto a step não o incluir.
- **Steam/gaming:** manual, fora do setup (pacotes, drive, formatação).
  O override `config/applications/steam.desktop` (gamescope -f
  `-gamepadui`) continua versionado como launch config.
- **Ícones tematizados:** gerador `omarchy-themed-icons` (hook 98) recolori
  ícones de apps a partir da paleta; backups `.orig`; arte, símbolos e
  monocromáticos são pulados. Ocultar apps do launcher: ver desktop-ui.md.

## Plugins de shell versionados como vendor
- **Plume** (`io.github.qempexe.plume`, v1.1.3 pinado): widget na **tray**
  (sem botão permanente na bar — decisão do usuário); painel só sob demanda
  (`omarchy-shell shell toggle io.github.qempexe.plume` no terminal).
  Settings em `~/.local/state/omarchy-plume/`; seed aprovado em
  `config/omarchy-plume/` (semear só se ausente).
- **System Updates** (`dizziee.system-updates`, v1.5.0 pinado): widget
  `hoverReveal` na centerEnd logo abaixo do relógio (substitui o stock).
  Patch local: comandos de update com `--noconfirm`/`-y` (só a senha do
  sudo) e terminal flutuante centrado igual ao updater do Omarchy.
  Atenção: o botão Arch roda `pacman -Syu` direto (pula o pipeline do
  `omarchy update`).

## RN-pad
Ver `rn-pad.md` (release só sob mando explícito do usuário).
