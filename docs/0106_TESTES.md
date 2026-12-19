# Validação de streaming e integridade

Testes em Linux x86-64, Godot 4.3 stable 77dcf97d8. Diretórios XDG separados e argumento --test-saves. A suíte histórica continua usando os scripts do projeto. As contagens abaixo têm sobreposição e não devem ser somadas.

|Ensaio|Contrato e resultado|
|---|---|
|Porta de entrada da 0.10.5|As dez falhas foram reproduzidas. Após 83f03a9, 104 verificações de persistência passaram. A bateria transacional original passou.|
|Transações com STREAMING_PRESSURE=1|202 processos, 23 SIGKILL esperados e 147 conferências após reabrir. A matriz terminou com PASS. Os 62 registros de descarte sob pressão são verificações internas da mesma execução. Cada reabertura de construção aceitou somente (0 pisos, 2 tábuas) ou (1 piso, 0 tábuas) conforme a decisão. Para overworld:t_239_609, somente (HP 3, 0 madeiras) ou (HP 0, 3 madeiras). A mineração foi recusada, repetida com sucesso e reaberta sem reaplicar itens.|
|cache|14/14. Região vazia sem arquivo, prioridade de recência, excesso legítimo, hashes de todos os arquivos inalterados depois de 20 descartes e releituras de 512 registros. Projeção adulterada restaurada pela geração. Um alerta, sem repetição na leitura seguinte.|
|chunks|13/13. Proteção antes da instanciação e após descarregar um dos quatro chunks, cancelamento, limpeza de registros, índice e referência fraca após três quadros. Piso matemático, intervalo semiaberto e 16 regiões internas. Janelas de 640×360, 900×360 e 1920×1080 em pixels de mundo com teto de quatro chunks.|
|broken|4/4. Com projeção, backup e réplica inválidos, o erro esperado interrompeu o jogo. O chunk não ficou pronto, a árvore não reapareceu.|
|pending|8/8. Dano intermediário, timer com falha, nó já removido, aviso de memória, recusa de troca, confirmação na pausa simulada e HP diferente na mesma chave de A e B.|
|persist0104 → tour → return|27 + 72 + 66 verificações em três processos. Árvore danificada e toco, pedra parcial e minerada, recurso de borda, IDs, espécies, colisões, itens, 35 estruturas, casa com 30 peças, porta, janela, bancada e martelada parcial. Toco fora da RAM antes do retorno. Viagem recusada preservou a origem. Entrada e saída das três cavernas em cada processo de viagem, pedras com danos distintos do estado intacto e chaves separadas.|
|Compatibilidade|Pasta completa de teste da 0.10.5, incluindo generations, abriu com 35 estruturas. Repetição de tour e return passou. Para 0.10.3 e 0.10.4 foram copiadas pastas de 600 peças sem geração, adotadas, gravadas e reabertas. 600 IDs, tipos, rotações, células e estados conferidos em cada uma. Sem teste de gravação em downgrade.|
|Travessia|Nas duas versões, 800,8 px de deslocamento pelo joystick no lago, nos chunks (4,36), (5,36) e (6,36). Até três pendentes, zero chunks visíveis incompletos nas amostras físicas.|
|Determinismo|Uma janela de um teletransporte teve cobertura variável no roteiro com câmera livre. O controle com janela fixa repetiu 19 posições duas vezes por versão. Os 38 hashes de tiles, retângulos de colisão e recursos coincidiram entre versões.|
|OpenGL com Mesa llvmpipe e Xvfb|14/14 imagens RGBA8 idênticas em 1280×720. Câmera reposicionada, HUD e personagem ocultos, animações de sprites pausadas e água no primeiro quadro durante o teste. Atlas 34/34 nos critérios históricos. Duas de 18 posições artificiais de empate diferiram, 812 pixels na comparação de referência da ferramenta. Shader 27/27 sem diferença. Aviso de V-Sync indisponível na tela virtual.|
|Importação limpa|A primeira importação encontra o tema antes da geração do fontdata da fonte bitmap. pixel_theme.tres usa pixel_font.fnt, que referencia pixel_font.png. O editor também muda o import dessa página para skip na cópia descartável. Segunda importação sem erros de fonte. O sandbox impediu sockets do editor numa execução. A repetição fora dele confirmou o problema da fonte na primeira e nenhum erro na segunda. Nenhum import alterado foi incluído.|

## Falhas preservadas e diagnóstico

Primeira suíte completa sem janela com as mudanças de produção, 1.015 acertos e duas falhas. A execução compartilhava CPU com outros testes funcionais. O aviso final sobre Xvfb corresponde ao script sem janela. As medições gráficas acima foram separadas.

1. **recover0104** exigia world_save.bak pelo nome. O mundo foi recuperado da réplica e todas as verificações da casa e inventário passaram. O texto de duas gravações do mesmo estado pode diferir, por exemplo pelo segundo de saved_at. Em 8a4c256 o teste calcula antes da quebra o SHA-256 e a origem obrigatória, e compara os bytes recuperados de ambos os arquivos. Em cópias independentes, backup idêntico selecionou os dois .bak e backup com um campo extra selecionou as duas imagens .data. Cada caso passou em 4 verificações de preparação e 15 de restauração.
2. **compat0101** verifica em conjunto animação, estado e deslocamento superior a 20 px em 600 ms de relógio. Em três pares de repetições houve uma falha em cada versão. Em observação adicional da 0.10.6, com 2 e 18 passos houve deslocamento de 1,10 e 18,69 px. Com 30 e 36 passos, 31,89 e 38,49 px. Todos exibiam swim_up, sem transição nem manutenção de cache. A sensibilidade ao número de passos executados dentro da janela é real. A amostra não isola toda a contribuição do agendador. Não houve ajuste de limites, física ou animação.

## Última execução completa

Na árvore limpa 8a4c256, após a segunda importação, a suíte sem janela registrou **1.021 verificações aprovadas em 46 fases com asserções, zero falhas**. A parcela de persistência da 0.10.4 passou nas dez fases, agora com 108 verificações. O processo retornou código zero. As quatro linhas ERROR sobre bp_formato_999, bp_formato_998, bp_mundo_a e bp_mundo_b são recusas deliberadas das peças sem célula. A suíte de streaming também produz um erro proposital em broken e avisos de transação cancelada nas injeções de falha. O resultado da última execução não elimina a intermitência registrada acima.

## Roteiro Android para uma cópia de teste

1. Faça uma cópia da pasta inteira de dados. Abra a partida de teste. Registre modelo, Android, espaço livre, resolução e versão.
2. Ative o painel com três dedos. Anote regiões, pendências, descartes e memória estática. Para PSS do processo use dumpsys meminfo em aparelho com depuração autorizada.
3. Construa ou visite uma casa e deixe uma peça a meio caminho. Anote inventário e coordenadas. Corte uma árvore, danifique outra e mine duas pedras em estágios diferentes.
4. Viaje pelo bosque, rio e montanhas. Entre e saia das três cavernas. Continue até observar descartes. Observe falhas visuais, colisões e pausas.
5. Retorne, confira casa e recursos, leve o aplicativo ao segundo plano e volte. Feche pelo botão Voltar, reabra e confira tudo de novo. Relate qualquer recurso recriado, recompensa extra ou aviso.
6. Apenas numa cópia descartável, teste o encerramento pelo sistema depois de uma operação confirmada. O dano intermediário agendado ainda pode voltar ao último estado confirmado.

Sem dispositivo, adb ou preset Android nesta execução. Pausa e pressão de memória foram notificações simuladas na Godot Linux. PSS, aquecimento, FPS de aparelho e exportação Android continuam pendentes.
