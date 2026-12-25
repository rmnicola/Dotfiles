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
setup.sh            # entrypoint do setup pós-instalação
```

## Ideia do setup pós-Omarchy

- Ordem de uso: primeiro o usuário configura o agente de IA; depois roda o
  script de setup pós-instalação do Omarchy.
- O setup deve ter **dois caminhos de execução**: rodado por um agente de IA
  (sem TTY, não interativo) ou rodado manualmente pelo usuário no terminal,
  dependendo de acesso à internet/agente. O mesmo entrypoint deve servir aos
  dois, com `--dry-run`, `--only`, idempotência e sem prompts desnecessários.
- `./setup.sh` deve ser o instalador do sistema pós-instalação do Omarchy,
  composto por etapas/módulos testáveis (com `--dry-run`, idempotência, backup
  de colisões em `~/.local/state/dotfiles/backups/<timestamp>/` e `verify`).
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
     **Firefox** (`omarchy install browser firefox`), **Zsh**
     (`zsh`, `zsh-syntax-highlighting`, `zsh-completions`), **Starship**
     (`starship`, já vem na base), **Steam + ferramentas de gaming**
     (`steam`, `gamescope`, `mangohud`, `gamemode`, `lib32-mangohud`,
     `lib32-gamemode`, usuário no grupo `gamemode`; via
     `omarchy install gaming tools` + Steam), **OpenRGB** (`openrgb`),
     **ATK Control** (`atk-control`, AUR — GUI/CLI para mouse ATK/VXE;
     instalar via AUR e inclui regra udev `71-atk-control.rules` para
     `373b:*`), **qBittorrent** (`qbittorrent`, `extra` — cliente de torrent
     permanente, decidido e instalado/testado em 2026-12-20, v5.3.1-1).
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

- **Kernel:** manter o kernel padrão que o Omarchy instalar — não fixar uma
  versão específica (ex.: 7.3.8-4). O padrão do Omarchy já é atualizado e é
  bom para jogos (BORE, ADIOS, PREEMPT_DYNAMIC, NTSYNC); não trocar por
  `linux-zen`/CachyOS.
- **Steam/Gamescope (sessão “Steam e kernel para jogos”):** override em
  `config/applications/steam.desktop` (linkado em
  `~/.local/share/applications/steam.desktop`), com
  `Exec=/usr/bin/gamescope -f -- /usr/bin/steam -gamepadui %U` e todas as
  ações envolvidas no Gamescope; validar abertura pelo ícone com Steam fechado
  e fazer logout/login para ativar o grupo `gamemode`. Na etapa 2, instalar
  `steam` + `gamescope`, `mangohud`, `gamemode`, `lib32-mangohud`,
  `lib32-gamemode` e grupo `gamemode`.
- **Drive de jogos Steam (desktop):** segundo NVMe `/dev/nvme0n1`
  (WD Green SN350 1TB) formatado em GPT + ext4 (label `Steam`, UUID
  `00000000-0000-0000-0000-000000000000`), montado em `/mnt/steam` via
  `/etc/fstab` (`rw,noatime,nofail`) e registrado como biblioteca Steam em
  `/mnt/steam/SteamLibrary` (validado abrindo/fechando o Steam em modo
  silencioso). Disco de boot continua sendo `/dev/nvme1n1` (WD_BLACK SN770).
  Formatação reproduzível no script destrutivo
  `scripts/format-steam-drive.sh` (apaga o disco inteiro; rodar com root).
- **LED RGB da placa-mãe (desktop):** ASUS TUF GAMING B550M-PLUS WIFI II,
  controlador USB AURA `0b05:1939`; controle via `openrgb` (extra). Testado
  `openrgb -d 0 -m Off` com sucesso (LED apagou); **`openrgb` entra na lista
  de apps da etapa 2**. Persistência após boot/suspensão fica para depois
  (serviço/autostart ou BIOS Aura Off).
- **Mouse VXE V3 (desktop):** receptor `373b:10c9 Compx NK mouse NANO dongle`;
  `atkctl status` identifica **VXE V3**, sensor PAW3311, fw 1.23, bateria 100%.
  **ATK Control** (AUR `atk-control` v0.9.22, GUI `atk-control` + CLI
  `atkctl`) instalado com regra udev `/usr/lib/udev/rules.d/71-atk-control.rules`
  (uaccess para `373b`/`3554`), e entrou na lista de apps da etapa 3. Porém
  nesta versão o VXE V3 está **read-only** (`supports_button_remap: false`):
  não remapeia botões. Para configuração/remap do VXE V3 tentar o **ATK HUB
  oficial via WebHID** (`https://hub.atkgear.com/`) no Chrome — a regra udev
  do ATK Control já libera o hidraw do receptor. Alternativa de fallback para
  remapear botões no Linux: input-remapper/keyd em nível evdev (não configura
  DPI/polling do mouse).
