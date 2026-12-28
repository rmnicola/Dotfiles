---
name: rn-setup
description: >
  Configuração e setup pessoal do Rodrigo em máquinas Omarchy (desktop e
  laptop). Use sempre que a conversa envolver "minha configuração", "meu
  setup", dotfiles, repositório Dotfiles, scripts de pós-instalação, pacotes
  que sempre uso, configuração de terminal/shell (Zsh, Starship, terminais),
  Neovim, OpenCode, overrides do Hyprland/Omarchy, decisões sobre o que portar
  da configuração antiga, branches main/desktop/laptop, ou como transformar uma
  mudança testada em algo reproduzível.
---

# rn-setup — configuração pessoal no Omarchy

## Contexto

- Máquinas: **desktop** (máquina atual) e **laptop** (futura). Configurações
  muito parecidas, com diferenças específicas por máquina.
- Base: **Omarchy 4.6.1** (Hyprland em Lua, shell Quickshell via
  `~/.config/omarchy/shell.json`, menu extensível, agentes pré-instalados).
- Objetivo: um setup pós-instalação do Omarchy rápido, reproduzível e
  XDG-first, com um único repositório de dotfiles e scripts.

## Regras de trabalho (importantes)

1. **Testar primeiro, depois tornar reproduzível.** Toda mudança é testada na
   máquina; quando funciona, é incorporada ao repositório como configuração
   versionada, entrada em `links.manifest`, módulo de setup e/ou teste. Nunca
   deixar alteração manual solta.
2. **Nada de senha surpresa.** Nunca rodar `sudo`, `pkexec` ou qualquer coisa
   que abra pedido de senha/diálogo sem explicar antes exatamente o comando e
   o motivo e ter autorização explícita do usuário. Quando possível, mostrar
   o comando para o usuário rodar no terminal dele. O helper `run_root` do
   setup só usa `pkexec` se `OMARCHY_SETUP_ALLOW_PKEXEC=1` estiver definido
   após autorização explícita; sem terminal e sem isso, ele falha com
   mensagem explicando o comando que precisa de root.
3. Trabalhar na branch da máquina (`desktop` agora; `laptop` depois). Não
   pushar mudanças experimentais direto na `main`.
4. Manter commits/arquivos específicos da máquina separados da base comum,
   para facilitar a promoção da base para `main` depois.
5. Segredos e estado de runtime nunca vão para o repositório.

## Repositório e branches

- Repositório canônico único: `rmnicola/Dotfiles`, clonado em
  `~/Documents/Dotfiles`.
- Branch atual de trabalho: `desktop`.
- `main` continua com a configuração antiga como referência até estabilizar;
  há um worktree da `main` em `~/Documents/Dotfiles-main` para consulta.
- Quando estabilizar: a base comum vai para `main`; `desktop` fica com os
  overrides do desktop; `laptop` nasce de `main` para os overrides do laptop.
- Configs antigas para portar/consultar estão na `main` / worktree
  `~/Documents/Dotfiles-main` (Hypr antigo em `.conf`, Alacritty, Ghostty,
  Starship, Nvim, Zsh antigo, scripts antigos etc.).

## Estrutura do repositório

```text
config/             # overrides do usuário, linkados para ~/.config (ou outro XDG)
  zsh/              # config Zsh atual
  uwsm/env.d/20-user# ambiente compartilhado entre sessão UWSM e Zsh
  agents/           # AGENTS.md global e skills pessoais (ex.: esta skill)
setup/              # helpers e módulos do instalador
tests/              # testes automatizados do setup
links.manifest      # mapeamento explícito config/<origem> -> $HOME/<destino>
xdg-exceptions.txt  # entradas ocultas permitidas diretamente em $HOME
```

## Ideia do setup pós-Omarchy

- Ordem de uso: primeiro o usuário configura o agente de IA; depois roda o
  script de setup pós-instalação do Omarchy.
- O setup deve ter **dois caminhos de execução**: rodado por um agente de IA
  (sem TTY, não interativo) ou rodado manualmente pelo usuário no terminal,
  dependendo de acesso à internet/agente. O mesmo entrypoint deve servir aos
  dois, com `--dry-run`, `--only`, idempotência e sem prompts desnecessários.
- **O `setup.sh` foi REMOVIDO em 2026-12-25 a pedido do usuário. Nunca recriar
  nem estender setup em Bash no Dotfiles.** Todo passo novo é uma step Go no
  `~/Documents/rn-setup` (`internal/steps/<id>`, registrada em `steps.go`).
  Menções a `./setup.sh` mais abaixo são histórico. Os módulos em `setup/`
  estão aposentados: o `hardware` virou step Go em 2026-12-25 (firmware
  RTL8761BU, regras udev, keyd; lê os arquivos do Dotfiles). Passo a passo de
  máquina nova: seção "New machine" do README do Dotfiles.
- Comandos próprios em `~/.local/bin` começam com `rn-` (ex.: `rn-aircon`,
  `rn-agenda-contas`); plugins do shell seguem `rnicola.<nome>`.
- O rn-pad depende do pacote `steam-devices` (acesso a `/dev/uinput`), que a
  step `apps` instala. Ditado no controle: `LB + A` (`chords.hold`).
- Cada coisa testada e aprovada vira um passo/módulo ou configuração no repo.
## Interfaces do setup

- O setup precisa ter **duas interfaces sobre o mesmo motor**:
  - **Humana:** TUI interativa no terminal — escolher etapas, ver status/progresso,
    logs, confirmações, dry-run e o que será alterado.
  - **Agentes:** CLI não interativa para o agente só mandar comandos, com
    subcomandos previsíveis, saída JSON/NDJSON, exit codes claros e sem prompts
    interativos (ex.: `setup list --json`, `setup plan --json`,
    `setup apply --only cleanup --json`, `setup verify --json`).
- Em modo agente nunca abrir TUI nem pedido de senha automaticamente; se uma
  etapa precisar de root, retornar erro estruturado indicando o comando exato
  ou pedir autorização explícita.
- Linguagem decidida: **Go** com **Bubble Tea + Lip Gloss + Bubbles/Huh**.
- Aplicação em repositório próprio: **`rmnicola/rn-setup`** (clone em
  `~/Documents/rn-setup`), separado do repo de configs `rmnicola/Dotfiles`.
  Ele terá GitHub Releases com binário estático + checksums; o bootstrap no
  Dotfiles terá uma etapa que baixa o binário do release, valida o checksum e
  executa. Go instalado na máquina via `omarchy install dev-env go`
  (`mise` → `go1.27.5`, shim em `~/.local/share/mise/shims/go`).
- O app é um binário único `rn-setup` com motor de etapas compartilhado:
  TUI humana (Bubble Tea) e CLI de agente (`list/plan/apply/verify/status`,
  `--json`/NDJSON, sem prompts). Primeira etapa a portar: `cleanup`.

