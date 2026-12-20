# 0.10.5 — mapa da auditoria e decisão de projeto

Base fd2c3a0. Os 53 arquivos da auditoria foram lidos e comparados com as cópias locais. Repetição em processos novos da 4.3 com XDG independente confirmou piso grátis nos bloqueios do jogador e da região, perda do piso pago após recuperação isolada, árvore com HP 3 e madeira x3, leitura de HP 99 da região errada e estruturas ausentes sem aviso.

## Caminhos encontrados na 0.10.4

| Entrada | Mundo W | Personagem P | Região R | Problema |
|---|---|---|---|---|
| BuildingSystem.place_piece, substituição | cria e pode retirar peça | custo e reembolso | pendentes | W confirmado antes de P, retorno de P ignorado |
| demolish | remove | devolve inclusive pendentes | pendentes | mesma janela |
| World.place_structure | bancada das duas espécies | consome uma | pendentes | consume_placed_item ignorava gravação |
| martelar, mover, girar | progresso e posição | nenhum | pendentes | W podia sair mesmo em falha de R |
| abrir, fechar, cômodo | estado agendado | nenhum | pendentes | timer ignorava retorno |
| Harvester, árvores e mineração | registro global antigo se houver | drops ao esgotar | dano, esgotamento | P antes de R, sinais antecipados |
| crafting, livro | nenhum | troca dentro de um inventário | nenhuma | confirmação antes de gravar |
| XP, inimigos, equipamento, HP, inventário | inimigo sem registro permanente | jogador e pendentes | nenhuma | timer e sinais de Game |
| deslocamento, viagem | posição e dados por mapa | independente | alterações pendentes | autosave 45 s, viagem |
| pausa, foco, Voltar, fechar | before_save e save_now | notificação de Game | pendentes | callbacks separados, sem garantia de execução em morte abrupta |

Fluxos anteriores
- BuildingSystem / World → WorldState.save_now → WorldStateStore → R depois W mesmo após falha regional → Game.save_now → LocalSaveStore → P.
- Harvester → take_hit → state_changed → update_node → timer de 0,6 s. Ao esgotar, grant_resource_rewards → P → R/W. O timer não garantia durabilidade.
- Os sinais são síncronos na thread principal. O atraso de animação antecede a revalidação da coleta. Não há escritor em thread. Uma operação não pode ceder um quadro ou disparar sinais de recompensa antes do commit.

Os dois armazenadores usavam escrita direta se rename falhasse. O leitor aceitava estruturas ausentes, ignorava identidade regional e restaurava cópias independentes. O aviso era consultado uma vez em Main. W e P compartilhavam o mesmo caminho entre mundos.

## Alternativas e decisão

Um diário por ação reduz bytes por golpe, mas exige registrar também o resultado aleatório, cada mudança indireta, replay versionado, deduplicação e compactação. Um híbrido soma o custo de manter dois protocolos. Escolhi gerações de arquivos com índice de hashes. Mantém JSON legível e o cache de estruturas. O custo adicional é a réplica do conteúdo alterado, a leitura de verificação e um índice proporcional às regiões gravadas. Não copia as regiões inalteradas. A abertura verifica o conjunto antes de carregar o inventário. A unidade de recuperação é a geração completa.

Invariantes da entrega
- Um índice por mundo determina os hashes de P, W e R. A publicação do índice é o único commit. Nada depende do relógio.
- Um arquivo de trabalho divergente não ganha prioridade sobre uma geração verificada. Repor bytes é idempotente. Ações recusadas não são reexecutadas.
- No primeiro acesso, validar o legado e criar uma base antes de publicar alterações. Parar se não houver candidato seguro. Nunca converter versão futura.
- Os arquivos ficam em user://, ou user://test_sandbox/ nos testes. As operações permanecem síncronas. FileAccess.flush e releitura verificam bytes visíveis ao processo. A Godot 4.3 não fornece aqui fsync do diretório ou garantia contra perda física de energia.
