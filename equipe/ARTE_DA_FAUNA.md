# Equipe de arte da fauna

Para melhorar um bicho, a coordenação (Codex ou Claude) acompanha **uma espécie e uma idade por vez**. O mesmo fluxo vale para animais adultos, filhotes e monstros. O objetivo é se aproximar ao máximo da referência visual e fazer o movimento parecer natural no cenário do jogo. Cada aprovação vale só para a revisão que o avaliador viu.

| Ordem | Agente | Entrega | Se houver problema |
|---|---|---|---|
| 1 | **Felipe** — §felipe§ | Modela e compara o bicho com a imagem original. Envia as vistas e a prova em escala de jogo. | Corrige cada ponto levantado por André e reapresenta. |
| 2 | **André** — §andre§ | Compara as imagens e dá o parecer sobre a forma e o acabamento. | §DEVOLVER_MODELO§ volta a Felipe. Só §APROVAR_MODELO§ libera Mariana. |
| 3 | **Mariana** — §mariana§ | Anima o modelo aprovado e envia a reprodução no cenário e as sequências com tempos. | Corrige cada ponto levantado por Periquito e reapresenta. |
| 4 | **Periquito** — §periquito§ | Examina o movimento a velocidade normal e quadro a quadro dentro do ambiente. | §DEVOLVER_ANIMACAO§ volta a Mariana. §APROVAR_ANIMACAO§ encerra a revisão interna da dupla de versões. |

## Como conduzir uma rodada

1. Ao receber uma tarefa de arte da fauna, leia o histórico dessa criatura e acione o especialista indicado. No Codex, use os perfis em §.codex/agents/§. No Claude Code, use §.claude/agents/§. Se a interface só aceitar tarefas nomeadas, use o identificador da tabela e dê ao agente as instruções completas do perfil. As quatro pessoas são papéis distintos, com revisores em leitura. Não aprove o próprio trabalho.
2. Localize a ficha em §tools/oficina_export/fauna/WILDLIFE_ASSET_MANIFEST.json§. Use §adult_reference§ ou §juvenile_reference§ e a parte correta da imagem em §Conceitos/§ do pacote externo **Arte-e-Bestiario.zip**. Uma nova imagem escolhida pelo responsável tem prioridade. Se a prancha não mostrar aquela idade, identifique o que é inferido. Guarde a referência sem editar. Um desenho gerado pelo modelo em revisão não serve como original.
3. Entregue ao agente a espécie, idade, revisão, caminho para a referência, provas anteriores, lista de correções e escopo. Peça imagens legíveis em escala do jogo e ampliação inteira. Os avaliadores precisam poder abrir as provas. Se não conseguirem assistir à gravação, disponibilize também sequências ordenadas com tempos e um meio de conferir a reprodução normal. Uma captura parada não demonstra fluidez.
4. A coordenação registra o resultado e chama o próximo agente. A cada devolução, reative o criador com o parecer integral, encaminhe a nova revisão ao mesmo avaliador e confira cada apontamento anterior. **Repita até a aprovação, sem número fixo de tentativas e sem exigir que o responsável conduza as rodadas.** Se o mesmo defeito persistir, investigue a causa e mude de abordagem. Conserve as versões para comparação.
5. Se Mariana ou Periquito descobrir um problema estrutural, envie §REVER_MODELO§. A correção volta a Felipe, passa por André e exige nova animação e revisão. Alterações só de movimento voltam à dupla de animação. Se a referência ou uma revisão aprovada mudar, reabra a etapa afetada. Nunca use aprovação de outro modelo, idade ou versão.
6. Sem referência identificável, prova suficiente ou caminho de correção, informe §BLOQUEADO§ ao coordenador. Registre o impedimento e a melhor versão alcançada. Não avance, não repita a mesma submissão e não aprove por cansaço. Continue outra criatura autorizada enquanto possível. Na retomada, leia o histórico e prossiga da última etapa válida.

## Histórico da revisão

Use §python3 tools/oficina_export/fauna/revisao.py horse§ para consultar o próximo agente. Adicione §--filhote§ para abrir outra ficha. Uma consulta não altera arquivos. Para registrar uma entrega ou parecer real, informe também §--agente§, §--acao§, §--rodada§ e §--nota§. Veja §--help§. Use o número de rodada exibido na consulta. O registro é feito pela coordenação, com um único escritor. A ferramenta valida ordem e revisão. Ela não chama agentes nem avalia imagens.

- Uma entrega deve identificar a revisão do arquivo-fonte, a referência, as provas produzidas e as mudanças desta vez. Inclua as vistas ou os movimentos, direções e tempos cobertos. Use nomes que a próxima sessão possa localizar. Não grave caminhos pessoais nem os arquivos de trabalho no projeto.
- Um parecer deve identificar a revisão observada, prova, vista ou instante, diferença visível e correção verificável ou motivo da aprovação. Anote impedimentos no diário se precisar encerrar a sessão. Não registre simulação como parecer.
- Cada evento fica em §equipe/revisoes_fauna/<espécie>/<idade>/§. Versione os registros com o trabalho. Guarde no pacote artístico externo as provas e referências relevantes para retomada. As revisões internas não marcam automaticamente §art_approved§ no manifesto nem substituem a decisão artística final da pessoa responsável.

Na consulta, `proximo` indica quem chamar. A rodada aumenta a cada entrega ou parecer. `M1` significa modelo entregue na rodada 1 e `A3` significa animação entregue na rodada 3. A aprovação de André continua valendo enquanto só o movimento estiver sendo corrigido. Se a coordenação receber uma referência nova ou identificar uma mudança no modelo, use `REVER_MODELO`. Para retomar só a animação depois de encerrada, use `REVER_ANIMACAO`. Os nomes indicam os papéis na conversa, sem autenticação de identidade. Confira o parecer do agente antes de gravar.

O fluxo funciona durante a tarefa de arte. Na próxima sessão, consultar a ficha e acionar o especialista da vez. Para testar as regras sem criar pareceres, rodar `python3 -B tests/test_revisao_fauna.py`. O identificador técnico `andre` usa letras ASCII para ser reconhecido pelo Codex. Em português o nome é André.

## Limites e fontes

Leia [o guia da Oficina 2](../docs/0110_OFICINA.md), [o catálogo](../docs/0110_ESPECIES.md) e [os testes](../docs/0110_TESTES.md). O trabalho de modelagem e movimento parte de §tools/oficina_export/fauna/rig.js§. Confira o recorte e os encaixes com §export.js§, §atlas.json§ e §scripts/wildlife/animal.gd§. As imagens de §proofs.js§ apresentam uma amostra. Gere as vistas faltantes quando necessário. Não edite as folhas finais à mão.

Felipe e Mariana podem trabalhar no mesmo gerador. Serialize as edições para evitar sobreposição. Confira outros modelos afetados por um esqueleto, material ou movimento compartilhado. Preserve dimensões, arte humana, identificadores, velocidades, colisões, eventos de combate, regras de captura e saves. Não esconda falhas mudando o cenário ou os testes. Cabe à coordenação revisar o diff, testar, manter o diário e publicar na branch autorizada.