- Ordem das etapas planejadas (atualizada em 2026-12-19):
  1. **Hardware / dispositivos (primeiro):** configurações que dependem do
     hardware e podem exigir reboots — TPM/LUKS para desbloquear o disco sem
     senha, Secure Boot, eventual persistência de LED RGB etc. O binário
     `rn-setup` deve checar o que já está feito e pular para a próxima etapa
     com segurança (retomável, idempotente).
  2. **Cleanup do Omarchy:** remover preinstalls/launchers/pacotes que o
     usuário não quer (decisões abaixo).
  3. **Instalação de aplicações/pacotes:** instalar o que o usuário quer usar
     via métodos nativos do Omarchy (`omarchy install ...`, `omarchy pkg add`,
     `omarchy pkg aur add`) e manter um **manifesto declarativo de apps** na
     etapa `apps` do `rn-setup`. Lista inicial decidida em 2026-12-19:
     **Firefox** (`omarchy install browser firefox`), **Starship**
     (`starship`, já vem na base), **OpenRGB** (`openrgb`),
     **qBittorrent** (`qbittorrent`, `extra` — cliente de torrent
     permanente, decidido e instalado/testado em 2026-12-20, v5.3.1-1),
     **Kodi (media center Emby)** (`kodi-gles`, `extra` — testado em
     2026-12-23 contra o Emby "Gatoflix" com o plugin EmbyNextGen e o mpv
     como player externo via `playercorefactory.xml` (`~/.kodi/userdata/`,
     versionado no Dotfiles) p/ HDR 10-bit com `gpu-next`; pacote no
     manifesto da step `apps` do rn-setup; o addon EmbyNextGen é encenado
     em `~/.kodi/addons/` a partir do repositório em `kodi.emby.tv` + tag
     12.x de `MediaBrowser/plugin.video.emby` (login do Emby é feito pelo
     usuário na UI do Kodi, nunca versionado); validado no monitor com
     tone-mapping — passthrough HDR na TV ainda não testado), **Hydra Launcher**
     (`hydra-launcher-bin`, AUR — versão Rust/GPUI 5.x "Neo", nativa, sem
     Electron; instalada/testada em 2026-12-23 via `makepkg` do AUR +
     `pacman -U` com pkexec autorizado; reproduzir numa máquina nova com
     `omarchy pkg aur add hydra-launcher-bin`; ícone entra automaticamente
     na regra do `omarchy-themed-icons`). Downloads do Hydra vão pra
     `~/Games` (default `downloadsPath` do Hydra; nunca `~/Downloads`, que
     quebrava o game drive do UMU-Proton) e `/Games` na raiz é do usuário
     (`sudo install -d -o $USER /Games`) pro default `Z:\Games\` dos
     instaladores FitGirl via Hydra não negar acesso; fallback versionado:
     `~/.local/bin/instalar-repack` (força `/DIR=C:\Games\<nome>` no prefixo);
     o EA FC 27 (`steam:4080220`, prefixo próprio do Hydra) só abre com
     GE-Proton11-19 (`protonPath` gravado no registro do jogo) — com
     UMU-Proton 11 ele morre em ~2 s em `CRYPT32.dll` antes da tela inicial.
     Fora do setup: **Steam/gaming** e drive de jogos (manual, ver
     Decisões), **Zsh** (não usado; bash fica), **ATK Control**
     (removido; WebHID no navegador resolve o mouse). Versões: sempre
     **latest** dos releases/pacotes no setup — nada fixado (2026-12-22).
     Mais apps serão decididos aos poucos (ex.: Discord nativo e
     cliente de WhatsApp depois).
  4. **Configurações de sistema:** configurar terminal/Zsh, Starship, Git
     (wrapper em torno de `omarchy setup git`), Steam/Gamescope, OpenCode,
     Neovim (básico por enquanto), hooks/Omarchy, overrides Hyprland em Lua
     etc., conforme forem decididos e testados.

## Regra ao instalar aplicações (follow-up obrigatório)

Sempre que o usuário pedir para instalar uma aplicação, pacote ou ferramenta:

1. Instalar pelo método nativo adequado (Omarchy/`pacman`/AUR/etc.).
2. **Fazer follow-up com o usuário** para validar se aquilo deve virar parte
   permanente do setup e qual é a forma reproduzível (instalador nativo do
   Omarchy, pacote Arch, AUR, configuração extra).
3. Registrar a decisão no manifesto da etapa `apps` do `rn-setup` (ou na skill,
   enquanto a etapa não existir no código), com idempotência, dry-run e verify.
4. Se o usuário disser que é algo pontual/temporário, registrar como fora do
   setup e não incluir no manifesto.
5. Nunca deixar uma instalação sem estar decidida/registrada: o estado da
   máquina não é a fonte da verdade; o manifesto do setup é.

## Cleanup do Omarchy (decisões de 2026-12-19)

### Remover

- Web apps/launchers em `~/.local/share/applications`: **Basecamp, ChatGPT,
  Discord, Google Contacts, Google Maps, Google Messages, Google Photos, HEY,
  Netflix, Spotify, WhatsApp, X, YouTube, Zoom**.
- Launcher **Game Vibes**.
- Pacotes: **`cliamp`**, **`libreoffice-fresh`**, **`flowtunes`**.
- O Discord pré-instalado é só web app; o cliente nativo desejado será
  instalado depois, na etapa de aplicações (não no cleanup).
- WhatsApp web sai; o cliente de WhatsApp escolhido pelo usuário será
  instalado depois.

### Manter (por enquanto)

- Todos os componentes da base do Omarchy (Hyprland, Quickshell, UWSM/OWE,
  etc.), wrappers de sistema, launchers de agentes, **Activity Monitor
  (`btop`)**, **Herdr**.
- Pacotes: **`aether`**, **`pinta`**, `obsidian`, `omacut`, `monologue`,
  `omacalc`, `omawrite`, `hype`, `signed`, `fantasi` (e os demais apps Omarchy
  mantidos); `libreoffice-fresh`, `cliamp` e `flowtunes` saem.
- Atalhos pré-instalados: nenhum incomoda por enquanto; manter.
- **Dock/painel inferior e tray:** o usuário quer remover o painel de baixo,
  mas isso fica para a etapa de configuração (junto com quais widgets padrão
  ficam), não no cleanup.
- Não criar o marker `~/.local/state/omarchy/preinstalls-removed` por enquanto:
  ele desliga os atalhos de preinstalls e o menu de preinstalls; o cleanup do
  repo remove só os itens escolhidos.

## Decisões já tomadas

- **Motor oficial do setup (2026-12-22):** **Go** (`rmnicola/rn-setup`) é o
  motor oficial. O `setup.sh` em Bash do Dotfiles foi corrigido como
  ponte (auditoria 2026-12-22) e será aposentado módulo a módulo conforme
  as steps do Go forem publicadas (v0.1.0 inicial: tpm/openrgb/keyboard/
  cleanup; **publicado em 2026-12-22** via tag `v0.1.0` + workflow de
  release, `install.sh` testado de ponta a ponta). Steps `links` e
  `apps` implementadas em seguida pelo subagente Opus 5.6 (commit local
  `6fb70ac` no rn-setup, **sem push ainda**): links do manifesto com
  backup timestampado (recusa destino duplicado/aninhado/fora do $HOME
  e destino sob pasta já linkada) e apps SuperWhisper/Firefox/rn-pad/
  Yapfast/ZapFast em latest com checksum, root só no `pacman` agrupado
  (o instalador do Superwhisper roda como usuário, nunca com sudo).
  Ordem no registry: tpm, openrgb, keyboard, cleanup, links, apps. Versões de apps/binários: sempre **latest** (nada fixado).
  Root: **agrupar em uma única autorização por módulo/execução** sempre
  que possível (alvo: mínimo de senhas; no Bash, o módulo `hardware`
  faz tudo em um `run_root`). **TPM/LUKS entra no fluxo padrão do
  `rn-setup` só no desktop**; a branch `laptop` (hardware/perfil) decide
  depois, sem herdar decisões de desktop.
- **Kernel:** manter o kernel padrão que o Omarchy instalar — não fixar uma
  versão específica (ex.: 7.3.8-4). O padrão do Omarchy já é atualizado e é
  bom para jogos (BORE, ADIOS, PREEMPT_DYNAMIC, NTSYNC); não trocar por
  `linux-zen`/CachyOS.
- **Steam/Gamescope (sessão “Steam e kernel para jogos”):** override em
  `config/applications/steam.desktop` (linkado em
  `~/.local/share/applications/steam.desktop`), com
  `Exec=/usr/bin/gamescope -f -- /usr/bin/steam -gamepadui %U` e todas as
  ações envolvidas no Gamescope; validar abertura pelo ícone com Steam fechado
  e fazer logout/login para ativar o grupo `gamemode`. Pacote Steam e
  ferramentas de gaming ficam **manuais** (fora do setup, 2026-12-22).
- **Drive de jogos Steam (desktop) — FORA do setup (2026-12-22):** o
  usuário faz Steam/drive manualmente, conforme precisar; nada disso
  entra no setup (nem pacote Steam/gaming, nem formatação/montagem do
  disco). O script destrutivo `scripts/format-steam-drive.sh` foi
  **removido** a pedido dele (a proteção anti-disco-de-sistema não
  reconhecia o disco com LUKS `/dev/mapper/root`). O override
  `config/applications/steam.desktop` continua versionado só como
  launch config caso o Steam seja instalado manualmente.
- **LED RGB da placa-mãe (desktop):** ASUS TUF GAMING B550M-PLUS WIFI II,
  controlador USB AURA `0b05:1939`; controle via `openrgb` (extra). Testado
  `openrgb -d 0 -m Off` com sucesso (LED apagou); **`openrgb` entra na lista
  de apps da etapa 2**. Persistência após boot/suspensão fica para depois
  (serviço/autostart ou BIOS Aura Off).
- **Mouse VXE V3 (desktop):** receptor `373b:10c9 Compx NK mouse NANO dongle`;
  `atkctl status` identifica **VXE V3**, sensor PAW3311, fw 1.23, bateria 100%.
  **ATK Control removido (2026-12-22)**, a pedido do usuário: pacote AUR e
  regra udev `71-atk-control.rules` foram embora e não entram no setup —
  tudo que ele precisa resolver no mouse é pelo **ATK HUB oficial via
  WebHID** (`https://hub.atkgear.com/`) no navegador. (Nesta versão o VXE
  V3 era read-only no ATK Control: `supports_button_remap: false`.)
  Alternativa de fallback para remapear botões no Linux:
  input-remapper/keyd em nível evdev (não configura DPI/polling do mouse).