- **Teclado CIDOO QK61 (desktop):** spec VIA em `~/Downloads/CIDOO QK61.JSON`
  (VID `36b0`, PID `3035` com fio). Firmware expõe raw HID VIA em `hidraw8`
  (usage page 0xFF60/usage 0x61). Sem regra udev o Chrome vê o device via
  WebHID mas o VIA falha ("does not seem to respond"); regra aplicada e testada:
  `/etc/udev/rules.d/60-cidoo-qk61.rules` com
  `KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="36b0", ATTRS{idProduct}=="3035", TAG+="uaccess"`.
  Deve virar parte da etapa de hardware do `rn-setup`. Dongle 2.4G é
  `36b0:3002` (PID diferente da spec do VIA; VIA provavelmente só com fio).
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
  `power/control=auto`). O dongle é o default (`AA:BB:CC:DD:EE:FF`); o
  onboard MediaTek `13d3:3563` (`AA:BB:CC:DD:EE:FF`) segue como alternativa.
  Reproduzível via AUR `rtl8761bu-firmware` (instala em
  `/usr/lib/firmware/updates/rtl_bt/`) — **ainda não instalado como pacote**,
  override manual ativo; validar persistência após reboot.
  O bar/Quickshell usa `Bluetooth.defaultAdapter` = primeiro adaptador
  adicionado (`hci0` = MediaTek), enquanto `bluetoothctl`/`omarchy bluetooth`
  usavam o Realtek como default; por isso o painel achava o fone (HUAWEI
  FreeClip 2, `AA:BB:CC:DD:EE:FF`) no MediaTek mas o Pair via CLI falhava (device
  não existia no Realtek). Solução aplicada: regra udev
  `/etc/udev/rules.d/60-disable-onboard-bluetooth.rules` com
  `ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="13d3", ATTR{idProduct}=="3563", ATTR{authorized}="0"`
  (mais `echo 0 > /sys/bus/usb/devices/1-5/authorized`); agora só existe o
  Realtek como controlador (hci4), painel e CLI alinhados. Reproduzir em
  máquina nova com o arquivo versionado em `config/udev/60-disable-onboard-bluetooth.rules`.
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
  no helper Python (stdlib) `config/local/bin/rnicola-aircon` (→
  `~/.local/bin/rnicola-aircon`): API oficial ThinQ Connect
  `https://api-aic.lgthinq.com` (BR), headers `Bearer`, `x-country`,
  `x-client-id`, `x-message-id`, `x-api-key`, `x-service-phase`; comandos
  `validate|devices|status|profile|state|control` com cache em
  `~/.local/state/omarchy/aircon/`. O segredo fica **fora do git** em
  `~/.config/omarchy/aircon/token` (0600) + `client-id` persistente.
  **Setup:** step manual `aircon` do `rn-setup`
  (`rn-setup apply --only aircon`), que chama `rnicola-aircon-token` (PAT).
  **Só API oficial (decisão do usuário, 2026-12-25):** a API do app da LG teria
  as 6 posições da pá, mas foi descartada: o login deu "Blocked ID" e há
  relatos de bloqueio de 24 h por uso automatizado, às vezes também no app do
  celular (ollo69/ha-smartthinq-sensors#960). Não tentar de novo sem o usuário
  pedir. Alternativa citada para ▲/▼: emissor infravermelho por cômodo. Textos
  sempre em português (`i18n/en.json` é o fallback e está em pt de propósito).
  Nomes dos aparelhos vêm do app da LG; não sobrescrever no plugin.
- **Barra vertical (desktop, 2026-12-20):** o clone `rnicola.bar` agora vive
  no Dotfiles (`config/omarchy/plugins/rnicola.bar` → `~/.config/omarchy/plugins/rnicola.bar`)
  e carrega os overrides: auto-hide da barra no monitor TV (LG) quando há
  janela no workspace ativo, e suporte genérico a `hoverReveal: true` por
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
  `AA:BB:CC:DD:EE:FF`, AAC/A2DP, auto-connect) fica no bond do BlueZ em
  `/var/lib/bluetooth` e é feito uma vez pelo painel/`omarchy bluetooth pair`,
  não vai para o Dotfiles.
- **Um único repositório** (`rmnicola/Dotfiles`), começando do Omarchy atual
  e trazendo só o que fizer falta da config antiga.
