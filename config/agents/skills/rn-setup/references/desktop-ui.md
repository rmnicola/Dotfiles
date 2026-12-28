# Desktop/UI — bar, launcher, telas

## Barra vertical (clone `rnicola.bar`)
- Fica no Dotfiles e carrega: auto-hide no monitor da TV com janela (encostar
  na borda direita ou trocar de workspace por 2s traz de volta, **empurrando**
  as janelas; em fullscreen não aparece) e `hoverReveal: true` **genérico
  por widget** no `shell.json` (grupo abre junto, hold de 120ms; painel
  aberto mantém o grupo visível).
- Abaixo do relógio (`centerEnd`): elsewhen + weather + System Updates
  (ver apps.md), todos hoverReveal.

## Relógio e calendário
- Widget `rnicola.clock` no lugar do `omarchy.clock`: desenha só o rótulo
  vertical (Adwaita Sans, `NativeRendering` sempre — outros modos entortam
  o negrito) e herda do plugin terceiro `tmn73.calendar` (instalado, **não
  habilitado** — habilitar põe um segundo relógio). Clique direito cicla os
  5 desenhos escolhidos e guarda `face` no shell.json.
- Agendas via Evolution (backend eds; o Inteli não oferece o endereço
  secreto iCal). Setup manual: `rn-agenda-contas` + login no Evolution
  (`rn-agenda-contas --padrao Inteli` define a conta padrão). Painel é só
  leitura (criar evento na janela do Evolution); busca 365 dias à frente.
  `calendar-sync.json` e `~/.config/evolution` nunca vão pro git.
- Máquina nova: `rn-setup apply --only links,calendar`. Atualizar o
  tmn73.calendar com `omarchy plugin update tmn73.calendar` e conferir que
  não duplicou o relógio.

## Workspaces
- Kanji um–dez no clone `rnicola.workspaces` (só os dez kanji, fonte Zen
  Maru Gothic Bold dentro do plugin); workspace ativo mantém a forma do
  layout. Botão de menu é o `rnicola.menu` (ensō no lugar do logo).
- **Por número:** monitor = slots 1–10, TV = 11–20. “Workspace 3” dita pelo
  usuário = a da tela em uso (na TV, id 13). Em comandos usar
  `o.workspaces.focus(3)`, nunca o id cru.
- Rede de proteção em `config/hypr/apps.lua`: janela que abre numa workspace
  de tela desligada vai pra de mesmo número na tela em uso (follow só se era
  a ativa). Testado na TV (4→14; 15 não muda).

## Launcher e dock
- Clone `rnicola.dock` (service+menu com stub pra capability `appLibrary`);
  `shell.json` com `plugins: rnicola.dock` e `omarchy.dock` desabilitado.
- Ocultar apps: arquivo `~/.config/omarchy/launcher.hides` (um id por linha)
  filtrado pelo `AppGrid.qml`, com item Hide no clique direito;
  `omarchy-launcher-hide <id>` / `--unhide <id>` mexe sem quebrar o symlink.
  Show Hidden: clique direito na área vazia da grade mostra os ocultos
  (some ao fechar); clique direito num oculto = Unhide. A busca
  `Super+Space` (omarchy.menu) **não** aplica essa lista.
- A prateleira do dock fica desligada (`dock.visibility: off`); na prática
  o clone ignora o shellConfig terceiro — ver `Dock.qml` no plugin (sem
  config exposta, visibility cai pra off).

## Telas e janelas
- Regras de output vivem em `config/hypr/monitors.lua` (fonte única; o
  rn-pad-tv só liga/desliga e migra). Ver rn-pad.md.
- Foot: vidro só no terminal (`alpha=0.85` em colors-dark/light do
  `foot.ini` versionado); blur global do Omarchy intocado pras outras janelas.
- Browser sempre opaco: regra `o.window` de opacidade 1.0 re-assertada no
  `config.reloaded` do `looknfeel.lua` (a regra direta era sobreposta pelo
  toggle glassy carregado depois).
- Games: nada de esconder janela automaticamente — o usuário escolhe pelo
  Hide do launcher.

## Notificações
Daemon stock (`omarchy.notifications`). A regra vigente é nos apps de chat
(notification/sound off) — ver apps.md. Não há lista de bloqueio por app no
shell; nada de clone de notificações (testado e removido a pedido).
