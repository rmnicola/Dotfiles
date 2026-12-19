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
   o comando para o usuário rodar no terminal dele.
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

- `./setup.sh` deve ser o instalador do sistema pós-instalação do Omarchy,
  composto por etapas/módulos testáveis (com `--dry-run`, idempotência, backup
  de colisões em `~/.local/state/dotfiles/backups/<timestamp>/` e `verify`).
- Cada coisa testada e aprovada vira um passo/módulo ou configuração no repo.
- Etapas planejadas:
  - **Terminal (mais importante):** setup do shell/terminal, começando pelo
    **Zsh**; depois configuração do terminal escolhido e **Starship**.
  - **Aplicações sempre usadas:** listas de pacotes e comandos nativos do
    Omarchy (`omarchy pkg add`, `omarchy pkg aur add`, `omarchy install ...`).
  - **Git:** configuração de nome/e-mail e login GitHub — pode ser um wrapper
    em torno de `omarchy setup git`.
  - **Outros configs:** OpenCode, terminal, Neovim, hooks/Omarchy, overrides
    Hyprland em Lua etc., conforme forem decididos e testados.

## Decisões já tomadas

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
