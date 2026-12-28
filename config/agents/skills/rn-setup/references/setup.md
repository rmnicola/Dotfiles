# Setup — engine, etapas e limpeza

## Engine oficial: Go, nunca Bash

- O motor oficial é o binário **`rn-setup`** (repo `rmnicola/rn-setup`, clone
  em `~/Documents/rn-setup`): steps em `internal/steps/<id>`, registradas em
  `steps.go`. TUI (Bubble Tea) e CLI de agente (`list/plan/apply/verify/status`,
  `--json`/NDJSON, sem prompts) sobre o mesmo motor.
- **O `setup.sh` em Bash foi removido (2026-12-25) a pedido do usuário. Nunca
  recriar nem estender setup em Bash no Dotfiles.** Os módulos legados em
  `setup/` estão aposentados (só histórico/testes); passo novo é step Go.
- Ordem das etapas: **hardware → cleanup → apps → links → zsh → verify**
  (ordem antiga do Bash; no Go, registry: tpm, openrgb, keyboard, cleanup,
  links, apps). Steps checam o estado e pulam o que já está feito
  (retomável, idempotente).
- Root agrupado: uma única autorização por módulo/execução sempre que
  possível (alvo: mínimo de senhas). Sem terminal, root vira erro
  estruturado (`manual_required`) com o comando exato — nunca prompt
  automático. TPMLUKS no fluxo padrão **só no desktop**; a branch `laptop`
  decide o perfil dela depois.
- Versões de apps/binários: **sempre latest** (nada fixado).

## Branches e promoção

- `desktop` = máquina atual; `laptop` nasce de `main` depois, com overrides
  próprios. `main` guarda a config antiga de referência (worktree em
  `~/Documents/Dotfiles-main`). Commits específicos de máquina ficam fora da
  base comum pra facilitar a promoção futura.

## Cleanup do Omarchy (decisões)

Remover:
- Launchers web em `~/.local/share/applications`: Basecamp, ChatGPT,
  Discord, Google Contacts/Maps/Messages/Photos, HEY, Netflix, Spotify,
  WhatsApp, X, YouTube, Zoom; e o launcher **Game Vibes**.
- Pacotes: `cliamp`, `libreoffice-fresh`, `flowtunes`.

Manter: base do Omarchy inteira, wrappers, launchers de agentes, Activity
Monitor (`btop`), Herdr, `aether`, `pinta`, `obsidian`, `omacut`,
`monologue`, `omacalc`, `omawrite`, `hype`, `signed`, `fantasi` e demais
apps Omarchy não listados. Não criar o marker
`~/.local/state/omarchy/preinstalls-removed` por enquanto.

## Regra ao instalar aplicações (follow-up obrigatório)

1. Instalar pelo método nativo (Omarchy/`pacman`/AUR/bundle oficial).
2. Seguir com o usuário: vira permanente no setup ou é pontual?
3. Registrar no manifesto da step `apps` (ou aqui, enquanto a step não
   cobrir), com idempotência, dry-run e verify.
4. Pontual/temporário: fora do manifesto, registrado como tal.
5. Instalação nunca fica sem decisão registrada — o manifesto do setup é a
   fonte da verdade, não o estado da máquina.

## Máquina nova

Passo a passo na seção "New machine" do README do Dotfiles. Resumo:
configurar o agente → `rn-setup apply` (steps na ordem) → passos manuais
que pedem senha (`chsh`, TPM enroll) no terminal do usuário.