- **Teclado CIDOO QK61 (desktop):** spec VIA em `~/Downloads/CIDOO QK61.JSON`
  (VID `36b0`, PID `3035` com fio). Firmware expõe raw HID VIA em `hidraw8`
  (usage page 0xFF60/usage 0x61). Sem regra udev o Chrome vê o device via
  WebHID mas o VIA falha ("does not seem to respond"); regra aplicada e testada:
  `/etc/udev/rules.d/60-cidoo-qk61.rules` com
  `KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="36b0", ATTRS{idProduct}=="3035", TAG+="uaccess"`.
  Deve virar parte da etapa de hardware do `rn-setup`. Dongle 2.4G é
  `36b0:3002` (PID diferente da spec do VIA; VIA provavelmente só com fio).
- **keyd + teclado (desktop, 2026-12-22):** config antiga portada de
  `Dotfiles-main/keyd/default.conf` para `config/keyd/default.conf`
  (verbatim, 724 bytes), instalada pelo módulo `hardware` do `setup.sh`
  em `/etc/keyd/default.conf` (pacote `keyd` do extra, serviço
  enabled+restart). Resumo: `CapsLock` toque=Esc/segurado=Ctrl;
  `Space` segurado = `space_layer` (`H/J/K/L`=setas, `Backspace`=Delete,
  acentos `ã/ê/õ/â/à/ç`, maiúsculas com Shift); `[ids] *` todos os
  teclados. Os acentos dependem de dead keys: `config/hypr/input.lua`
  (linkado para `~/.config/hypr/input.lua`) restaura o antigo
  `input.conf` — `kb_layout=us`, `kb_variant=intl`,
  `kb_options=compose:paus`, repeat `50/350`, `numlock_by_default`.
  Testado em 2026-12-22: `keyd check` sem erros, serviço active/enabled,
  journal casa o dongle `36b0:3002`, `hyprctl getoption` confere
  intl/compose:paus sem configerrors; `verify_hardware` ok e teste do
  módulo hardware passa (2 falhas pré-existentes no `links` por linha
  `rnicola.notifications` sem diretório). Em máquina nova:
  `./setup.sh --only hardware` (instala pacote+config+serviço) +
  `./setup.sh --only links` (linka o `input.lua`). O push-to-talk
  Right Alt do SuperWhisper (backend do dictation do Omarchy) só volta
  com o `intl` se `config/omarchy/keyboard-layouts` (`XKBLAYOUT=us`,
  `XKBVARIANT=intl`, linkado) estiver alinhado ao layout real: aí
  `keyboard.altgr()` do Omarchy registra o bind `ISO_Level3_Shift`
  long-press não-consumível (AltGr+tecla segue passando, ex. `ç`).
  Falta portar para a step `keyboard` do `rn-setup` (hoje só a regra
  udev VIA do CIDOO).
- **TPM/LUKS (desktop):** TPM2 presente, LUKS2 em `/dev/nvme0n1p2`.
  **Secure Boot ativado pelo usuário em 2026-12-19** (boot systemd-boot Type 1
  com kernel assinado; PCR7/9/12 medidos, PCR11 zerado). Omarchy x86 ainda usa
  initramfs busybox com hook `encrypt`; para TPM2/sd-encrypt será preciso um
  drop-in de mkinitcpio com initramfs systemd + `sd-encrypt` e
  `rd.luks.options=...=tpm2-device=auto` na cmdline, depois enroller TPM2
  (`systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+9+12`), mantendo
  keyslot de senha e fallback de boot; planejar/backup LUKS e testar reboot.
  Troca de hooks perde `omarchy-splash` (usa Plymouth) e possivelmente os hooks
  busybox `omarchy-snapshot-overlay`/`omarchy-restore` — validar antes.
  **Atualização 2026-12-23:** o token selado em 7+9+12 quebrou quando o
  LACT regenerou o initramfs (PCR9 mudou; `TPM policy does not match` no
  journal) — config (hooks/cmdline) intacta, selo stale. Decisão do
  usuário: **PCRs 7+12** (sem o 9; desktop com acesso físico só dele e
  Secure Boot autenticando o kernel), implementado no rn-setup como
  `DefaultPCRs = "7+12"` (commit local `0abdaef`). **Re-enroll concluído
  em 2026-12-23** pelo usuário no terminal (`sudo systemd-cryptenroll
  --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7+12 …` — via
  agente/pkexec o prompt de passphrase não tem TTY/agente e trava);
  `apply --only tpm` em seguida carimbou `/var/lib/rn-setup/tpm-status.json`
  (`tpm2_pcrs: "7+12"`, teste token-only OK, `verify` satisfied neste
  boot). Falta só o teste final: reboot sem pedir senha.**
  **Atualização 2026-12-25 (vale esta): só PCR 7.** O kernel novo voltou a
  pedir senha: o PCR 12 mede a cmdline, cujo `initrd=` leva um hash que muda a
  cada kernel/initramfs (confirmado recalculando o PCR 12). A decisão do
  usuário é **nunca regravar a chave por causa de kernel**; o PC está a salvo
  de ataque físico. Não reintroduzir os PCRs 9 ou 12, nem hook de re-enroll.
  `DefaultPCRs = "7"` no rn-setup; conferir com `rn-setup verify --only tpm`.
  **Atualização 2026-12-23 (stamp):** a step `tpm` não exige mais stamp
  por boot (commit local `5b45181` no rn-setup): `stampOK` aceita o
  carimbo de qualquer boot com UUID/PCRs certos — o `boot_id` no arquivo
  é só informativo; rodada root continua re-testando o token ao vivo.
  **Laptop (decisão registrada):** nada de TPM auto-unlock — a branch
  `laptop`, quando for criada, fica com senha do LUKS a cada boot (sem
  step `tpm` no fluxo dela); decisões de laptop são separadas.

