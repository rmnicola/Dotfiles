# Setup — engine, etapas e limpeza

## Engine oficial: Go, nunca Bash

- O motor oficial é o binário **`rn-setup`** (repo `rmnicola/rn-setup`, clone
  em `~/Documents/rn-setup`): steps em `internal/steps/<id>`, registradas em
  `steps.go`. TUI (Bubble Tea) e CLI de agente (`list/plan/apply/verify/status`,
  `--json` — um JSON único por invocação —, sem prompts) sobre o mesmo motor.
- **O `setup.sh` em Bash foi removido (2026-12-25) a pedido do usuário. Nunca
  recriar nem estender setup em Bash no Dotfiles.** Os módulos legados em
  `setup/` estão aposentados (só histórico/testes); passo novo é step Go.
- Ordem: a de `internal/steps/steps.go` (`rn-setup list`): tpm → openrgb →
  keyboard → hardware → cleanup → links → apps → calendar → bitwarden →
  aircon. `links` antes de `apps` de propósito (o rn-pad depende da unit
  linkada). Não há step `zsh` (pacotes em `apps`, config em `links`);
  `verify` é subcomando. Steps checam estado e pulam o que já está feito.
- Root agrupado: uma única autorização por módulo/execução sempre que
  possível (alvo: mínimo de senhas). Sem terminal: falta de privilégio
  vira `root_required` com o comando exato; etapa que exige uma pessoa
  (TTY/senha) vira `manual_required`. Nunca prompt automático.
  TPM/LUKS no fluxo padrão **só no desktop**: com
  `RN_SETUP_PROFILE=laptop` a step `tpm` é pulada (LUKS pede senha a
  cada boot) e a `hardware` não instala a regra que desabilita o
  Bluetooth onboard. O perfil viaja no argv de root da `hardware`.
- Versões de apps/binários das steps: **sempre latest** (nada fixado).
  Plugins de shell vendorados ficam **pinados** até atualização explícita
  e revisada.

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

Passo a passo na seção "New machine" do README do Dotfiles. Para uso
humano, rodar `rn-setup` (TUI). Em agente: começar com `rn-setup plan
--json` e aplicar por step; `--yes` só após revisar as ações destrutivas
(ex.: gate de confirmação do cleanup). Passos que pedem senha/TTY
(`chsh`, enroll TPM, AUR interativo, logins) ficam no terminal do usuário.
