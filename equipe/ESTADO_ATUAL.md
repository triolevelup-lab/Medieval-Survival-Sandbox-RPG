# Estado atual do jogo (a foto de agora)

*Esta página é **reescrita** a cada tarefa. O histórico fica no `DIARIO.md`.*

**Atualizado em:** 2026-12-18, pelo Claude.

## Versão
- **0.10.6**: `config/version` em `project.godot`.
- Nome do projeto (não muda nunca): `Medieval MMORPG - Prototipo 0.3`.

## Onde está a versão completa
- **Branch:** `claude/exciting-gates-7vdupq`, na ponta (o último commit dela).
- **Contém:**
  - todo o histórico até a 0.10.4;
  - a 0.10.5 e a 0.10.6 do Codex, inteiras: as branches `codex/save-integrity-0.10.5` e
    `codex/world-streaming-0.10.6` estão dentro dela;
  - as regras da equipe (`AGENTS.md`, `CLAUDE.md`, `equipe/`, `.claude/agents/diario-da-equipe.md`).
- **`main`:** ainda no commit inicial (`8cf678e`). O **PR #1** (`claude/exciting-gates-7vdupq` → `main`) está aberto,
  esperando a pessoa responsável aceitar (pendência 12).
- **Depois que o PR #1 entrar:** a versão completa passa a ser a `main`. Toda sessão nova, de qualquer uma das IAs,
  começa dela.

## Últimos testes (2026-12-18, Claude, Linux x86-64, Godot 4.3 stable, cópia isolada da 0.10.6)
- Suíte oficial: **47 fases, 1.055 aprovadas, 0 falhas**, incluindo as fases renderizadas.
- Integridade da 0.10.5: **PASS** (202 processos, 23 SIGKILL deliberados).
- Streaming da 0.10.6: 6 de 7 fases ok. O `cache` falha por corrida de tempo no teste (pendência 4).
- **Android: nunca testado em aparelho real.**

## Em andamento
- Nada pela metade.
- Próximos passos combinados: pendências 1 a 4, depois 5 e 6. Esperam o "pode fazer" da pessoa responsável.
