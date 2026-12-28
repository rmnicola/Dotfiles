# Upstream do vendor — Gravity

- **Repo:** https://github.com/mahziyarng98/omarchy-gravity.git
- **Versão pinada:** v1.3.0 (`manifest.json` do vendor)
- **Commit upstream:** `48d5d858aeadaf0c3e00931b6d9749e89af91222`
  (tag anotada `v1.3.0` = `0feb1a1e9156e842015968b1c7d516ca27f04643`;
  conferido com `git ls-remote` e diff contra clone da tag)
- **Vendor inicial neste repo:** `e6b664f` (2026-12-28)
- **Excluído do vendor:** `preview.png` (só do upstream)

## Patches locais (commits neste repo depois do vendor)

A lista completa é `git log e6b664f..HEAD -- .` neste diretório. Em resumo:

- `7b969d0` — widget invisível na bar (slot 0x0); gravity abre no cursor,
  ícones tematizados locais.
- `c7d6309` — ícones locais primeiro; clique direito no chip ignora o app
  para sempre.
- `564e705` — abre no cursor + ícones tematizados (cache-bust por
  abertura); plume+gravity fora da bar (IPC no service, só `plugins[]`).
- `05fa264`, `c906d81`, `01340c8`, `6f92caa`, `f5d72f2` — snappiness,
  menu Lock/Hide, órbita 60 s/volta, camadas/scrim.
- `17a7f7f` — janela gamescope resolve pro app real; atalho `rungameid`
  rankeável. Diretório `scripts/` (`gamescope_app.py`, `ignore_app.py`,
  `toggle_pinned.py`) é **adicionado localmente**, não existe upstream.
- `ac82c0c`, `1f757c9`, `ed619b5`, `14a2da8`, `f775f1d`, `41d10aa` —
  rebuild do índice de ícones (debounce/carimbo/polling de 3 s) e
  snappiness de abertura.

Ao atualizar o vendor: diff contra a nova tag upstream preservando estes
patches, excluir `preview.png` de novo e atualizar esta nota.
