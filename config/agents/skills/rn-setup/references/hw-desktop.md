# Hardware do desktop

## Kernel e boot
- Kernel **padrão do Omarchy** (não fixar versão; não trocar por
  linux-zen/CachyOS). Bom pra jogos (BORE, ADIOS, PREEMPT_DYNAMIC, NTSYNC).
- **Secure Boot ligado** (systemd-boot, kernel assinado).
- **Log de kernel panic:** `efi_pstore.pstore_disable=0` em
  `/etc/cmdline.d/panic-log.conf` + `systemd-pstore.service`. Após panic,
  olhar `/var/lib/systemd/pstore`. Desfazer:
  `omarchy-boot-cmdline unset panic-log` + `omarchy-boot-rebuild`.

## TPM/LUKS — PCR 7 apenas
- Decisão vigente: selar **só no PCR 7** (`DefaultPCRs = "7"` no rn-setup).
  PCR 9 muda a cada regeneração de initramfs e o PCR 12 mede a cmdline
  (hash de initrd muda a cada kernel) — os dois já quebraram o unlock.
- **Não fazer:** reintroduzir PCR 9 ou 12; hook de re-enroll automático;
  regravar a chave por causa de kernel. A máquina não precisa resistir a
  ataque físico (acesso local só do usuário, Secure Boot autentica o kernel).
- O keyslot de senha permanece como fallback. Enroll manual: o prompt de
  passphrase não tem TTY via agente/pkexec (trava) — rodar no terminal do
  usuário. Stamp por boot não é mais exigido (qualquer boot com
  UUID/PCRs certos vale; rodada root re-testa o token).
- **Laptop:** nada de TPM auto-unlock — LUKS pede senha a cada boot.
  `RN_SETUP_PROFILE=laptop` pula a step `tpm` e a regra de desabilitar o
  Bluetooth onboard (o laptop usa o dele).
- Conferir: `rn-setup verify --only tpm`.

## GPU (LACT) e undervolt
- **−60 mV** (`config/hardware/lact/config.yaml`, cópia de
  `/etc/lact/config.yaml`, instalada à mão porque nomeia a placa exata).
  Não mexer no CO/PBO (decisão do usuário).
- Histórico que importa: −100 mV = `ring timeout`; −80 mV rodou horas mas
  houve kernel panic de causa desconhecida. Crash do PengVIn em `dstorage`
  (26/12) não parece GPU — suspeita CPU/RAM não provada (nota local).

## USB/Bluetooth
- **Dongle Realtek `0bda:a729`:** firmware padrão `0xdfc6d922` quebra o scan
  (`tx timeout`, loop de reset). Fix: `0xddd5c761` versionado em
  `config/hardware/firmware/rtl8761bu_fw.bin`, instalado pela step
  `hardware` em `/usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin`
  (validado no boot atual). O pacote AUR `rtl8761bu-firmware` não é a
  fonte usada.
- **Onboard MediaTek `13d3:3563` desabilitado** via regra udev versionada
  (`config/udev/60-disable-onboard-bluetooth.rules`): painel e CLI alinham
  no Realtek. Pareamento/bond mora em `/var/lib/bluetooth` (nunca versionar).
- **Microfone FreeClip 2 (HFP) não confiável:** problema aberto fora desta
  skill — ver nota local `~/.local/share/agent-notes/topicos/freeclip-mic.md`.

## Periféricos
- **LED RGB:** ASUS TUF GAMING B550M-PLUS WIFI II, AURA `0b05:1939`, via
  `openrgb` (extra). Persistência após boot/suspensão: pendência na nota
  local de migração.
- **Mouse VXE V3** (`373b:10c9`): **sem ATK Control** (removido a pedido);
  tudo pelo ATK HUB oficial via WebHID no navegador (a regra
  `config/udev/60-atk-mouse.rules` dá o uaccess pro hidraw do receptor).
  Fallback evdev: input-remapper/keyd (não configura DPI/polling).
- **Teclado CIDOO QK61:** a step `keyboard` embute a regra no Go
  (`RuleContent` em `internal/steps/keyboard`, uaccess no raw HID com fio
  `36b0:3035`) e a instala em `/etc/udev/rules.d/60-cidoo-qk61.rules` — ela
  **não** lê o arquivo daqui; a cópia versionada em
  `config/udev/60-cidoo-qk61.rules` é a referência e tem de ficar idêntica
  ao `RuleContent`. Não depender do número volátil `hidrawN`; o dongle
  2.4 GHz usa outro PID (`36b0:3002`).
- **keyd:** `config/keyd/default.conf` → `/etc/keyd/default.conf` (step
  `hardware`, junto do pacote e do serviço): CapsLock toque=Esc/segurado=Ctrl; Space segurado =
  `space_layer` (HJKL=setas, Backspace=Delete, acentos). Acentos dependem de
  dead keys: `config/hypr/input.lua` com `kb_layout=us`,
  `kb_variant=intl`, `kb_options=compose:paus`.
- **Vader 4 Pro não acorda da suspensão** (testado: suspend deep, dongle
  `04b4:2412` com Remote Wakeup declarado não gera wake; o teclado acordou
  nesse teste — wake pelo mouse não foi confirmado). Regra udev de wakeup versionada
  (`config/udev/60-flydigi-vader4-wakeup.rules`) — inofensiva, manter.
