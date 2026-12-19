<!-- Your instructions for every coding agent. Omarchy links this file into each agent harness (Claude Code, Codex, Pi, OpenCode, and the rest), so what you write here applies to all of them. -->

## Regra geral: testar primeiro, tornar reproduzível

- Toda mudança neste computador deve ser testada antes de ser considerada pronta; não deixe uma configuração sem verificação de que funciona de fato.
- Depois que uma mudança der certo, transforme-a em algo reproduzível para um setup novo: script versionado, módulo, arquivo de configuração em dotfiles, hook do sistema, pacote ou passo documentado — nunca deixe só a alteração manual solta no sistema.
- Ao concluir uma mudança, informe claramente onde está o artefato reproduzível e como aplicá-lo em uma máquina nova.
- Se algo ainda não foi testado ou ainda não é reproduzível, diga isso explicitamente em vez de apresentar como concluído.
- Para qualquer assunto sobre a minha configuração/setup pessoal (Omarchy, dotfiles, branches, scripts pós-instalação, decisões do sistema), carregue a skill `rn-setup`.
