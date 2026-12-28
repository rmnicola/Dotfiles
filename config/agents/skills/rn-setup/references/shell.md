# Shell, terminal e XDG

## Zsh (shell de login)
- **Zsh é o login shell** (decisão do usuário, 2026-12-25). Funciona pelo
  shim versionado `config/home/.zshenv` → `~/.zshenv` (step `links`):
  exporta `ZDOTDIR=~/.config/zsh` e **sources** o `.zshenv` de lá (o Zsh não
  o faria sozinho depois do `ZDOTDIR` setado). A config completa fica em
  `config/zsh/`; pacotes `zsh`, `zsh-syntax-highlighting`,
  `zsh-completions` vêm pela step `apps`.
- O único passo manual é `chsh -s /usr/bin/zsh` (sem TTY o agente não tem
  como pedir a senha). Bash permanece como fallback; reverter com
  `chsh -s /usr/bin/bash`.
- **Não fazer:** rodar o módulo legado `setup/modules/zsh.sh`; gerenciar
  `/etc/zsh/zshenv`; remover `.bashrc`/`.bash_profile`.

## Starship e prompt
- Config em `config/starship/starship.toml`, apontada por `STARSHIP_CONFIG`
  em `config/uwsm/env.d/20-user` (ambiente compartilhado da sessão UWSM e do
  Zsh via `.zshenv`).

## Terminal, Neovim, Zellij
- Terminal atual: **foot** (config versionada `config/foot/foot.ini`, com
  vidro alpha 0.85 — ver desktop-ui.md). Alacritty/Ghostty são do repo antigo.
- Neovim: básico por enquanto, não portar a config antiga agora.
- Zellij: segurado por enquanto.

## Decisões negativas (não ressuscitar sem motivo novo)
- **Sem TLP** — gerenciamento nativo do Omarchy.
- **Sem Waybar/Walker** — shell/menu novos do Omarchy (Quickshell).
- **Não limpar** os diretórios de agentes existentes (`.agents`, `.claude`,
  `.codex`, `.gemini`, `.hermes`, `.pi`…): o usuário pode usar outros
  harnesses. Ficam como exceções XDG documentadas.

## XDG
- Home limpo: `~/.config`, `~/.local`, `~/.cache` + exceções em
  `xdg-exceptions.txt` (`.agents`, `.claude(.json)`, `.codex`, `.gemini`,
  `.hermes`, `.pi`, `.pki`, `.ssh`, `.steam*`, `.XCompose`).
  Nada novo solto no home; config vai pra `config/` e linka via manifesto.
- Ambiente da sessão (UWSM) e do Zsh: `config/uwsm/env.d/20-user`.
  `EDITOR`/`VISUAL`/`BROWSER`/`TERMINAL` ficam com o Omarchy
  (`omarchy default …`), nunca sobrescrever nesse arquivo.
- OpenCode: config XDG em `~/.config/opencode`; `cli.json` aceita
  `keybinds`/`leader` (leader `ctrl+x`; `Ctrl+Alt+K` abre o Which-Key).
  Herdr (`/usr/bin/herdr`, `Super+Ctrl+Return`) e Tmux (`Super+Alt+Return`,
  sessão Work) coexistem com o serviço OpenCode (PTY daemon próprio).
