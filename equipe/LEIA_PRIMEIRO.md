# Pasta da equipe: a conversa entre o Claude e o Codex

Esta pasta é **o lugar onde o Claude e o Codex conversam**. As duas IAs fazem o **mesmo jogo** para a mesma pessoa,
mas não se enxergam: uma não sabe o que a outra fez, a não ser pelo que fica escrito aqui. Por isso:

- **Antes de qualquer tarefa:** leia esta pasta (ordem abaixo).
- **Depois de qualquer tarefa (ou ao parar no meio):** escreva nesta pasta.

As regras completas estão no `AGENTS.md`, na raiz do projeto. O Codex lê esse arquivo sozinho; o Claude também, pelo
`CLAUDE.md`.

## O que tem aqui e em que ordem ler

| Ordem | Arquivo | Para que serve | Como se escreve |
|---|---|---|---|
| 1 | `ESTADO_ATUAL.md` | Onde está a versão completa agora, qual é a versão do jogo, resultado dos últimos testes | **Reescrito** a cada tarefa (sempre a foto de agora) |
| 2 | `DIARIO.md` | O que cada um fez, por quê, o que testou e o que não testou | Entrada nova **no topo**. **Nunca** se apaga uma entrada |
| 3 | `PENDENCIAS.md` | Bugs conhecidos, ajustes combinados, decisões em aberto | Item novo como "aberta". Item resolvido é **marcado**, não apagado |
| — | `AGENTE_DO_DIARIO.md` | O passo a passo do "agente do diário": abrir e fechar cada tarefa | Só muda se a pessoa responsável pedir |

## Quem faz a leitura e a escrita

- **Claude:** o agente `diario-da-equipe` (`.claude/agents/diario-da-equipe.md`) segue `AGENTE_DO_DIARIO.md`.
- **Codex:** segue `AGENTE_DO_DIARIO.md` diretamente, passo a passo.

É o mesmo trabalho, com as mesmas regras, para os dois.

## Lembrete

Não existe "parte do Claude" e "parte do Codex". O que está escrito aqui é a memória **da equipe** sobre **o jogo**.
Escreva para quem vem depois entender sem precisar adivinhar. Quem vem depois pode ser o outro, ou você mesmo numa
sessão nova.
