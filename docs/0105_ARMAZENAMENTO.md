# 0.10.5 — contrato do armazenamento local

## Como encontrar a partida

A pasta de dados continua usando o nome histórico do projeto. O mundo padrão `demo_world` usa `user://`. Um mundo novo com outro identificador usa `user://worlds/<sha256 do ID>/`. A pasta é calculada com o ID completo e o índice também contém esse ID. O modo `--test-saves` usa `user://test_sandbox/`. Para copiar uma partida, feche o jogo e copie a pasta inteira, inclusive `generations/`.

| Caminho relativo | Responsabilidade |
|---|---|
| `save_game.json` | P, personagem v2. Equipamento, inventário, itens pendentes e desconhecidos, nível, XP, HP e concessão inicial |
| `world_save.json` | W, mundo v4. Identidade, mapas, localização, armazenamento, registros antigos, estruturas e metadados de migração |
| `world/<world_id>/<mapa>/r_<x>_<y>.json` | R, região v1. Identidade do mundo, chave local e nós modificados |
| `generations/index0`, `index1` | Dois índices alternados. Sequência, operação, ID aleatório de 128 bits nas operações novas, ID do mundo, versão de índice 1 e mapa de chave para SHA-256 |
| `generations/<hash>.data` | Réplica exata dos bytes. Duas gerações podem referenciar o mesmo arquivo |
| `generations/initialized` | Evita adotar projeções já transacionais como legado na falta dos dois índices |
| `indexN.next`, `*.tmp`, `*.writing` | Intenção, projeção temporária e arquivo auxiliar de reposição, respectivamente |
| `*.bak` | Projeção anterior de **um arquivo**. Só serve se seus bytes corresponderem ao índice escolhido |
| `*_invalido_<sufixo>.json` | Original divergente separado antes de restaurar. Pode conter dados válidos de uma gravação interrompida |

O índice contém um corpo JSON em texto e o SHA-256 do corpo. O hash detecta danos acidentais. Uma pessoa com acesso de escrita pode recalculá-lo. Não há autenticação criptográfica.

## Regras de leitura

* Antes da criação do jogador, `World._enter_tree` pede a `Game.select_world` a abertura de uma sessão. O personagem e o mundo compartilham essa instância. Há um escritor síncrono na thread principal. A troca verifica gravações pendentes da sessão anterior.
* Sem índice, são avaliados os arquivos principais antigos. Adoção exige validação da estrutura e dos identificadores antes da criação das réplicas. A sequência zero protege o conjunto inicial. O primeiro personagem de uma instalação vazia tem commit próprio. Um mundo legado sem personagem, uma região órfã ou arquivo principal ausente com cópia avulsa exigem conferência. Não há como provar que dois backups independentes da 0.10.4 pertencem à mesma ação. Uma inconsistência lógica anterior com todos os campos válidos pode ser indetectável. **Mudou na 0.10.7:** ver "Mudança da 0.10.7 na adoção do legado", no fim.
* O jogo antigo só tinha um personagem central sem identificação de mundo. Uma partida antiga fora do mundo padrão que ainda usa os caminhos compartilhados fica bloqueada para conferência, sem atribuir automaticamente o inventário a outro mundo.
* Com índices, testar a maior sequência de paridade correta e depois a outra. O conjunto só serve se todas as referências possuem uma imagem de hash exato e esquema válido. Não escolher pelo relógio. Para uma referência procurar principal, .bak, réplica e .tmp, nessa ordem. Uma versão futura do índice ou de um principal impede gravação. Uma geração vazia não substitui uma partida posterior danificada.
* Antes de liberar o jogador, restaurar somente os bytes identificados, preservando divergências. O controle de hash também é feito na leitura tardia. Falha sem candidato válido suspende a partida e emite aviso. Reabrir repete a verificação, sem recalcular custos, rolar loot ou aplicar novamente dano.
* Os mapas de cavernas têm nomes e registros próprios. A chave regional precisa corresponder ao mundo, ao mapa e ao tile codificado no ID do recurso, inclusive em coordenadas negativas. As posições de árvores e pedras respeitam o tile do ID. O tamanho de região vem do mestre, com padrão de 32 tiles.
* P v2 exige arrays de itens, equipamento com três slots em texto, HP, XP, nível e indicação da entrega inicial. Cada item tem ID e contagem inteira positiva. Slot livre é nulo. A leitura de P v1 admite ausência de ferramenta e campos posteriores. Em W todos os formatos exigem identidade, versão e nós. Estruturas são exigidas a partir de v2. Mapas, localização e tamanho regional são exigidos desde v3. Uma peça exige tipo, posição, ID de peça e célula. O identificador interno, se presente, deve concordar com a chave. Campos de progresso admitem os registros anteriores ao martelo. Em R, HP inteiro não negativo e esgotamento devem concordar. Novas versões desconhecidas são recusadas.
* A migração histórica do jogador v1 e a de mapas anteriores à 0.9 preservam as cópias históricas. O índice anterior ainda referencia os dados antigos durante a retirada das regiões arquivadas. Não é necessário converter saves válidos da 0.10.3 ou 0.10.4. O primeiro índice é a mudança no armazenamento. Voltar a gravar com o jogo antigo na mesma pasta deixaria os índices desatualizados. Não use versões antigas sobre a única cópia de uma partida atual.

