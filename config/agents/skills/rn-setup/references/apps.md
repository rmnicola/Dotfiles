# Aplicativos

Manifesto de apps fica na step `apps` do rn-setup (`Packages`); versões dos
apps/binários das steps sempre **latest**. Plugins de shell vendorados
ficam **pinados** até atualização explícita e revisada. Método nativo
primeiro (Omarchy/`pacman`/AUR/bundle oficial); bundle só quando não há
pacote mantido (Quill).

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
  `shinycake/quill`); a step `apps` instala e atualiza pro release latest
  (com sha256) e reaplica `omarchy-themed-icons` depois (o install.sh
  recopia os ícones originais). O app também se auto-atualiza pela GUI.
- AUR `quill-telegram-bin` existe, mas o pacote está abandonado/defasado
  (mantenedor único, sem update desde a criação); não usar.
- Segue o tema do Omarchy nativamente (`follow_omarchy`); não criar hook de
  cores. Depois de reinstalar, rodar `omarchy-themed-icons` (o install.sh
  recopia o ícone original).

## Firefox
- Tema **System auto** (`default-theme@mozilla.org` via `user.js` do perfil):
  segue o light/dark do GNOME que o Omarchy troca a cada tema.
- Perfil/cache XDG pinados por `MOZ_LEGACY_PROFILES=0` (`config/uwsm/env.d/20-user`).
- Manter System auto: as tentativas de tema por paleta (userChrome.css e
  .xpi não-assinado) não se mostraram reproduzíveis no FF 162 — não retomar
  sem novo teste.

## Outros
- **SuperWhisper:** backend de ditado do Omarchy (push-to-talk Right Alt via
  Omarchy; depende do layout intl — ver hw-desktop/keyd). Segue o microfone
  padrão do sistema; quando o FreeClip (HFP) falha, grava pela interface USB.
- **Jellyfin / MPV Shim:** `jellyfin-mpv-shim` (`extra`), cliente leve de
  Jellyfin com mpv embutido (UI desenhada no mpv; `gpu-next`/Vulkan p/ HDR).
  Config em `~/.config/jellyfin-mpv-shim/` (`mpv.conf` com as mesmas linhas
  do `~/.config/mpv/mpv.conf`; `conf.json` com `fullscreen: true`, sem
  transcode, sem gamepad). Login manual na UI (hostname, não IP; tokens
  nunca versionam). Servidor Jellyfin no homelab via Docker
  (`lscr.io/linuxserver/jellyfin`, host 8097→8096, BaseUrl `/jellyfin`;
  conectar pelo hostname mDNS, URL `http://<hostname>:8097/jellyfin` —
  sem porta o shim assume 8096). Emby removido do compose/Caddy em
  2027-01-01, config antiga preservada no volume do servidor. Progresso
  do Emby importado por caminho de arquivo (641 assistidos + 3 em
  andamento). HDR na TV validado pelo usuário em 2027-01-01 com
  `render.cm_auto_hdr = 1` + `mpv.conf` `gpu-next`. Também instalar
  `mpv-shim-default-shaders` (extra) p/ o profile manager. HDR forçado
  contextual (F8 via `config/mpv/input.conf` -> `scripts/hdr_force.lua`):
  ON = SDR→HDR (PQ/BT.2020, inverse tone map, target-peak 800) ou HDR→SDR
  (sRGB/BT.709); OFF volta a `source`; reseta no próximo arquivo. Também
  pelo chord **LB+L3** do rn-pad (envia F8 ao player). Substituiu o Kodi +
  EmbyNextGen (removidos em 2027-01-01).
- **Hydra Launcher:** manual, fora da step `apps`; instalar com
  `omarchy pkg aur add hydra-launcher-bin`. Downloads em `~/Games`, nunca
  `~/Downloads` (quebrava o game drive do UMU-Proton); `/Games` na raiz
  pertence ao usuário pro default `Z:\Games\` dos instaladores FitGirl;
  fallback versionado `instalar-repack` força `C:\Games\<nome>` no
  prefixo. EA FC 27 exige GE-Proton11-19 no registro do jogo.
- **qBittorrent:** permanente (`extra`), instalado pela step `apps`.
- **Steam/gaming:** manual, fora do setup (pacotes, drive, formatação).
  Steam normal, sem gamescope/Big Picture; o override de `steam.desktop`
  foi removido (usa o do sistema). HDR automático global em
  `monitors.lua` (jogos com HDR). gamescope fora do fluxo.
- **Ícones tematizados:** gerador `omarchy-themed-icons` (hook 98) recolore
  ícones de apps a partir da paleta; backups `.orig`; monocromáticos são
  remapeados preservando a polaridade, arte/símbolos são pulados. Ocultar
  apps do launcher: ver desktop-ui.md.
- **Webapps stock = bloatware até decisão contrária:** os binds
  `SUPER+SHIFT+*` de webapp do Omarchy (regions/global.lua) existem mesmo
  sem o webapp instalado. Princípio: remover do `bindings.lua` via
  `hl.unbind` os que não forem usados — já feito: YouTube. Pendentes de
  decisão por app: ChatGPT (A), Grok, Calendar/Email do HEY (C/E),
  WhatsApp web (conflita com ZapFast nativo), Google Messages, Google
  Photos (P), Google Maps (S), X e X Post. Não remover bind de webapp
  instalado sem confirmar uso.

## Plugins de shell versionados como vendor
- **Plume** (`io.github.qempexe.plume`, v1.1.3 pinado): widget na **tray**
  (sem botão permanente na bar — decisão do usuário); painel só sob demanda
  (`omarchy-shell shell toggle io.github.qempexe.plume` no terminal).
  Settings em `~/.local/state/omarchy-plume/`; seed aprovado em
  `config/omarchy-plume/` — a step `links` do rn-setup copia
  `settings.json`/`looks.json` pra state dir **só se ausentes**
  (seed-if-absent, portado do módulo Bash aposentado); settings/looks
  editados ao vivo pelo Plume são preservados, nunca restaurados.
- **Todoist/OmaTasks** (`crmne.todoist`, v1.6.0 pinado, upstream
  `crmne/omatasks`): vendor sem `screenshots/`/preview/dev; widget na seção
  `right` e preferências (`views.json`: atalho `SUPER + SHIFT + T`, ícone na
  bar) semeadas em `config/omarchy-todoist/views.json` pela step `links`
  (seed-if-absent; o plugin escreve no live). Token fica só em
  `~/.config/omarchy-todoist/token` (0600, digitado na UI; nunca versionar).
- **System Updates** (`dizziee.system-updates`, v1.5.0 pinado): widget
  `hoverReveal` na centerEnd logo abaixo do relógio (substitui o stock).
  Patch local: comandos de update com `--noconfirm`/`-y` (só a senha do
  sudo) e terminal flutuante centrado igual ao updater do Omarchy.
  Atenção: o botão Arch roda `pacman -Syu` direto (pula o pipeline do
  `omarchy update`).

## RN-pad
Ver `rn-pad.md` (release só sob mando explícito do usuário).
