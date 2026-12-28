# Upstream do vendor — System Updates

- **Repo:** https://github.com/JJDizz1L/dizziee.system-updates.git
- **Versão pinada:** v1.5.0 (`manifest.json` do vendor; o repo não tem tags)
- **Commit upstream:** `42e0bab4373b08ec0f248b0df8ac4aaddcc13330`
  (HEAD do repo na data do vendor; conferido com `git ls-remote` e diff
  contra clone — fora os patches abaixo e os itens excluídos, a árvore é
  idêntica)
- **Vendor inicial neste repo:** `595f4c4` (2026-12-28)
- **Excluído do vendor:** `docs/`, `preview.png` (só do upstream)

## Patches locais (commits neste repo depois do vendor)

Ambos só em `Panel.qml`:

- `78894dc` — updates em terminal flutuante centrado
  (`omarchy-launch-floating-terminal-with-presentation`), igual ao updater
  do Omarchy.
- `093ff8a` — updates sem prompts extras (`--noconfirm`/`-y`; só a senha do
  sudo).

Ao atualizar o vendor: diff contra o novo HEAD upstream preservando estes
patches, excluir `docs/`/`preview.png` de novo e atualizar esta nota com o
novo commit.
