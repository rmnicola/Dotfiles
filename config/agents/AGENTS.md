<!-- Your instructions for every coding agent. Omarchy links this file into each agent harness (Claude Code, Codex, Pi, OpenCode, and the rest), so what you write here applies to all of them. -->

## Regra geral: testar primeiro, tornar reproduzível

- Toda mudança deve ser testada antes de ser considerada pronta. Se ainda não foi testada ou não é reproduzível, diga isso explicitamente.
- Mudança que funciona vira reproduzível para setup novo: script versionado, arquivo de configuração nos dotfiles, hook do sistema, pacote ou passo documentado — nunca só alteração manual solta. Ao concluir, informe onde está o artefato reproduzível e como aplicá-lo numa máquina nova.
- **Exceção efêmera:** investigação, medição, forense e WIP de sessão **não** viram commit. Vão para nota local em `~/.local/share/agent-notes/topicos/<tema>.md` (status: aberto, próximo passo concreto) ou `sessoes/<data>-<slug>.md`; evidência bruta em `~/Work/<tema>-<data>/`. Default é não versionar — promova só o que uma máquina nova precisa para ficar igual.
- Fim de sessão: `git status` → separe o que **você** mudou → proponha commit só do core próprio e testado (com caminhos) → grava nota local do que se perderia. Mudança que não é sua: não toque, apenas relate. Desfaça só o que você criou, arquivo por arquivo, com confirmação explícita. Nunca `git stash`, `clean`, `reset --hard`, `restore .`, `checkout -- .` ou `add -A` na working tree compartilhada.
- Repo de dotfiles é **público** e o histórico é permanente: segredo, estado de runtime e identificador de máquina nunca entram (nem transitoriamente).

## Senha: nunca surpresa

- Nunca rode `sudo`/`pkexec` ou qualquer coisa que abra pedido de senha/diálogo sem explicar antes o comando exato e o motivo e ter autorização explícita do usuário. Quando possível, mostre o comando para ele rodar no terminal dele. Em modo agente, etapa que precisa de root devolve erro estruturado (`manual_required`) com o comando, nunca prompt automático.

## Setup pessoal

- Para qualquer assunto sobre a configuração/setup pessoal (Omarchy, dotfiles, branches, pós-instalação, decisões do sistema), carregue a skill `rn-setup` — e leia só a referência do tópico em questão (`references/`), não tente carregar tudo.
- Trabalhe na branch da máquina (`desktop`/`laptop`); não pushe experimental direto na `main`. Engine de setup é o binário Go `rn-setup` — nunca recriar setup em Bash no Dotfiles.
