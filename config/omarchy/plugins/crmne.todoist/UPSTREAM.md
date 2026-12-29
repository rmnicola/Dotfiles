# Upstream do vendor — Todoist (OmaTasks)

- **Repo:** https://github.com/crmne/omatasks.git
- **Versão pinada:** v1.6.0 (`manifest.json` do vendor)
- **Commit upstream:** `6798a88264b91895f3f99598c735ce3d67ead5d5`
  (HEAD do clone em ~/.config/omarchy/plugins/crmne.todoist, `v1.6.0-2-g6798a88`)
- **Vendor inicial neste repo:** `1369ebe` (2026-12-29)
- **Excluído do vendor:** `.git/`, `screenshots/`, `preview.png`,
  `preview-quick-add.png` (imagens), `.github/`, `tests/`, `tools/`,
  `AGENTS.md`, `.coderabbit.yaml`, `renovate.json` (dev/CI/notas; não são
  copiados pelo `install` do plugin e os fixtures de teste disparam o
  check_secrets do repo)

## Patches locais (commits neste repo depois do vendor)

- Nenhum. Runtime idêntico ao upstream 6798a88 (só entram os arquivos que o
  `install` do plugin copia e a documentação).

O token e as preferências vivem em `~/.config/omarchy-todoist/` (fora do
plugin): `token` nunca versiona; `views.json` tem seed em
`config/omarchy-todoist/views.json` (copy-if-absent na step `links`).

Ao atualizar o vendor: diff contra o novo commit upstream, excluir os mesmos
caminhos de novo e atualizar esta nota.
