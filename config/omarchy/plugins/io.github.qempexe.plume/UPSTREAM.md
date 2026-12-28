# Upstream do vendor — Plume

- **Repo:** https://github.com/qempexe/omarchy-plume.git
- **Versão pinada:** v1.1.3 (`manifest.json` do vendor)
- **Commit upstream:** `7f061dc3f7c4a470e32ee29d9360eb0c7fbc1f09`
  (tag `v1.1.3`, também HEAD do repo; conferido com `git ls-remote` e
  diff contra clone da tag)
- **Vendor inicial neste repo:** `ef0343c` (2026-12-28)
- **Excluído do vendor:** `preview.png`, `screenshots/` (só do upstream)

## Patches locais (commits neste repo depois do vendor)

- `7b969d0` — widget invisível na bar (slot 0x0 em `qml/BarWidget.qml`);
  painel só sob demanda via terminal, sem botão permanente na bar.

É o único desvio de código em relação à tag: o restante do vendor é
idêntico ao upstream v1.1.3 (diff conferido na auditoria de 2026-12-28).

Ao atualizar o vendor: diff contra a nova tag upstream preservando este
patch, excluir `preview.png`/`screenshots/` de novo e atualizar esta nota.