- **Descanso de tela com o wallpaper (desktop, 2026-12-25, vale esta):** o
  `rnicola.idle` abre `rn-pad-rest` (`config/local/bin/`), que mostra
  os wallpapers **do tema atual** (começa no que está em uso, troca a cada 2 min),
  escuros e em movimento lento (`config/rn-pad/rest-shell`). Inclui os pessoais de
  `~/.config/omarchy/backgrounds/<tema>/`. Só o tema atual e sem tingir as cores:
  tem de combinar com o esquema de cores (pedido do usuário). Relógio animado indo
  para o centro: ideia só para a versão do laptop, não fazer no desktop.
  Nada é gerado por wallpaper: novos funcionam sozinhos. Opacidade 0.35 (visual
  aprovado pelo usuário), reduzida nos claros para a média na tela ficar em até
  6% (`MAX_MEAN`); vídeo usa o primeiro quadro. Cache em `~/.cache/rn-pad-rest`.
  Usa `magick` e `ffmpeg`. Máquina nova: `rn-setup apply --only links`.
  Limite: o script só lê o controle (sem permissão no evdev de teclado/mouse);
  teclado e mouse acordam pelo serviço de idle, então, aberto pelo atalho do
  controle, podem não acordar.
- **Idle/descanso nativo (desktop, atualizado 2026-12-22):** a tentativa de
  idle OLED com clone `rnicola.idle` + helper `omarchy-idle-blank` (DPMS preto
  sem lock) foi **removida a pedido do usuário**: ficou horrorosa e apagava a
  tela jogando (Steam/gamescope fullscreen não carrega a tag `game`). **Não
  usar script/clone de idle.** Estado atual, só com o idle nativo do Omarchy:
  - `config/omarchy/shell.json` → `~/.config/omarchy/shell.json`:
    `idle.screensaver: 900`, `idle.lock: 0`; plugin original `omarchy.idle`
    restaurado (sem clone/disable).
  - Depois de 15 min sem input aparece o screensaver **animado nativo** do
    Omarchy, sem lock/senha; qualquer input volta. Não existe opção nativa de
    "tela preta/DPMS sem lock" — isso exigiria outro daemon/configuração.
  - O toggle **Stay Awake** (`Super+Ctrl+I` / caneca) desliga todo o idle
    nativo e continua disponível; atualmente desligado (`stayAwake: false`).
  - Inibidores nativos preservados: D-Bus `org.freedesktop.ScreenSaver`
    (navegadores/players; YouTube tocando inibe, música de fundo não) e
    `idle_inhibit = "fullscreen"` do Hyprland para jogos fullscreen.
  - Regra Hyprland em `config/hypr/apps.lua` (→ `~/.config/hypr/apps.lua`),
    carregada por `config/hypr/hyprland.lua` (`require("hypr.apps")`):
    `o.window("gamescope", { idle_inhibit = "fullscreen" })`, para o idle
    nativo não interromper Steam/gamescope fullscreen. `hyprctl configerrors`
    ok; validar em jogo real depois de 15 min.
- **Vader 4 Pro acordar da suspensão (desktop, 2026-12-22):** receptor USB
  identificado como `04b4:2412 Flydigi VADER4` (Cypress; 4 interfaces HID,
  `bmAttributes 0xa0` = Remote Wakeup), em `3-2`. Regra udev reproduzível em
  `config/udev/60-flydigi-vader4-wakeup.rules`, instalada em
  `/etc/udev/rules.d/60-flydigi-vader4-wakeup.rules` (pkexec autorizado):
  casa só esse VID:PID (`04b4:2412`) em qualquer porta USB; `3-2/power/wakeup`
  está `enabled`; `XHC0` enabled no ACPI. Instalar em máquina nova:
  `sudo install -Dm644 config/udev/60-flydigi-vader4-wakeup.rules /etc/udev/rules.d/ && sudo udevadm control --reload-rules`
  (+ `udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=04b4 --attr-match=idProduct=2412`).
  **Testado em 2026-12-22 (suspend `deep`, 37 s):** com `wakeup=enabled`,
  `power/control=on`, XHC0 e PTXH habilitados, o botão do Vader **não acordou**
  o PC; o teclado (dongle `36b0:3002`) acordou (mouse `373b:10c9` deve
  acordar também). Não houve evento de wake do `3-2`; provável limitação de
  firmware do controle/dongle (o descritor declara Remote Wakeup, mas não
  gera o sinal). Regra fica inofensiva no hardware module; testar se o botão
  central/Flydigi ou outro modo (cabo/Bluetooth) muda algo. Não cobre acordar
  só a tela do screensaver nativo via gamepad.
  Durante o mesmo suspend/resume funcionou: Realtek recarregou
  `0xddd5c761`, FreeClip 2 reconectou sozinho e continuou sink padrão.
- **Rumble do Vader 4 em DInput via ponte no RN-pad (desktop, 2026-12-26):**
  o controle fica em DInput por decisão do RN-pad (C/Z/M1–M4 e os chords —
  `M1+R3`, TV, pickers, OSK — só existem como evdev nesse modo; em XInput
  viraria Xbox 360 e quebraria tudo), mas em DInput o kernel expõe `ff: 0`
  (o `hid-generic` não conhece o protocolo de vibração da Flydigi; o hardware
  responde ao report `0x0F` na hidraw IF2). Correção dentro do próprio RN-pad
  (`crates/rn-pad-daemon/src/rumble.rs`; flag `controller.rumble_bridge`
  **só no perfil dinput**, ligada no `config/rn-pad/config.json`
  versionado): cria gamepad virtual uinput idêntico ao físico (nome,
  VID:PID `04b4:2412`, botões/eixos) com FF_RUMBLE, dá `grab` no evdev
  físico e repassa tudo pro virtual — chords de desktop intactos, modo jogo
  intacto, jogos/Kodi passam a ler o virtual; upload/play/stop de FF vira o
  report `0x0F` a cada 15 ms. Se a ponte falhar ao subir, o daemon segue sem
  ela (físico direto). `find_controller` ignora devices virtuais (mesmo
  nome). **Testado em 2026-12-26:** os dois motores isolados via hidraw,
  efeito FF_RUMBLE 2 s via ioctl no virtual (vibrou), repasse
  físico→virtual (907 eventos; físico 0 com grab), chords ok, `cargo test`
  24/24. **Teste em jogo real ok (GTA V) em 2026-12-26:** vibrou; o usuário
  achou eventos fracos fortes demais, mas decidiu **não** usar rebaixamento
  global (há situações em que ele quer o máximo; o teto do protocolo é 255).
  Ficou a opção `controller.rumble_scale` (0–100, padrão 100 = cheia) no
  config, neutra na prática (100). Ajuste em jogo sem sair dele: segurar
  `M3+M4` juntos (dois paddles — acesso só deliberado, nunca acidental) +
  analógico esquerdo ↑/↓ muda a escala de 20 em 20% (0–100) com pulso de
  confirmação no nível novo — `chords.rumble_adjust: ["m3", "m4"]`, vale em
  qualquer modo e **não persiste** (restart do serviço volta ao
  `rumble_scale`). Testado no controle em 2026-12-26 (descida 100→0 com
  pulsos enfraquecendo, log do daemon casa). O GTA só tem liga/desliga para vibração
  (o Enhanced ajusta gatilhos adaptativos do DualSense); intensidade por
  jogo só via Steam Input (`rumble_intensity`), se o jogo for via Steam.
  Backup do binário pré-ponte removido após o teste em jogo. Publicado no
  release v1.4.0 (2026-12-26, autorizado pelo usuário), que a step `apps`
  instala. Release novo continua só sob mando explícito dele. Desligar de vez: `"rumble_bridge": false`.