## Publicação e descarte

1. Revalidar o contexto da ação. Guardar inventário e pendências para desfazer e suspender os sinais do inventário. A operação não pode conter `await` entre essa captura e a decisão.
2. Calcular os valores finais uma vez. Serializar P nas ações com consumo ou recompensa, R pendentes e W quando alterado. O serializador incremental de W valida cabeçalho e registros ao preencher o cache. A leitura compara o JSON completo com o esquema. No caminho direto de commit, W também passa pelo parser. P e R são analisados antes de escrever.
3. Conferir que o índice da sessão continua vigente. Gravar e reler a intenção com os hashes resultantes de todos os arquivos, inclusive os inalterados. A intenção descreve o resultado, sem instruções de replay. O índice vigente ainda representa o estado anterior.
4. Escrever em temporários, chamar `flush`, conferir erro e posição, fechar e comparar todos os bytes por releitura. Preparar réplicas. Só então iniciar as trocas dos arquivos ativos. A rotação para .bak não é o commit. Falha em uma troca devolve erro e repõe os arquivos tocados pela geração válida. Se a reposição falhar, bloquear a sessão até a recuperação.
5. Renomear a intenção para o índice alternado, no mesmo diretório. **Esse rename bem-sucedido é a decisão de commit.** Não há escrita direta de contingência no arquivo principal. A partir daí liberar sinais e efeitos do jogo. Se o processo morrer antes da resposta visual, a próxima abertura segue o índice.
6. Conservar réplicas dos dois índices. Após commit, retirar as referências vencidas do índice substituído que nenhum deles usa. Na abertura limpar réplicas órfãs apenas com índices legíveis. Uma interrupção pode deixar temporários, reutilizados na próxima tentativa. Cópias divergentes e arquivos históricos são preservados para inspeção. Podem ocupar espaço adicional após falhas repetidas.

## Como integrar outra ação

Para mudanças em P e W/R, usar `Game.begin_inventory()`, manter os registros anteriores do mundo, preparar alterações, chamar `WorldState.commit_action(nome)` e restaurar os registros se falhar. Chamar `Game.end_inventory(resultado)` em todas as saídas após o início. Só exibir sucesso ou emitir eventos de recompensa depois da confirmação. Para mudanças restritas ao inventário usar `commit_player()` dentro da mesma proteção. Não escrever nos arquivos com FileAccess fora da sessão. Criar teste de falha antes do índice e reabrir em outro processo.

## Limites no Android

O projeto usa o armazenamento privado de `user://` da Godot. Mantém os callbacks de pausa, perda de foco, Voltar e fechamento para alterações pendentes. A retomada do processo ainda vivo continua em memória. Uma nova execução passa novamente pela abertura. Não há dependência desses callbacks para publicar uma ação crítica já confirmada.

A API usada na Godot 4.3 não oferece uma barreira comprovada de persistência física dos dados e do diretório. `close()` não devolve um código separado de erro. O teste por releitura cobre os bytes visíveis ao processo. As garantias dependem das semânticas locais de rename. Não há garantia de ACID completo, resistência a perda de energia, falta simultânea das cópias ou bloqueio distribuído entre processos concorrentes. É preciso espaço para temporários, réplicas e backups. A conferência dos índices detecta sessões obsoletas e não substitui um lock entre dois escritores simultâneos. Não usar duas instâncias para escrever na mesma partida.

## Mudança da 0.10.7 na adoção do legado

Acrescentado pelo Claude na 0.10.7 (pendência 1 de `equipe/PENDENCIAS.md`, aprovada pela pessoa responsável). O texto acima continua valendo para o resto; só a adoção de uma pasta sem índice mudou.

* Antes de travar, a adoção tenta para cada arquivo (P, W e cada R) o `.tmp` e depois o `.bak`, com a mesma validação do esquema. Um principal ausente com cópia ao lado não trava mais de cara.
* Versão futura em qualquer principal ou cópia continua travando, sem tocar em nada. Nada é tocado antes de o conjunto inteiro passar na conferência.
* Depois da conferência, o principal com problema e as cópias estragadas daquele arquivo vão para `*_invalido_<sufixo>.json`, para a próxima rotação não escrever por cima deles. A cópia usada e as outras cópias boas ficam onde estavam.
* A sequência zero (`legacy`) confirma os bytes escolhidos. `recovered` registra a cópia de cada arquivo e `recovered["legacy"]`, a lista das cópias usadas. O HUD avisa que a última gravação pode ter ficado de fora.
* O limite descrito acima continua verdadeiro: um `.bak` é a gravação anterior de **um arquivo**, e a 0.10.4 gravava P e W separados. A cópia pode deixar P e W uma ação fora de sincronia, o mesmo risco que a 0.10.4 aceitava. Detalhes e testes em `docs/0107_RELATORIO.md`.