- **XDG-first:** manter o home com `~/.config`, `~/.local`, `~/.cache` e o
  mínimo de exceções documentadas em `xdg-exceptions.txt`. Nada novo solto no
  home; configs vão em `config/` e são linkados via `links.manifest`.
- **Zsh:** sim, é o shell principal. `ZDOTDIR` via `/etc/zsh/zshenv` apontando
  para `~/.config/zsh`; histórico em `~/.local/state/zsh/history`; cache de
  completions em `~/.cache/zsh`. Quando o Zsh estiver configurado, remover
  `.bashrc`, `.bash_profile` e `.bash_logout` do home; o pacote `bash`
  continua instalado como dependência do Omarchy/scripts (`/usr/bin/bash`).
- **TLP:** não usar por enquanto; ficar com o gerenciamento nativo do Omarchy.
- **Waybar/Walker:** abandonados; usar o shell/menu novos do Omarchy
  (Quickshell).
- **Terminal:** decidir e portar a configuração do terminal que o usuário usa
  (o repo antigo tem Alacritty e Ghostty; Omarchy atual usa `foot` por padrão).
- **Starship:** prompt importante; config antiga em `starship/starship.toml`
  na `main`; `STARSHIP_CONFIG` já aponta para
  `$XDG_CONFIG_HOME/starship/starship.toml`.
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
- **RN-pad no ar (2026-12-20):** repo público `rmnicola/rn-pad` (código, `config.example.json` sanitizado — MAC placeholder, sem segredos) + release `v0.1.0` com binário `rn-pad-linux-x86_64` + sha256 (`scripts/release.sh` republica). Serviço systemd do usuário roda `~/.local/bin/rn-pad`. Encodado nos Dotfiles: `config/rn-pad/` (config com MAC placeholder — preencher o MAC real da TV na máquina), `config/local/bin/rn-pad-steam{,-audio}`, `config/systemd/user/rn-pad.service`, `config/hypr/{monitors,looknfeel}.lua` (10-bit SDR, regra da layer do OSK; monitor por porta `DP-1`, sem serial) e `config/foot/foot.ini` (alpha 0.85 p/ blur do terminal). Falta o módulo de setup que baixa o binário do release (etapa `apps` do rn-setup).
- **Apps de chat (2026-12-21):** instalados via módulo `apps` do `setup.sh` (download dos `.pkg.tar.zst` dos releases oficiais do GitHub para `~/.local`, sem root): **Yapfast** (Discord em Rust, provisório — o cliente oficial em Rust "Phoenix" estava em acesso antecipado Nitro; quando liberar geral, trocar o download no módulo) e **ZapFast** (`crmne/zapfast`, WhatsApp em Rust). Atalhos: `Super+Shift+D` = Discord, `Super+Shift+Z` = ZapFast (`config/hypr/bindings.lua`). **Notificações desktop de WhatsApp/Discord desligadas nos apps:** ZapFast com `notifications: false` + sons `message_sound`/`mention_sound: none` e `group_sounds: false` no settings (hook `99-rn-pad-chat-theme` força `notifications`/`notification_content`; os sons foram desligados direto no settings — token válido é `none`, `off` derruba o arquivo pro default); Yapfast pela UI do app. Um clone `rnicola.notifications` com filtro no daemon foi testado e removido a pedido do usuário (estoque `omarchy.notifications` restaurado); pra recriar: `omarchy plugin clone omarchy.notifications` + descarte no topo de `handleNotification`.
- Módulo `zsh`:
  - Pacotes já instalados no sistema via pkexec (com autorização): `zsh`,
    `zsh-syntax-highlighting`, `zsh-completions`.
  - Config Zsh adaptada em `config/zsh/` (XDG, histórico/cache fora do home,
    sem hardcode de `/home/rnicola`, plugins via pacotes do sistema).
  - Ainda **pendente**: escrever o bloco `ZDOTDIR` em `/etc/zsh/zshenv`
    (precisa de root), remover/backupear `.bashrc`, `.bash_profile`,
    `.bash_logout` e rodar `chsh -s /usr/bin/zsh rnicola`. A última tentativa
    de pkexec foi cancelada pelo usuário; shell padrão ainda é bash.
  - Testes `./tests/run.sh` passam 7/7; `zsh -n` passa em todos os arquivos.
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
  como permanente pelo usuário e registrado na lista de apps acima. A etapa
  `apps` do `rn-setup` ainda não foi codificada — até lá, vale o registro
  nesta skill como manifesto provisório (reproduzir com
  `omarchy pkg add qbittorrent`).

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