- **Dongle Bluetooth Realtek `0bda:a729` (desktop, 2026-12-22):** o firmware
  padrão `0xdfc6d922` (`linux-firmware-realtek`) quebra ao escanear:
  `command 0x2005/0x2041 tx timeout`, `Opcode ... failed: -110`, loop de
  `Resetting usb device`. Testado sem sucesso: autosuspend desligado
  (`power/control=on`) e `Privacy = off` no BlueZ. **Fix aplicado:** firmware
  novo RTL8761BU `0xddd5c761` (extraído do driver Windows WHQL 1.9.1038.3023,
  repo `yurinogueira/rtl8761bu-firmware`) em
  `/usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin` (override do kernel;
  `btusb` recarregado). Depois disso o scan funciona sem resets (achou ~16
  dispositivos; `omarchy bluetooth scan` OK; `Privacy = device` restaurado,
  `power/control=auto`). O dongle é o default (`MAC omitido`); o
  onboard MediaTek `13d3:3563` (`MAC omitido`) segue como alternativa.
  Reproduzível via AUR `rtl8761bu-firmware` (instala em
  `/usr/lib/firmware/updates/rtl_bt/`) — **ainda não instalado como pacote**,
  override manual ativo; validar persistência após reboot.
  O bar/Quickshell usa `Bluetooth.defaultAdapter` = primeiro adaptador
  adicionado (`hci0` = MediaTek), enquanto `bluetoothctl`/`omarchy bluetooth`
  usavam o Realtek como default; por isso o painel achava o fone (HUAWEI
  FreeClip 2, `MAC omitido`) no MediaTek mas o Pair via CLI falhava (device
  não existia no Realtek). Solução aplicada: regra udev
  `/etc/udev/rules.d/60-disable-onboard-bluetooth.rules` com
  `ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="13d3", ATTR{idProduct}=="3563", ATTR{authorized}="0"`
  (mais `echo 0 > /sys/bus/usb/devices/1-5/authorized`); agora só existe o
  Realtek como controlador (hci4), painel e CLI alinhados. Reproduzir em
  máquina nova com o arquivo versionado em `config/udev/60-disable-onboard-bluetooth.rules`.
- **PROBLEMA ABERTO: microfone do FreeClip 2 (desktop, 2026-12-25):** a música
  (A2DP) funciona, o microfone (HFP) não é confiável. Com o dongle Realtek
  `0bda:a729` (firmware `0xddd5c761`), o `btmon` mostra todo `Setup Synchronous
  Connection` recusado com `Invalid LMP Parameters (0x1e)`, em mSBC e CVSD; um
  socket SCO direto, sem PipeWire, falha igual. Depois de reconectar o fone, a
  primeira gravação foi até o fim (3 de 3, só uma com som; as outras em silêncio,
  causa incerta) e as seguintes quase sempre falharam. Suspeita não
  confirmada: o dongle/firmware; o próprio fone não foi descartado. Próximo
  teste, que o usuário preferiu não fazer agora: parear o fone no Bluetooth da
  placa (`13d3:3563`, `authorized=1` temporário, precisa de root).
  O Superwhisper estava fixado na interface USB; agora segue o microfone padrão
  do sistema (`superwhisper audio select ""`, que é o padrão de fábrica) e,
  quando o FreeClip falha, ele mesmo grava pela interface USB.
