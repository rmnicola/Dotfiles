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
  (`rn-agenda-contas --padrao Inteli` define a conta padrão). A sincronização
  usa `write: false`: eventos existentes não são editados pelo painel; o campo
  **“Novo…”** abre um evento preenchido no Google Agenda direcionado à conta
  padrão (eventos também podem ser criados no Evolution). Busca 365 dias à frente.
  `calendar-sync.json` e `~/.config/evolution` nunca vão pro git.
- Máquina nova: `rn-setup apply --only links,calendar`. O plugin é
  **pinado** (`PluginCommit` no rn-setup, hoje `3184334` = manifest
  0.10.2): o `plugin add` clona o HEAD e a step faz checkout do pin.
  Atualizar = revisar o novo commit upstream, mudar `PluginCommit` e
  re-aplicar — **não** usar `omarchy plugin update` (move pra além do
  pin) — e conferir que não duplicou o relógio.

## Workspaces
- Kanji um–dez no clone `rnicola.workspaces` (só os dez kanji, fonte Zen
  Maru Gothic Bold dentro do plugin); workspace ativo mantém a forma do
  layout. Botão de menu é o `rnicola.menu` (ensō no lugar do logo).
- **Por número:** monitor = slots 1–10, TV = 11–20. “Workspace 3” dita pelo
  usuário = a da tela em uso (na TV, id 13). Em comandos usar
  `o.workspaces.focus(3)`, nunca o id cru.
- **Pendente:** a rede de proteção em `config/hypr/apps.lua` (janela que abre
  numa workspace de tela desligada vai pra de mesmo número na tela em uso,
  follow só se era a ativa) **não está no arquivo commitado** — existe só
  como WIP local não-commitado, ainda não promovido. Até lá, compilações e
  comandos seguem com `o.workspaces.focus(n)` (nunca id cru).

## Launcher e dock
- Clone `rnicola.dock` (service+menu com stub pra capability `appLibrary`);
  `shell.json` com `plugins: rnicola.dock` e `omarchy.dock` desabilitado.
- Ocultar apps: `omarchy-launcher-hide <id>` adiciona o id a
  `launcher.hides` **e** grava `NoDisplay=true` numa cópia local do
  `.desktop` em `~/.local/share/applications` — some do grid **e** do
  AppLibrary/busca (`Super+Space`). `--unhide <id>` desfaz os dois. No grid:
  botão direito → Hide/Unhide; botão direito na área vazia → **Show Hidden**
  (re-escaneia entradas `NoDisplay` e volta ao normal ao fechar).
  Máquina nova: o manifesto reproduz a lista, mas não executa o helper —
  gerar as cópias locais é passo manual/pendência do setup.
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

## Fragilidades em updates do Omarchy
Sintoma → primeiro lugar quando um update quebrar algo:
- Bar/painéis somem ou erro de QML no log: API de plugin do shell
  (BarWidget/Service/PanelWindow/DesktopEntries/appLibrary) — clones
  `rnicola.*` e Gravity; conferir `/usr/share/omarchy/shell` e o
  `UPSTREAM.md` de cada plugin vendorizado.
- Ícones fora do tema: layout de `~/.local/state/omarchy/current/`
  (`icons/`, `theme/colors.toml`), hooks `theme-set.d` (98-app-icons) e
  o gerador — launcher resolve ao vivo, Gravity usa índice próprio.
- `shell.json` muda layout/settings sozinho: schema/migrations do shell;
  o seed é copy-seed (links não sobrescreve divergente) — conferir live
  vs seed antes de culpar o plugin.
- Atalhos param de responder: API Lua do Hyprland (`o.bind`/`hl.unbind`/
  `o.window` em `config/hypr/*.lua`) e binds via `hyprctl eval` (Todoist).
- Hide/Show Hidden quebra: mecanismo do launcher (cópias `.desktop`
  `NoDisplay` + scan do dock clone).
- `rn-setup` falha num passo: CLI `omarchy-*` usada pelo step
  (`pkg`/`plugin add`/`install`) renomeada — grepar o step antes de
  culpar o pacote.
- Boot/tela/TV errados: drop-ins de cmdline do limine (step `tpm`) e
  `monitors.lua` (flag `use_tv` em `$XDG_RUNTIME_DIR`).
- Pacote some/renomeia: apps.md (AURs provisórios de chat; Quill manual
  com self-update).
