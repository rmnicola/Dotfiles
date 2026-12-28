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
- Máquinas: **desktop** (atual) e **laptop** (futura); base comum + overrides
  por branch (`main` = referência antiga, `desktop` = trabalho atual).
- Base: Omarchy 4.6.1 (Hyprland em Lua, shell Quickshell via
  `~/.config/omarchy/shell.json`). Objetivo: setup pós-instalação rápido,
  reproduzível e XDG-first num repo único de dotfiles.

## Regras (resumo — texto completo no AGENTS.md)
1. Testar na máquina antes de declarar pronto; depois tornar reproduzível.
2. **Core versionado, efêmero não.** Default é não commitar: investigação,
   medição e WIP de sessão vão pra nota local (abaixo), nunca pro repo.
   Promover só o que uma máquina nova precisa pra ficar igual.
3. Nada de senha surpresa: `sudo`/`pkexec`/diálogo só com explicação
   prévia do comando exato + autorização explícita. Sem TTY, o setup
   devolve `manual_required` em vez de prompt automático.
4. Branch da máquina (`desktop`); base comum separada pra promoção à `main`.
5. Segredo e estado de runtime nunca vão pro repo (ele é **público** e o
   histórico é permanente — remover do HEAD não apaga do histórico).

## Engine de setup: Go (nunca Bash)
- O `setup.sh` em Bash foi **removido** — não recriar nem estender setup em
  Bash no Dotfiles; os módulos legados em `setup/` são só histórico/testes.
- Motor oficial: binário **`rn-setup`** (repo `rmnicola/rn-setup`, steps em
  `internal/steps/<id>`), TUI humana + CLI de agente (`list/plan/apply/
  verify/status`, `--json`, sem prompts). Root agrupado por módulo/execução.
- Ordem: hardware → cleanup → apps → links → zsh → verify.
- Máquina nova: seção "New machine" do README do Dotfiles.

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
- **apps, Firefox, chat (AUR), Quill, Kodi, Hydra, Plume, System Updates** → `references/apps.md`
- **bar, relógio/calendário, workspaces, launcher/dock, foot, browser** → `references/desktop-ui.md`
- **ar-condicionado LG** → `references/aircon.md`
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