- **Ar-condicionado LG ThinQ na barra (desktop, 2026-12-25):** plugin
  `rnicola.aircon` (`config/omarchy/plugins/rnicola.aircon` →
  `~/.config/omarchy/plugins/rnicola.aircon`, ligado em
  `config/omarchy/shell.json` na seção `right` antes de `omarchy.monitor`)
  com popup de **um cartão por aparelho** (`AirconPanel.qml`/`AirconCard.qml`):
  temperatura do ambiente e liga/desliga sempre visíveis; ligado, mostra
  temperatura alvo −/+ e Mover/Parar pá. Ícone vetorial de split
  (`AirconIcon.qml`), com sopro só quando algum está ligado. **Limite da API:**
  os 4 (`RAC_<id-do-aparelho>`) só expõem `rotateUpDown` (oscilar ou parar), sem
  `windStep`; não existe posição da pá para cima/baixo. Depois de editar o
  plugin, `reloadPlugins` pode manter a versão antiga: usar
  `omarchy restart shell`. A lógica fica
  no helper Python (stdlib) `config/local/bin/rn-aircon` (→
  `~/.local/bin/rn-aircon`): API oficial ThinQ Connect
  `https://api-aic.lgthinq.com` (BR), headers `Bearer`, `x-country`,
  `x-client-id`, `x-message-id`, `x-api-key`, `x-service-phase`; comandos
  `validate|devices|status|profile|state|control` com cache em
  `~/.local/state/omarchy/aircon/`. O segredo fica **fora do git** em
  `~/.config/omarchy/aircon/token` (0600) + `client-id` persistente.
  **Setup:** step manual `aircon` do `rn-setup`
  (`rn-setup apply --only aircon`), que chama `rn-aircon-token` (PAT).
  **Só API oficial (decisão do usuário, 2026-12-25):** a API do app da LG teria
  as 6 posições da pá, mas foi descartada: o login deu "Blocked ID" e há
  relatos de bloqueio de 24 h por uso automatizado, às vezes também no app do
  celular (ollo69/ha-smartthinq-sensors#960). Não tentar de novo sem o usuário
  pedir. Alternativa citada para ▲/▼: emissor infravermelho por cômodo. Textos
  sempre em português (`i18n/en.json` é o fallback e está em pt de propósito).
  **Vento e modo (2026-12-25):** `FanSpeed.qml` é um seletor escrito
  Baixo/Médio/Alto (`control <id> fan …` → `airFlow.windStrength`; no
  automático nenhum fica marcado; o usuário rejeitou a versão em barrinhas).
  `ModeButton.qml`, ao lado do nome, alterna frio → quente → ventilação
  (`control <id> mode cool|heat|fan` → `airConJobMode.currentJobMode`), com
  debounce para não ligar o modo intermediário. O tema é em tons de cinza:
  ícones têm de ser claros pela forma, não pela cor.
  **Regra do usuário: nunca um aparelho em frio (ou desumidificar) e outro em
  quente ao mesmo tempo.** Trava no helper (`check_modes`, erro
  `MODE_CONFLICT`), com estado consultado na hora, lock e `intents.json` para o
  atraso da nuvem; a interface só reflete (`Modes.js`). Ventilação e automático
  convivem com os dois (manual LG PREMTB100, "ODU cycle priority"). A API recusa
  trocar o modo com o aparelho desligado (`2304`), então ligar um que ficou no
  modo oposto é bloqueado. O controle remoto físico não passa pela trava: o
  painel só avisa. Coberto em `tests/run.sh`. **Testado e recusado
  pela API oficial neste modelo** (`2207 Invalid command error`): apagar o visor
  (`display.light`), `airGuideWind`/`mannerWind` e `windStep`. O Comfort Air do
  controle também não aparece no estado. Só com infravermelho.
  Nomes dos aparelhos vêm do app da LG; não sobrescrever no plugin.
- **Kodi com controle (desktop, 2026-12-25):** abre direto pelo launcher, sem
  Steam. Pacote `kodi-addon-peripheral-joystick` (step `apps` do `rn-setup`);
  sem ele o Kodi não lê controle. O Vader 4 não tem mapa pronto no add-on: o
  nosso está em `config/kodi/userdata/addon_data/peripheral.joystick/`
  (driver `linux`, 20 botões/8 eixos) e `config/kodi/userdata/keymaps/rn-pad.xml`
  anula L3/R3 (são dos chords de TV); os dois via `links.manifest`.
  **RN-pad:** `passthrough` no config: com a classe `kodi` em foco os atalhos
  de desktop desligam (menos `tv_switch`/`tv_power`); no mpv ou em outra janela
  voltam. `M1+R3` no Kodi religa os atalhos até o foco sair. Testado injetando
  eventos no evdev do controle. Exige binário do rn-pad posterior ao commit
  `619d0ec`: conferir se já há release com isso antes de usar em máquina nova.
  **Emby:** servidor `http://seu-emby.local:8096` (não usar IP; hostname de exemplo —
  o real só na máquina, nunca versionar). Em máquina nova, digitar esse endereço no
  login do EmbyNextGen; o `servers_*.json` guarda token e nunca é versionado.
- **Quill, cliente de Telegram (desktop, 2026-12-25):** segue o tema do
  Omarchy **nativamente** (`follow_omarchy`, ligado por padrão; lê
  `omarchy/current/theme/colors.toml` e troca ao vivo). Não criar hook de cores
  para ele. Escolher outro tema dentro do Quill desliga isso; para religar,
  escolher o tema do Omarchy (primeiro da lista) na aparência do app. O ícone
  entra na regra do `omarchy-themed-icons`, que passou a cobrir também 22x22 e
  1024x1024. O `install.sh` do Quill recopia o ícone original: depois de
  reinstalar, rodar `omarchy-themed-icons` (ou trocar de tema) — a step
  `apps` do `rn-setup` já roda o `omarchy-themed-icons` automaticamente
  após o `install.sh` (só avisa se falhar). Instalação em
  `~/.local/opt/quill`, registrada como permanente na step `apps` do
  `rn-setup` (decisão do usuário em 2026-12-25).
- **Workspaces em kanji (desktop, 2026-12-25):** 一 a 十 em
  `rnicola.workspaces`, clone de `omarchy.workspaces` (fonte Zen Maru Gothic Bold, só os dez kanji, dentro do plugin). O botão do
  menu é o `rnicola.menu` (um ensō no lugar do logo); o workspace
  ativo continua mostrando a forma do layout (quadrado/círculo/triângulo).
- **Relógio + Google Calendar na barra (desktop, 2026-12-25):** o widget é
  `rnicola.clock` (`config/omarchy/plugins/rnicola.clock`, em `shell.json` no
  lugar do `omarchy.clock`). Ele **herda** o widget do plugin de terceiros
  `tmn73.calendar` (github.com/tmn73/omarchy-calendar) e só desenha o rótulo
  vertical, em **Adwaita Sans** (pacote `adwaita-fonts`), tudo justificado na
  mesma largura. Usar sempre `NativeRendering` nele: os outros modos do Qt
  entortam o negrito dessa fonte variável. O clique direito alterna os 5
  desenhos escolhidos pelo usuário (`time`, `seconds`, `dots`, `weekday`,
  `leaf`) e guarda o atual em `face` no `shell.json`; um ponto embaixo com evento próximo (anel) ou em andamento (cheio). O
  `tmn73.calendar` fica em `~/.config/omarchy/plugins/`, **instalado mas não
  habilitado** (habilitar põe um segundo relógio); sem ele a barra fica sem
  relógio. Máquina nova: `rn-setup apply --only links,calendar`. Atualizar:
  `omarchy plugin update tmn73.calendar`, conferindo depois se não surgiu uma
  hora duplicada. **Agendas pelo Evolution** (backend `eds`; o Inteli
  não oferece o endereço secreto iCal): rodar `rn-agenda-contas` num
  terminal, digitar as contas e fazer login no Evolution (Reconnect) e
  rodar `rn-agenda-contas --padrao Inteli` (conta padrão escolhida pelo
  usuário para eventos novos, também no "Novo…" do painel). O painel
  é só leitura; criar eventos na janela do Evolution. Busca 365 dias à frente.
  `~/.config/omarchy/calendar-sync.json` e `~/.config/evolution` nunca vão para o git.
- **Barra vertical (desktop, 2026-12-20):** o clone `rnicola.bar` agora vive
  no Dotfiles (`config/omarchy/plugins/rnicola.bar` → `~/.config/omarchy/plugins/rnicola.bar`)
  e carrega os overrides: auto-hide da barra no monitor TV (LG) quando há
  janela no workspace ativo (encostar o mouse na borda direita, ou trocar de
  workspace por 2 s, traz a barra de volta, **empurrando as janelas**, nunca por cima delas; em tela cheia não
  aparece), e suporte genérico a `hoverReveal: true` por
  widget no `shell.json`. Em `config/omarchy/shell.json`, `omarchy.elsewhen`
  (world clock) e `omarchy.weather` têm `hoverReveal: true`: ficam recolhidos
  abaixo do relógio e aparecem juntos ao passar o mouse perto dali, somem ao
  sair (hold de 120 ms); painel aberto mantém o grupo visível. Testado com
  `hl.dsp.cursor.move` + screenshots (aparece/some). O menu manual do
  screensaver continua usando o binário real (`omarchy-launch-screensaver force`).
- **App launcher / ocultar apps (desktop, 2026-12-20):** clone
  `rnicola.dock` em `config/omarchy/plugins/rnicola.dock` (→
  `~/.config/omarchy/plugins/rnicola.dock`; `shell.json` com
  `plugins: rnicola.dock` e `omarchy.dock` desabilitado). O clone declara
  `kinds: ["service", "menu"]` com `MenuStub.qml` só para receber a capability
  `appLibrary` do shell (o proxy de menu não tem `version`/`refreshVersions`/
  `dockClickMode`; esses usos foram guardados). `AppGrid.qml` filtra uma lista
  de desktop ids ocultos, lida de `~/.config/omarchy/launcher.hides`
  (`config/omarchy/launcher.hides`, um id por linha, `#` comentários) e
  adiciona o item **Hide** no menu de botão direito (junto de Open/Keep in
  dock/Uninstall). `config/local/bin/omarchy-launcher-hide` (→
  `~/.local/bin/omarchy-launcher-hide`) adiciona ids (`omarchy-launcher-hide
  <id>`) ou remove (`--unhide <id>`) sem quebrar o symlink do Dotfiles.
  Testado: grid lista 36 apps; esconder `foot` caiu para 35 e `--unhide`
  voltou a 36; symlink do `launcher.hides` preservado. O clique direito em
  Hide não foi automatizado (sem injeção de botão direito); o item usa o
  mesmo `MenuRow` dos demais. A busca/menu `Super+Space` (plugin
  `omarchy.menu`) continua usando o `AppLibrary` do sistema e não aplica essa
  lista; só o grid do launcher.
- **Etapa `hardware` no setup (desktop, 2026-12-22):** `setup/modules/hardware.sh`
  (primeiro módulo do `./setup.sh`, antes de `cleanup/apps/links/zsh/verify`)
  instala, de forma idempotente e sem root quando já está igual:
  - firmware novo RTL8761BU `0xddd5c761` em
    `/usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin` (arquivo versionado em
    `config/hardware/firmware/rtl8761bu_fw.bin`, sha256
    `f48cf7124028206bb049740cd4cb0c63c5ad6315febec19f5cf248138b663a47`,
    `LICENSE.rtl8761bu-firmware` junto; origem
    `github.com/yurinogueira/rtl8761bu-firmware`);
  - `config/udev/60-disable-onboard-bluetooth.rules` →
    `/etc/udev/rules.d/` (desabilita o MediaTek onboard `13d3:3563`);
  - `config/udev/60-flydigi-vader4-wakeup.rules` →
    `/etc/udev/rules.d/` (wakeup do receptor Vader `04b4:2412`).
  Quando algum arquivo muda, recarrega udev e `btusb` via root (`run_root`);
  `verify_hardware` checa os arquivos e, na máquina real, `13d3:3563`
  `authorized=0` e firmware `0xddd5c761` no log do boot. Testes: `tests/run.sh`
  inclui `hardware module installs firmware and udev rules` (em
  `OMARCHY_SETUP_SYSTEM_ROOT` temporário; dry-run não instala).
  Pareamento/confiança do fone (ex.: HUAWEI FreeClip 2
  `MAC omitido`, AAC/A2DP, auto-connect) fica no bond do BlueZ em
  `/var/lib/bluetooth` e é feito uma vez pelo painel/`omarchy bluetooth pair`,
  não vai para o Dotfiles.
- **Um único repositório** (`rmnicola/Dotfiles`), começando do Omarchy atual
  e trazendo só o que fizer falta da config antiga.
- **XDG-first:** manter o home com `~/.config`, `~/.local`, `~/.cache` e o
  mínimo de exceções documentadas em `xdg-exceptions.txt`. Nada novo solto no
  home; configs vão em `config/` e são linkados via `links.manifest`.
- **Shell (2026-12-25, inverte 2026-12-22):** o usuário confirmou que quer
  a config Zsh do Dotfiles **usada** — a decisão de 2026-12-22 ("não usar
  Zsh, bash fica") não era o que ele realmente queria. Zsh é o shell de
  login, ativado sem root pelo shim versionado `config/home/.zshenv` →
  `~/.zshenv` (`links.manifest`, step `links` do rn-setup): ele exporta
  `ZDOTDIR=~/.config/zsh` e sources o `.zshenv` de lá (o Zsh não o faria
  sozinho depois do `ZDOTDIR` setado no `~/.zshenv`); a config completa
  fica em `config/zsh/` (`.zshrc` → shell/modules/aliases/functions/
  prompt-Starship/init). Pacotes: `zsh`, `zsh-syntax-highlighting`,
  `zsh-completions` (extra/AUR conforme o caso; já instalados no desktop).
  **Não** usar o caminho do antigo módulo Bash `setup/modules/zsh.sh`
  (aposentado): nada de `ZDOTDIR` em `/etc/zsh/zshenv` e **não remover**
  `.bashrc`/`.bash_profile` — bash fica de fallback; reverter com
  `chsh -s /usr/bin/bash`. O único passo com senha continua manual, no
  terminal do usuário: `chsh -s /usr/bin/zsh` (sem TTY o agente não tem
  como pedir a senha). Depois, logout/login: terminal novo já abre em
  zsh. Máquina nova: `rn-setup apply --only links` + esse `chsh`.
  Desde 2026-12-26 a step `apps` do rn-setup instala `zsh`,
  `zsh-syntax-highlighting` e `zsh-completions`; só o `chsh` é manual.
- **LACT/undervolt da GPU (desktop, 2026-12-26):** `-80` mV estável por horas no
  GTA; `-100` deu `ring timeout`. Config em `config/hardware/lact/config.yaml`
  (cópia de `/etc/lact/config.yaml`), instalada à mão com o comando do README,
  porque nomeia a placa exata. O crash do PengVIn em `dstorage` não é da GPU.
- **TLP:** não usar por enquanto; ficar com o gerenciamento nativo do Omarchy.
- **Waybar/Walker:** abandonados; usar o shell/menu novos do Omarchy
  (Quickshell).
- **Terminal:** decidir e portar a configuração do terminal que o usuário usa
  (o repo antigo tem Alacritty e Ghostty; Omarchy atual usa `foot` por padrão).
- **Starship:** config antiga portada em 2026-12-26 para
  `config/starship/starship.toml` (step `links`), o caminho para onde
  `STARSHIP_CONFIG` já apontava sem existir arquivo.
- **Neovim:** por enquanto deixar básico/não portar a config antiga agora.
- **Zellij:** segurar por enquanto.
- **Hyprland em Lua:** discutir caso a caso o que portar dos overrides antigos.
- **Agentes:** não limpar os diretórios existentes (`.agents`, `.claude`,
  `.codex`, `.gemini`, `.hermes`, `.pi`, etc.); o usuário pode usar Gemini,
  Hermes, Pi e outros depois. Eles ficam como exceções XDG documentadas.
- **Navegadores:** Chrome e Firefox (configurar depois).
- **Exceções XDG atuais:** `.agents` (instruções/skills do Omarchy),
  `.claude`, `.claude.json`, `.codex`, `.gemini`, `.hermes`, `.pi`, `.pki`,
  `.ssh`, `.steam`, `.steampath`, `.steampid`, `.XCompose` (testar
  `XCOMPOSEFILE` depois). `.ssh` foi criado por um teste de SSH e pode ser
  removido se não formos usar SSH; GitHub já está autenticado via `gh` HTTPS.

## Estado atual da migração (atualizar conforme avança)

- Branch `desktop` criada e enviada ao GitHub; worktree de `main` em
  `~/Documents/Dotfiles-main`.
- Esqueleto novo criado na `desktop`: `setup.sh`, `setup/lib.sh`,
  módulos `links` e `zsh`, `setup/verify.sh`, `tests/run.sh`,
  `links.manifest`, `xdg-exceptions.txt`.
- Módulo `links`: symlinks `~/.config/zsh` e `~/.config/uwsm/env.d/20-user`
  já aplicados no sistema (via `./setup.sh --only links`).
- **RN-pad no ar (2026-12-20):** repo público `rmnicola/rn-pad` (código, `config.example.json` sanitizado — MAC placeholder, sem segredos) + release `v0.1.0` com binário `rn-pad-linux-x86_64` + sha256 (`scripts/release.sh` republica). Serviço systemd do usuário roda `~/.local/bin/rn-pad`. Encodado nos Dotfiles: `config/rn-pad/` (config com MAC placeholder — preencher o MAC real da TV na máquina), `config/local/bin/rn-pad-steam{,-audio}`, `config/systemd/user/rn-pad.service`, `config/hypr/{monitors,looknfeel}.lua` (10-bit SDR, regra da layer do OSK; monitor por porta `DP-1`, sem serial) e `config/foot/foot.ini` (alpha 0.85 p/ blur do terminal). Binário instalado pelo módulo `apps` do `setup.sh` (release latest do `rmnicola/rn-pad`, sha256 verificado, rename sobre o binário em uso + enable/restart do serviço se a unit existir) — adicionado em 2026-12-22.
- **Yapfast e ZapFast pelo AUR (2026-12-25, vale esta):** pacotes `yapfast-bin` e
  `zapfast-bin`, instalados pela step `apps` do `rn-setup` com
  `omarchy pkg aur add` (decisão do usuário). Atualizam junto com o sistema.
  Pede a senha do sudo, então sem terminal a step devolve `manual_required`.
  Não copiar mais binários para `~/.local/bin`: eles esconderiam os do pacote.
  **AVISO YapFast (decisão 2026-12-28):** o `yapfast-bin` é mantido por um
  terceiro único (`land_lmao`, 0 votos) — risco aceito porque está em dia;
  **a cada setup novo, checar se o Discord oficial em Rust (Phoenix)
  liberou sem Nitro e, se sim, trocar o `yapfast-bin` por ele e abandonar
  o YapFast.** O `zapfast-bin` é mantido pelo próprio autor upstream
  (`crmne`). **Quill (Telegram):** sem pacote AUR confiável
  (`quill-telegram-bin` abandonado em 2026-11-29), fica pelo bundle
  oficial em `~/.local/opt/quill` via módulo `apps` do `setup.sh`
  (só instala se ausente; atualiza pela GUI dele).
- **Apps de chat (2026-12-21):** instalados via módulo `apps` do `setup.sh` (download dos `.pkg.tar.zst` dos releases oficiais do GitHub para `~/.local`, sem root): **Yapfast** (Discord em Rust, provisório — o cliente oficial em Rust "Phoenix" estava em acesso antecipado Nitro; quando liberar geral, trocar o download no módulo) e **ZapFast** (`crmne/zapfast`, WhatsApp em Rust). Atalhos: `Super+Shift+D` = Discord, `Super+Shift+Z` = ZapFast (`config/hypr/bindings.lua`). **Notificações desktop de WhatsApp/Discord desligadas nos apps:** ZapFast com `notifications: false` + sons `message_sound`/`mention_sound: none` e `group_sounds: false` no settings (hook `99-rn-pad-chat-theme` força `notifications`/`notification_content`; os sons foram desligados direto no settings — token válido é `none`, `off` derruba o arquivo pro default); Yapfast pela UI do app. Um clone `rnicola.notifications` com filtro no daemon foi testado e removido a pedido do usuário (estoque `omarchy.notifications` restaurado); pra recriar: `omarchy plugin clone omarchy.notifications` + descarte no topo de `handleNotification`.
- **Zsh ativo como shell (2026-12-25):** ver a decisão "Shell" acima.
  No desktop: `~/.zshenv` linkado pela step `links` do rn-setup
  (compilado do repo `~/Documents/rn-setup`; backup timestampado do
  arquivo anterior em `~/.local/state/dotfiles/backups/20261225-201754/`,
  que só tinha a linha do Cargo — preservada, com guarda, no shim novo).
  Testado na máquina real: `zsh -ic`, `zsh -c` (não-interativo) e
  `zsh -n` em todos os arquivos de `config/zsh/` — `ZDOTDIR`, `HISTFILE`
  em XDG state, aliases, prompt Starship e
  `zsh-syntax-highlighting` 0.8.0 carregam sem depender de
  `/etc/zsh/zshenv`. Falta só o `chsh -s /usr/bin/zsh` manual do usuário
  para o login shell sair do bash. O módulo Bash
  `setup/modules/zsh.sh` continua no repo só como histórico aposentado —
  não rodar: ele sobrescrevia o desenho atual e removia os bashrcs.
- Skill `rn-setup` e `AGENTS.md` global agora vivem no repo em `config/agents/`
  e são linkados por `links.manifest` para `~/.agents/` e para os diretórios
  de skills de cada harness.
- Módulo `cleanup` criado em `setup/modules/cleanup.sh` com as decisões acima
  (remove `cliamp`, `libreoffice-fresh`, `flowtunes` e os 15 launchers
  escolhidos; mantém o resto). Testes passam 8/8; `./setup.sh --dry-run`
  mostra a lista exata. **Aplicado no sistema em 2026-12-20** via
  `./setup.sh --only cleanup` (pkexec autorizado pelo usuário): 15 launchers
  removidos de `~/.local/share/applications`; removidos `cliamp`,
  `libreoffice-fresh`, `flowtunes` + 36 dependências sem uso (39 pacotes,
  589,92 MiB); `verify_cleanup` ok.
- O módulo `cleanup` é o primeiro na ordem padrão do `setup.sh`:
  `cleanup`, `links`, `zsh`, `verify`.
- Idle: clone `rnicola.idle` e helper `omarchy-idle-blank` **removidos** do
  sistema e do Dotfiles em 2026-12-22; `omarchy.idle` original ativo com
  `screensaver: 900`, `lock: 0` e Stay Awake desligado. Regras Hyprland
  `hypr/apps.lua` + `hypr/hyprland.lua` linkadas (gamescope inibe idle).
- **qBittorrent permanente (2026-12-20):** instalado e testado no desktop
  (`qbittorrent 5.3.1-1` + `libtorrent-rasterbar`, via `extra`); confirmado
  como permanente pelo usuário e registrado na lista de apps acima. A
  step `apps` do `rn-setup` existe (2026-12-22) mas ainda **não** inclui
  o qBittorrent — até lá, reproduzir com `omarchy pkg add qbittorrent`.
- **Auditoria do setup (2026-12-22):** `./setup.sh --dry-run` completa e
  `./tests/run.sh` passa 9/9. Corrigido: linha `rnicola.notifications`
  removida do `links.manifest` (fonte inexistente matava o módulo
  `links` no meio); regra `60-cidoo-qk61.rules` versionada em
  `config/udev/` e instalada pelo módulo `hardware`; módulo `apps`
  instala o dictation SuperWhisper pelo instalador nativo do Omarchy
  (`omarchy install dictation superwhisper --background`) se faltar —
  ele deixa `hold=none`/toggle `Ctrl+Alt+Space` no SW e o push-to-talk
  Right Alt roda pelo bind do Omarchy (`omarchy-dictation`), sem forçar
  tecla de hold no SW. Links do rn-pad canonicalizados ao vivo
  (backups em `~/.local/state/dotfiles/backups/20261222-150028/`), exceto
  `rn-pad-tv/config.json` (MAC real da TV só na máquina; o do repo é
  placeholder — falta um passo template+preencher no setup). Pendências
  conhecidas para máquina nova subir igual: 7 commits locais ainda não
  pushados + WIP não commitado no working tree; parte root do módulo
  `zsh` nunca aplicada (ZDOTDIR/chsh pendentes, shell ainda bash);
  binário do `rn-pad` fora do setup (só config/serviço versionados);
  pacotes steam/gaming/openrgb/qbittorrent fora do `setup.sh` (só
  `openrgb` tem step no `rn-setup`); `atk-control` consta como instalado
  na skill mas não está na máquina; config antiga do Starship ainda não
  portada (sem `~/.config/starship/starship.toml`).

## Notas técnicas úteis

- Sessões/workspaces: Omarchy 4.6.1 traz **Herdr** (`/usr/bin/herdr`) para
  sessões persistentes de agentes e Tmux como opção; `Super+Alt+Return` abre
  Tmux (`Work`), `Super+Ctrl+Return` abre Herdr. O OpenCode tem serviço
  próprio (`opencode serve --service`) e daemon de PTY
  (`~/.local/state/opencode/pty`), independente de Tmux/Herdr.
- OpenCode: config XDG em `~/.config/opencode`; `cli.json` aceita
  `keybinds`/`leader` (leader padrão `ctrl+x`; `Ctrl+Alt+K` abre o painel
  Which-Key); docs: https://opencode.ai/docs/cli/keybinds/ .
- Omarchy usa `omarchy pkg add` / `omarchy pkg aur add` para pacotes;
  `omarchy setup git` configura nome/e-mail e login GitHub; `omarchy agent
  instructions`/`omarchy agent` gerenciam links e execução de agentes.
- O usuário prefere que pedidos de senha sejam explicados e autorizados antes;
  se o comando precisar de root, mostre o comando exato primeiro.
- **Auditoria de segredos (2026-12-26):** varredura dos repos publicos do setup (Dotfiles, rn-setup, rn-pad) — working tree, historico completo e assets de release. Nenhuma senha/token encontrada (tokens vivem fora do git; a x-api-key da LG e a constante publica documentada pela propria LG). Identificadores de maquina encontrados (MACs Bluetooth em versoes antigas desta skill, UUIDs de disco/LUKS, IP de LAN e id de workspace em bindings antigos, id de aparelho LG, hostnames .local) foram purgados do historico com reescrita + force-push nos 3 repos, incluindo tags e assets de release reconstruidos. Guarda permanente: `tests/check_secrets.py` no Dotfiles (integrado ao `tests/run.sh`; aceita caminho de outros repos) e `.gitignore` cobrindo estado de runtime (`token`, `client-id`, `calendar-sync.json`, `*.client-key`, `servers_*.json`). Clones antigos do historico anterior precisam de fetch + reset para a nova historia.
- **IPv6 no scanner (2026-12-26):** a auditoria acima só procurava IPv4 e deixou passar um IPv6 público nas branches `main` e `omarchy` do Dotfiles. As pontas foram limpas e `tests/check_secrets.py` agora cobre IPv6; o histórico do Dotfiles foi reescrito com force-push nas três branches (autorizado pelo usuário). Conferir com `python3 tests/check_secrets.py --history .`. Backup do histórico antigo, que ainda tem o endereço e nunca deve ser publicado: `~/.local/state/dotfiles/backups/dotfiles-before-ipv6-purge-20261226.bundle`.
