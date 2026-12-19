# 0.10.5 — Save Integrity & Transactional Persistence

## Origem e escopo

A branch corretiva `codex/save-integrity-0.10.5` parte de `fd2c3a0aa9094a505ae6d0a813f577476d7e1cc5`. A referência 0.10.3 é `08694f3a1577007bb52b2e5818717b0bb16ad86d`. Na conferência remota a linha `claude/exciting-gates-7vdupq` continuava na 0.10.4 e `main` em `8cf678e`. Não havia commits posteriores a incorporar. A alteração local preexistente de importação da fonte ficou no diretório original. Foi usada outra árvore de trabalho.

A auditoria independente e as 53 entradas do pacote de evidências serviram para investigar a base. Os probes sem asserções serviram para observar os estados. A nova bateria compara os resultados automaticamente. Não houve alteração de artes, shader, natação, mapas, limites dos testes ou política de carregamento de chunks e construções.

## Causas e respostas

| Caso | Causa na base | Decisão na correção |
|---|---|---|
| 01. Piso grátis | W era salvo antes da troca de materiais e o resultado de P era ignorado | A peça provisória e a troca de itens participam do mesmo índice. Falha repõe slots, pendências e a peça anterior |
| 02. Piso após recusa | W podia ser publicado depois de um erro em R | Todos os temporários são preparados antes da rotação. Sem o índice a publicação não vale |
| 03. Piso pago perdido | .bak de W era escolhido sem relação com P | Cópia com hash da geração ou retorno de todo o conjunto anterior |
| 04. Madeira duplicada | A sinalização do golpe final agendava R para 0,6 s, enquanto P já recebia e salvava o loot | Último golpe prepara a entrega e o registro esgotado. Queda e notificação só depois da confirmação. Mesma via para pedra |
| 05. JSON incompleto | Leitura com valor vazio padrão mascarava a perda de structures | Esquema por versão e hash dos bytes |
| 06. Região alheia | Leitura verificava coleção e versão sem ligar o registro ao mundo e ao lugar | Verificação de mundo, chave, mapa, tile, tipo, HP e esgotamento |
| 07. Rename com erro | Os dois armazenadores podiam escrever diretamente sobre o destino | Arquivos auxiliares verificados, retorno de erro e restauração pela última geração |
| 08. Aviso tardio | Main consultava load_notice só na abertura | O HUD se conecta em _ready. A região avisa por Game.notice também durante a exploração |
| 09. A/B/A | Mesmo mestre e mesmos backups para mundos diferentes | Raízes independentes de P, W, R e dos índices. Sem seleção por timestamp |

## Implementação e arquivos

| Arquivo | Mudança |
|---|---|
| `project.godot` | Versão. Mantido o nome que determina a pasta de dados |
| `scripts/systems/save_generation.gd` | Novos índices, réplicas, gravação, leitura, adoção, recuperação, coleta de réplicas e falhas controladas |
| `scripts/systems/save_schema.gd` | Novas validações compartilhadas |
| `scripts/systems/game.gd` | Inicialização do autoload, escolha da partida, captura e restauração do inventário, fabricação e avisos |
| `scripts/systems/local_save_store.gd` | Adaptador para o personagem e cópia pré-migração |
| `scripts/world/world_state_store.gd` | Cópias e arquivo histórico de migração pela mesma escrita verificada |
| `scripts/world/world_state.gd` | Leitura do conjunto, serialização incremental validada, alterações pendentes e esgotamento |
| `scripts/world.gd` | Abertura antes de Player, bancadas e confirmação da viagem antes de trocar de mapa |
| `scripts/building/building_system.gd` | Posicionamento, substituição, demolição, reembolso, martelo, movimentação e portas |
| `scripts/harvesting/harvester.gd` | Golpe final de coleta e mineração |
| `scripts/hud.gd` | Recepção antecipada do sinal de aviso já existente |
| `scripts/main.gd` | Impede entrada normal na partida bloqueada |
| `tests/save_integrity_0105.gd` | Novos cenários de construção, coleta, mundos, aviso e reabertura |
| `tests/operations_0105.gd` | Novos testes de esquema, escritor obsoleto e ações interligadas |
| `tests/run_integrity_0105.py` | Orquestra processos isolados e verifica estados e hashes |
| `docs/0105_ARQUITETURA.md` | Auditoria e decisão anterior à implementação |
| `docs/0105_ARMAZENAMENTO.md` | Contrato de arquivos, operação, recuperação, limites e extensão |
| `docs/0105_RELATORIO.md` | Este relatório |
| `docs/0105_TESTES.md` | Resultados, reprodução e pendências |
| `docs/0105_EVIDENCIAS.md` | Saídas do executor, falhas da suíte original, diagnósticos e dados brutos |
| `docs/0105_MEDICOES.md` | Comparação de custo com a 0.10.4 |
| `CHANGELOG_0105.md` | Resumo e cuidados na atualização |

## Limites da entrega

A unidade de confirmação é uma gravação. Uma ação concluída de construção ou esgotamento não depende do callback de saída. O dano intermediário sem entrega de material continua agendado. Posição, HP, XP, troca de equipamento e recompensas de inimigos sem estado persistente próprio ainda podem voltar à última gravação se o processo morrer durante o intervalo. A opção de depuração `ignore_save_on_start` deixou de sobrescrever automaticamente o personagem na abertura.

A correção não reconstrói o passado de um save antigo que já estava logicamente dividido. A cópia integral da pasta deve ser preservada antes de testar uma atualização. Não há validação física de Android nem garantia de barreira de energia. Veja [armazenamento](0105_ARMAZENAMENTO.md), [testes](0105_TESTES.md) e [medições](0105_MEDICOES.md).

## Próximos passos

Testar a versão em cópias descartáveis no Android. Conferir interrupção real durante gravação, falta de espaço, pausa, retomada, Voltar, fechamento forçado e tempo de quadro em mapas grandes. Revisar separadamente as expectativas históricas incompatíveis com os novos critérios. Depois avaliar retenção das regiões limpas e ciclo das construções distantes. Esta entrega não liga `release_regions_except()` nem adiciona descarregamento de peças.
