# Contrato do cache de regiões

## Alvo e proteção

O alvo operacional após manutenção é **48 regiões residentes no total**, incluindo as vazias. A quantidade final, quando há pressão, é o maior valor entre 48 e o tamanho da união das regiões residentes requeridas e das pendentes. Uma leitura pode ultrapassar 48 até o processamento diferido. Um aviso de pouca memória permite descartar todas as limpas inativas.

- Uma entrada limpa contém os dados confirmados ou uma ausência legítima. Uma entrada em `_region_dirty` aguarda confirmação. Esses dois grupos são disjuntos.
- A proteção espacial reúne as chaves exigidas pelo gerenciador e por `_node_keys`. Pode se sobrepor aos dois grupos. `cache_info` conta protegidas residentes, e só classifica como elegível uma entrada limpa fora dessa proteção.
- Sob pressão, cada acesso recebe uma sequência crescente em RAM. Ordenam-se somente candidatas, por sequência crescente, e saem apenas as necessárias. A sequência não depende do relógio. Uma chave removida sai também de `_recency`. Não existe conjunto permanente de lugares visitados na produção.
- `stats.peak` inclui excessos transitórios. `pressure` conta passagens que terminaram acima de 48 e `dirty_pressure` o subconjunto com pendências. O número de chaves com registros corresponde ao total menos as vazias. Taxa de acerto é hits dividido por hits mais region_loads, indefinida antes da primeira consulta. Uma falta pode ser ausência legítima sem leitura do conteúdo de um arquivo.

## Quando a limpeza acontece

A inserção de região, o desregistro de nó, a descarga de chunk (inclusive incompleto) e o retorno bem-sucedido do escritor pedem manutenção se há excesso. A notificação NOTIFICATION_OS_MEMORY_WARNING da Godot 4.3 pede manutenção mais agressiva. Um único call_deferred reúne os pedidos. Sem pressão e sem aviso, nenhuma ordenação ou varredura de cache no quadro. Sem candidatos, a passagem termina, sem agendar outra por conta própria.

O gerenciador entrega uma função que enumera as chaves de todos os chunks da tabela atual, inclusive fila, pintura e plano antes da instanciação. O mesmo cálculo serve a merge_saved_records. Dois chunks podem depender de uma região. A remoção de um deles só remove sua própria dependência, sem contadores a decrementar. Em troca de mapa o conjunto é recalculado com a nova fonte. Não há await, thread ou segundo escritor na seção de confirmação.

O contrato espacial existente usa a grade global de tiles e o ID do mapa. O deslocamento do mapa é descontado na consulta da imagem, não no ID do registro. Subtraí-lo de novo quebraria cavernas. Para o retângulo de tiles [início, fim), enumerar de floor(início / lado) até floor((fim − 1) / lado), inclusive. O lado vem de storage.region_tiles. Um chunk 16×16 pode tocar 16 regiões de 4×4 alinhadas. A superfície padrão começa em (−256, 128) e tem 1.280 × 1.024 tiles, 5.120 chunks e 1.280 regiões potenciais de 32×32.

A margem externa mantém a histerese do carregamento. Se o teto configurado conflita com a área visível, a tela tem prioridade. A montagem continua progressiva. A ativação dos objetos globais e o orçamento por passo foram mantidos.

## Persistência e falhas

A ausência do cache sempre retorna por session.checked. Nenhuma criação ou remoção de arquivo é consequência do descarte. Permanecem personagem 2, mundo 4, região 1 e índice 1. O leitor transacional confere hash, esquema, identidade e geração. Uma recuperação pode legitimamente restaurar uma projeção e preservar a divergência. O aviso regional é consumido uma vez por recuperação. Em falha terminal, a sessão bloqueia a partida e interrompe o planejamento e a instanciação do chunk. O retorno vazio não habilita recursos intactos.

O contrato de region_records é de empréstimo síncrono. O planejador consome o dicionário imediatamente, e guarda no plano os dados de instanciação. Os caminhos de escrita atualizam a marca pendente antes de devolver o controle. Quem precisar reter dados para outra etapa deve guardar a chave e consultar novamente. Uma cópia para edição precisa ser publicada pelo caminho de atualização do mundo. Modificar uma referência antiga fora do contrato não é suportado.

Um golpe intermediário continua sujeito à janela de 0,6 s anterior. Se o temporizador parar por erro, ficam os dados e a marca de pendência. Outra alteração, o autosave periódico de posição (45 s por padrão enquanto o mundo processa), pausa, perda de foco, Voltar ou fechamento oferecem novas tentativas. A troca de mundo pode ser recusada. A viagem só desmonta a origem após o commit. O golpe final continua usando preparação e rollback. O cache ignora sessões ocupadas ou bloqueadas. Não se promete durabilidade física contra falta de energia. Para copiar ou restaurar uma partida, incluir toda a pasta, inclusive generations. Evitar gravar sobre ela com um executável antigo.

## Escolha da política

No primeiro traço da base, 1.650 eventos observados de conclusão de chunk deram 1.568 faltas no modelo de um acesso por chunk, tanto para limpeza total quanto para LRU com 24, 48 ou 96 posições. Acrescentando o retorno inverso pelos últimos 80 eventos, os totais de faltas foram 1.640/1.624, 1.616/1.600 e 1.616/1.568, respectivamente (limpeza total/LRU). A comparação isolada ignora proteção e consultas individuais de nós. A limpeza seletiva preserva o retorno recente. Mantivemos 48 para evitar dobrar a residência com base apenas em um trecho sintético. Uma meta inferior de limpeza também expulsaria entradas recentes sem necessidade demonstrada. O custo de 512 registros difere do de uma região vazia. O tamanho JSON não mede o custo dos objetos, por isso não há orçamento por bytes nesta versão.
