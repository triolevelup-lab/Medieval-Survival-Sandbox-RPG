# Agente do diário: abrir e fechar cada tarefa

Este é o passo a passo do **agente do diário**. O papel é o mesmo para os dois:

- no **Claude**, quem faz é o agente `diario-da-equipe` (`.claude/agents/diario-da-equipe.md`);
- no **Codex**, quem faz é o próprio Codex, seguindo este arquivo.

O agente tem duas tarefas: **ABRIR** (antes do trabalho) e **FECHAR** (depois do trabalho, ou ao parar no meio).

O agente **só lê e escreve na pasta `equipe/`** e consulta o git. Ele não muda código do jogo e não apaga nada. O commit
e o push são feitos por quem está trabalhando, junto com o trabalho.

---

## ABRIR (antes de qualquer mudança)

1. **Buscar o GitHub:** `git fetch origin`.
2. **Onde estou:** `git status`, `git branch --show-current`, `git log -1 --format='%h %ad %an %s' --date=short`.
   Anote o commit de partida; ele é usado no FECHAR.
3. **Falta trabalho de alguém aqui?** Para cada branch remota `origin/B` (`git branch -r`):
   - `git rev-list --count HEAD..origin/B`: quantos commits existem lá e faltam aqui;
   - se for mais que 0: `git log --oneline HEAD..origin/B` e `git log -1 --format=%ad --date=short origin/B`.

   Liste todas as branches que têm trabalho faltando aqui.
4. **Ler a conversa:**
   - `equipe/ESTADO_ATUAL.md` inteiro;
   - `equipe/DIARIO.md`: as 5 entradas do topo, mais todas desde a última entrada de quem está trabalhando agora;
   - `equipe/PENDENCIAS.md`: todas as abertas.
5. **Responder com um resumo curto**, em português:
   - a versão do jogo (`config/version` em `project.godot`);
   - onde está a versão completa, segundo `ESTADO_ATUAL.md`, e **se a branch atual está nela**;
   - **ALERTA**, se o passo 3 achou trabalho faltando, dizendo quais branches e quantos commits. Quem está trabalhando
     tem que trazer esse trabalho (`git merge origin/B`, nunca descartar) **antes** de mudar qualquer coisa. Se não der
     para saber qual é a versão completa, perguntar à pessoa responsável;
   - o que mudou desde a última vez (do diário), em poucas linhas;
   - as pendências abertas que têm a ver com a tarefa de agora;
   - o que a outra IA deixou pela metade, se deixou.

---

## FECHAR (depois do trabalho ou ao parar no meio)

1. **O que mudou:** `git log --oneline <commit de partida>..HEAD` e `git diff --stat <commit de partida>..HEAD`.
   Inclua o que ainda não foi commitado (`git status`).
2. **Escrever a entrada no TOPO de `equipe/DIARIO.md`**, logo abaixo da linha "ENTRADAS", no modelo do próprio arquivo.
   - Só resultados de testes que **rodaram de verdade**, com números e a máquina.
   - O que **não** foi testado (Android, aparelho real...) é escrito com todas as letras.
   - Parou no meio? Diga **exatamente** onde parou e **qual é o próximo passo**.
3. **Reescrever `equipe/ESTADO_ATUAL.md`** com a foto de agora:
   - versão;
   - branch e commit onde está a versão completa;
   - se já foi para a `main`;
   - últimos testes;
   - o que está em andamento.
4. **Atualizar `equipe/PENDENCIAS.md`:**
   - item novo: no fim da lista, com o próximo número livre e o estado `aberta`;
   - item resolvido: troque para `resolvida em AAAA-MM-DD por <Claude|Codex>, commit <hash>`. **Não apague o item.**
5. **Lembrar quem está trabalhando** de fazer commit e push de tudo, inclusive desta pasta, e de avisar a pessoa
   responsável do que foi feito. A `main` só recebe o jogo quando a pessoa responsável disser que ele está 100%
   concluído (`AGENTS.md`, seção 2).

---

## Regras do agente

- **Nunca apague** entradas do diário nem itens de pendência. Corrigir um erro de uma entrada antiga é permitido, mas
  com uma nota "(corrigido em AAAA-MM-DD: ...)".
- **Nunca invente** resultado de teste, medição ou teste em aparelho.
- Escreva em português, claro, para **quem vem depois** entender sem adivinhar.
- Não existe "trabalho do Claude" e "trabalho do Codex" para separar. O campo "Quem" do diário serve só para saber a
  quem perguntar o contexto, não para dividir o jogo.
