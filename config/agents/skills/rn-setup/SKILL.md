---
name: rn-setup
description: >
  Setup pessoal do Rodrigo no Omarchy (desktop e laptop): dotfiles, rn-setup,
  pós-instalação, pacotes, branches. Use também para mudar ou diagnosticar:
  rn-pad/controle, TV e troca de tela, descanso de tela, barra, relógio/agenda,
  workspaces, launcher, Zsh, Starship, foot, teclado/keyd, mouse, Bluetooth,
  TPM/LUKS, GPU/LACT, Firefox, Jellyfin/MPV Shim, Hydra, WhatsApp/Discord/Telegram,
  ar-condicionado. Some-se à skill omarchy: ela diz como o Omarchy funciona;
  esta, o que o usuário decidiu e onde versionar.
---

# rn-setup — configuração pessoal no Omarchy

## Contexto
- Máquinas: **desktop** (atual) e **laptop** (futura); base comum + overrides
  por branch (`main` = referência antiga, `desktop` = trabalho atual).
- Base: Omarchy 4.6.1 (Hyprland em Lua, shell Quickshell via
  `~/.config/omarchy/shell.json`). Objetivo: setup pós-instalação rápido,
  reproduzível e XDG-first num repo único de dotfiles.

## Regras
Regras permanentes de sessão (testar antes, sudo, core×efêmero, ritual)
moram no **AGENTS.md global** — valem carregando esta skill ou não.
Específico deste setup:
- Branch da máquina (`desktop`); base comum separada pra promoção à `main`.
- Segredo e estado de runtime nunca vão pro repo (ele é **público** e o
  histórico é permanente — remover do HEAD não apaga do histórico).
- Sem TTY: falta de privilégio vira `root_required` (com o comando exato);
  etapa que exige uma pessoa vira `manual_required`. Nunca prompt automático.

## Engine de setup: Go (nunca Bash)
- O `setup.sh` em Bash foi **removido** — não recriar nem estender setup em
  Bash no Dotfiles; os módulos legados em `setup/` são só histórico/testes.
- Motor oficial: binário **`rn-setup`** (repo `rmnicola/rn-setup`, steps em
  `internal/steps/<id>`), TUI humana + CLI de agente (`list/plan/apply/
  verify/status`, `--json`, sem prompts). Root agrupado por módulo/execução.
- Ordem: a de `internal/steps/steps.go` (`rn-setup list`):
  tpm → openrgb → keyboard → hardware → cleanup → links → apps → calendar →
  bitwarden → aircon. `links` vem antes de `apps` de propósito (o rn-pad
  depende da unit linkada). Não há step `zsh` (pacotes em `apps`, config em
  `links`); `verify` é subcomando, não etapa.
- Binário: `rn-setup` em `~/.local/bin` (build do repo acima). Se faltar:
  `cd ~/Documents/rn-setup && go build -o ~/.local/bin/rn-setup ./cmd/rn-setup`.
  `list`/`plan`/`verify`/`status` só leem.
- Máquina nova: seção "New machine" do README do Dotfiles (fluxo humano =
  TUI; em agente, `plan --json` e aplicar por step — `--yes` só após
  revisar as ações destrutivas, ex.: gate do cleanup).

## Fontes de verdade (uma casa por fato)
| Fato | Casa canônica |
|---|---|
| Configs/links | `Dotfiles/config/` + `links.manifest` |
| Pacotes/apps | manifesto da step `apps` do rn-setup |
| Etapas/verificação | steps em `~/Documents/rn-setup/internal/steps/` |
| Chords/display/rest | `config/rn-pad/config.json` + `references/rn-pad.md` |
| Decisão durável não evidente no código | `references/<tópico>.md` (abaixo) |
| Investigação/sessão em aberto | nota local (abaixo), nunca aqui |

## Comandos comuns
- `rn-setup apply --only <step>` / `rn-setup verify --only <step>` / `status`
- `./tests/run.sh` (Dotfiles) — inclui `check_secrets.py` + `check_knowledge.py`

## Referências (leia só quando o assunto aparecer)
Índice por gatilho — o resto desta skill não duplica o conteúdo delas:
- **TPM, kernel, GPU/LACT, pstore, Bluetooth, periféricos** → `references/hw-desktop.md`
- **rn-pad, chords, TV/display, descanso, OSK, rumble** → `references/rn-pad.md`
- **apps, Firefox, chat (AUR), Quill, Jellyfin, Hydra, Plume, System Updates** → `references/apps.md`
- **bar, relógio/calendário, workspaces, launcher/dock, foot, browser** → `references/desktop-ui.md`
- **ar-condicionado LG** → `references/aircon.md`
- **Zsh, shell, Starship, Neovim, OpenCode, XDG, agentes** → `references/shell.md`
- **cleanup, steps, branches, máquina nova** → `references/setup.md`

## Notas locais (efêmero, fora do git)
- Raiz: `~/.local/share/agent-notes/` — `topicos/<tema>.md` (um por assunto,
  reescrito no lugar), `sessoes/<data>-<slug>.md` (uma por sessão),
  `arquivo/` (cópias pré-curadoria). Evidências brutas em `~/Work/<tema>-<data>/`;
  a nota só aponta pra elas.
- Formato de tópico: frontmatter `status: aberto|resolvido`,
  `maquina:`, `atualizado:`, `promover: nao|<destino>` + Situação ·
  Evidência (caminhos) · Próximo passo. Máx. ~60 linhas; sem índice manual
  (busca: `rg '^status: aberto' ~/.local/share/agent-notes/topicos`).
- Backup: a definir (repo privado/rsync) **quando portar de máquina** —
  hoje é só local. Memória de harness é cache, nunca fonte única.
- Fim de sessão: `git status` → propõe commit só do core próprio testado →
  grava nota local do que se perderia → descarta o resto. Nunca
  `stash`/`clean`/`add -A` na árvore compartilhada.

## Limites desta skill (travados nos testes)
- Esta página: máx. **200 linhas / 16 KiB** (alvo ~150). Cada `references/*.md`:
  máx. **200 linhas** (alvo ~120). `AGENTS.md`: máx. **60 linhas**.
- Decisão superada é **substituída no lugar** (no máximo uma linha
  “Não fazer: …” pra não ressuscitar a antiga). Nunca entram: logs,
  forense/medições, notas de sessão em curso, estado de migração,
  contagens de teste, segredos ou identificadores de máquina.
- Verificação: `python3 tests/check_knowledge.py` (no `./tests/run.sh`).
