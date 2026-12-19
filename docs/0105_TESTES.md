# Testes da 0.10.5

Godot 4.3.stable.official.77dcf97d8 em Linux x86-64. Dados gerados em pastas XDG descartáveis, usando `--test-saves`. Os cenários de falha não vão para a pasta real da partida. Os registros das verificações estão em [evidências](0105_EVIDENCIAS.md).

## Reprodução

Com a Godot 4.3 importada no projeto e `GODOT` apontando para seu executável, executar a partir da raiz. O executor em Python exige Linux e usuário comum, sem privilégio de ignorar permissões. O script original limpa seu próprio sandbox. Usar XDG independente mesmo nesse caso.

```bash
export GODOT=/caminho/para/godot
python3 tests/run_integrity_0105.py
test_user_dir=$(mktemp -d)
export XDG_DATA_HOME="$test_user_dir/data"
export XDG_CONFIG_HOME="$test_user_dir/config"
export XDG_CACHE_HOME="$test_user_dir/cache"
bash tests/run_world_tests.sh
```

O script original tenta executar as fases gráficas quando encontra xvfb-run. Nesta máquina as duas fases foram chamadas separadamente em Xvfb, OpenGL 3, Mesa llvmpipe, áudio Dummy e tela de 1280 × 720. A comparação de atlas usou `tests/world_tests_atlas.gd -- --test-saves --phase=atlas_optimization_f`. O outro script foi `tools/world_authoring/check_swim_shader_render.gd`.

## Base e diagnóstico

A repetição dos probes sobre fd2c3a0 confirmou as observações fornecidas. Nos dois bloqueios de construção, reabrir resultou em 1 piso e 2 tábuas. Ao corromper W após construir, ficaram 0 pisos e 0 tábuas. Com o temporário da região bloqueado, a árvore retornou com HP 3 e o jogador ficou com 3 madeiras. A região alheia forneceu HP 99 e o mestre sem structures perdeu a peça apesar do backup.

Na nova versão, os probes exploratórios de bloqueio e backup mostraram 0/2, 0/2 e 1/0. A coleta com o machado de produção, após tentativas repetidas contra a região bloqueada, reabriu com HP 3 e sem madeira. O probe combinado de região e campo ausente usa uma região avulsa e depois pressupõe que a partida ainda pode continuar. A versão corrigida bloqueou o arquivo avulso e o próprio script falhou ao acessar structures. Os dois experimentos foram separados nos testes com asserções. Nenhum resultado de “0 ok, 0 falhas” conta como aprovação.

## Regressão original

| Grupo | Resultado observado |
|---|---|
| Suíte original, 46 fases sem janela | 994 aprovações e 10 falhas em 1.004 verificações |
| Parte de persistência da 0.10.4 contida nessa soma | 81 aprovações e 10 falhas em 91 verificações |
| Atlas renderizado, separado | 34 aprovações sem falha nos critérios. Em 22 posições extras forçadas na borda, duas diferenças informativas |
| Shader renderizado, separado | 27 casos com zero diferenças |
| Casa da auditoria | 10 ciclos aprovados. Em cada retorno, 30 de 30 peças com os mesmos objetos entre 600 |
| Superfície e cavernas | 9 verificações de gravação e 9 de leitura nas três cavernas, repetidas após ajustar a confirmação da viagem |
| Compatibilidade | Saves de 0.10.3 e 0.10.4 com 600 estruturas, inventário e equipamento conferidos por igualdade dos dados, pedras das três cavernas conferidas por ID, HP e arquivo. Também repetida a leitura 0.10.4 → 0.10.3 com marcador |

A primeira execução de desenvolvimento cruzou uma edição de método e foi descartada após erro de script. A soma acima vem de uma cópia fixa da implementação. Após os ajustes finais de validação, aviso e viagem, foram repetidas as dez fases de persistência sem alterar o resultado de 81/91, as cavernas e os testes próprios. Não houve segunda execução integral de todas as fases nessa revisão. As oscilações de natação da auditoria não apareceram na bateria fixa, sem alteração de limites. As contagens do shader e da nova bateria não são somadas às da suíte original.

### Dez falhas que permanecem no contrato histórico

| Fase | Esperado pelo teste antigo | Resultado atual |
|---|---|---|
| recover0104_tmp (2) | Relatar o .tmp como origem tanto para W quanto para P e carregar o marcador externo tmp | O índice não contém o marcador. Os bytes são recuperados pela referência confirmada, sem premiar a data do temporário. As sete demais verificações da fase passam |
| format0104 (2) | Inserir bp_formato_999 e bp_formato_998 sem célula e rotacionar o backup | As duas peças sem cell_x e cell_y foram recusadas, sem nova gravação. A rotação na presença de uma peça válida passa em savefail0104 |
| format0104 (3) | Importar parte de um arquivo regional não publicado e embutir os registros ruins em ignored_nodes e ignored_structures | O original divergente fica preservado fora do conjunto ativo. A região avulsa não entra no índice |
| worlds0104 (3) | B encontra o mestre de A, usa o caminho compartilhado antigo e A volta por world_save.bak | B tem sua própria raiz e A não precisa de fallback para desfazer uma gravação de B. As peças sintéticas desse teste também não têm célula |

