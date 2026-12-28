# Ar-condicionado LG ThinQ na barra

- Plugin `rnicola.aircon` (shell.json, seção `right`, entre
  `omarchy.agents` e `omarchy.mv7plus`; `omarchy.monitor` está na tray) com
  popup de **um cartão por aparelho**: temperatura do
  ambiente e liga/desliga sempre visíveis; ligado, mostra alvo −/+ e
  Mover/Parar pá; seletor de vento Baixo/Médio/Alto; botão de modo
  (frio → quente → ventilação, com debounce). Ícone vetorial de split com
  sopro só quando algum aparelho está ligado.
- Helper Python (stdlib) `rn-aircon` (`config/local/bin/` → `~/.local/bin`):
  API oficial ThinQ Connect (`https://api-aic.lgthinq.com`, BR), comandos
  validate/devices/status/profile/state/control, cache em
  `~/.local/state/omarchy/aircon/`.
- **Segredo fora do git:** token em `~/.config/omarchy/aircon/token` (0600) +
  `client-id` persistente no mesmo diretório. Setup: step manual `aircon`
  do `rn-setup` (`rn-aircon-token`, PAT).
- **Só API oficial (decisão do usuário):** a API do app da LG exporia as 6
  posições da pá, mas foi descartada — login deu “Blocked ID” e há relatos
  de bloqueio de 24h por uso automatizado (também no app do celular). Não
  tentar de novo sem o usuário pedir. Alternativa futura citada: emissor
  infravermelho por cômodo. Comandos recusados pela API neste modelo
  (`2207 Invalid command error`): apagar visor, `airGuideWind`,
  `mannerWind`, `windStep`; Comfort Air do controle não aparece no estado.
- **Trava de modo (regra do usuário):** nunca um aparelho em frio/desumidificar
  e outro em quente ao mesmo tempo. Trava no helper (`check_modes`, erro
  `MODE_CONFLICT`, estado consultado na hora + lock + `intents.json` pro
  atraso da nuvem); ventilação/automático convivem com os dois. A API recusa
  trocar modo com aparelho desligado (`2304`) — ligar um no modo oposto é
  bloqueado. O controle físico não passa pela trava: o painel só avisa.
- Limite da API: só `rotateUpDown` (oscilar/parar); sem posição fixa da pá.
- Nomes dos aparelhos vêm do app da LG — não sobrescrever no plugin.
  Textos sempre em português. Tema em tons de cinza: ícones claros pela
  forma, não pela cor.
- Depois de editar o plugin, `reloadPlugins` pode manter a versão antiga:
  usar `omarchy restart shell`.
