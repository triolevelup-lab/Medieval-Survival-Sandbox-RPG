# Instruções para o Claude neste projeto

As regras da equipe são as mesmas para o Claude e para o Codex e ficam num arquivo só, o `AGENTS.md`. A linha abaixo
traz esse arquivo inteiro para cá. Leia e siga tudo.

@AGENTS.md

## Só para o Claude

- O agente **`diario-da-equipe`** (`.claude/agents/diario-da-equipe.md`) faz a **abertura** e o **fechamento** de toda
  tarefa (AGENTS.md, seções 3 e 5).
  - Chame-o no **começo**, para saber o que mudou e onde está a versão completa.
  - Chame-o no **fim**, para escrever o diário, o estado atual e as pendências.
  - O commit e o push ficam com você, junto com o trabalho.
- A sessão na nuvem pode obrigar uma branch `claude/...`. Tudo bem: ela tem que partir da versão completa (AGENTS.md,
  seção 2). A `main` fica parada no commit inicial até o jogo estar 100% concluído: se a branch da sessão nasceu dela,
  traga a versão completa (a branch indicada em `equipe/ESTADO_ATUAL.md`) antes de mudar qualquer coisa.
- O Codex é colega de equipe, não outro projeto. O que ele fez, você continua e conserta como se fosse seu.