Os testes antigos permanecem no repositório. A saída diferente de zero continua visível. É necessário revisar as expectativas em decisão separada antes de usar uma suíte totalmente verde como critério de publicação.

## Plataforma

Foi simulado o evento Voltar na Godot do Linux, com cinco aprovações. Não houve exportação Android, APK ou teste em aparelho. Não foram simulados falta física de espaço, perda de energia ou erro separado do fechamento. A falha de escrita parcial grava só metade do buffer. A falha de permissão muda o modo do arquivo temporário. A falha de rename real coloca um diretório no destino da rotação. Os demais pontos controlados retornam falha ou encerram o processo da Godot, conforme registrado abaixo.

## Bateria transacional

O executor terminou com `PASS integridade 0.10.5`. Foram 202 processos da Godot, sendo 23 mortes deliberadas por SIGKILL e 179 saídas normais. As 147 comparações de estado e hashes após reabrir são 49 cenários × três processos. Não somar processos, cenários e asserções.

| Cenário | Esperado | Obtido | Resultado |
|---|---|---|---|
| Piso com duas tábuas | Sem piso e 2 tábuas antes do commit, 1 piso e 0 depois | 9 cortes no estado anterior, 2 no posterior, três leituras iguais por corte | Aprovado |
| Árvore overworld:t_239_609 | HP 3 e 0 madeiras ou HP 0 e 3 madeiras | Mesmo padrão de 9 e 2, sem duplicação | Aprovado |
| Interrupção da recuperação | Recuperar de novo sem reaplicar o custo | 1 piso e 0 tábuas nas três leituras | Aprovado |
| Temporários do personagem, da região 90/90 e da árvore | Recusar a ação | Custo e recompensa cancelados na memória e nas três leituras | Aprovado |
| Abertura negada, meia escrita, validação, rename e commit recusado | Ação revertida | Em ambos os tipos de ação, estado inicial preservado | Aprovado |
| Rename real impedido, permissão 0444 no temporário | Falha sem perda do saldo | 0 pisos e 2 tábuas | Aprovado |
| Mestre truncado e backup incompleto, arquivo vazio, structures ausente ou do tipo errado | Recuperar imagem confirmada | 1 piso e 0 tábuas, original divergente isolado | Aprovado |
| Inventário inválido | Recuperar jogador confirmado | 1 piso e 0 tábuas | Aprovado |
| Região com outro mundo, chave ou ID | Recusar dados incompatíveis | Árvore esgotada e 3 madeiras pela cópia correta | Aprovado |
| Geração mais recente irrecuperável, anterior completa | Voltar em conjunto | 0 pisos e 2 tábuas | Aprovado |
| P, W ou R futuro, ou nenhuma geração íntegra | Bloquear e preservar | HUD com aviso, hashes de todos os arquivos iguais aos de antes da abertura | Aprovado |
| A/B/A/B com duas gravações, falhas e corrupção alternada | Estruturas, inventários, mapas e dano separados | Cada mundo manteve seus valores em três processos | Aprovado |
| Aviso posterior ao início | Emitir aviso na leitura distante | Sinal recebido na região recuperada | Aprovado |
| Demolição, grade, livro, bancada e mineração | Falha antes do índice desfaz o efeito, nova tentativa confirma | 14 verificações de ações e 3 de reabertura aprovadas, incluindo equipamento | Aprovado |
| Esquema e sessão antiga | Região compatível aceita, incoerências e escritor antigo recusados | 19 verificações aprovadas | Aprovado |

Para isolar HP 3 → 0 numa operação da matriz, o teste aumenta apenas em memória a potência do machado nesse processo e usa o Harvester real. O teste independente de coleta também usou a potência normal. As falhas por retorno e as mortes de processo têm diretórios distintos.

Os onze cortes em cada ação são antes da preparação em disco, após a intenção, após escrever metade do temporário, após o temporário completo, durante a etapa de validação, após a verificação, após rotacionar o principal, após publicar a primeira projeção, antes da troca do índice, após a troca e na limpeza. O 23º corte acontece na recuperação, entre separar o arquivo corrompido e repor a projeção correta. A matriz exige o código de término por sinal e relê os arquivos após cada nova abertura.
