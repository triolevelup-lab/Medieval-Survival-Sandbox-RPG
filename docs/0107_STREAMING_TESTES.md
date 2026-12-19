# Validação das construções por proximidade

## Reprodução no Linux

Use a Godot 4.3 estável oficial, Python 3 e uma cópia nova do projeto. Para os testes gráficos, instale Xvfb e xauth. Execute como usuário comum, pois a suíte de integridade provoca erros de permissão. Todos os testes abaixo usam exclusivamente a pasta de teste dentro de diretórios temporários. Não execute dois processos na mesma pasta. Nunca faça downgrade na pasta da partida em uso.

```bash
export GODOT=/caminho/absoluto/para/Godot_v4.3-stable_linux.x86_64
git clone --branch codex/dynamic-building-streaming-0.10.7 \
  https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG.git jogo
cd jogo
git rev-parse HEAD
D=$(mktemp -d)
usuario_isolado() {
    local raiz="$1"
    shift
    mkdir -p "$raiz"
    XDG_DATA_HOME="$raiz/data" XDG_CACHE_HOME="$raiz/cache" XDG_CONFIG_HOME="$raiz/config" "$@"
}
fase() {
    usuario_isolado "$D/$1" "$GODOT" --headless --script "res://tests/$2.gd" -- --test-saves "--phase=$3"
}
usuario_isolado "$D/import" "$GODOT" --headless --editor --import
usuario_isolado "$D/import" "$GODOT" --headless --editor --import
usuario_isolado "$D/oficial" bash tests/run_world_tests.sh
python3 tests/run_integrity_0105.py
python3 tests/run_streaming_0106.py "$D/regioes" --suite
python3 tests/run_building_stream.py "$D/ciclos"
fase salao building_hall hall_setup
fase salao building_hall hall
fase viagem world_tests_0104 persist0104
for passo in extend tour return; do
    fase viagem building_journey "$passo"
done
fase natacao traversal_0106 cross
for passo in seed read reopen; do
    fase legado building_legacy "$passo"
done
```

O primeiro import pode tentar abrir `pixel_font.fnt` antes de existir o recurso importado necessário ao `pixel_theme.tres`. Verifique a saída das duas importações separadamente. A Godot reescreve `assets/ui/pixel_font.png.import` no clone. Não inclua essa mudança no commit. O problema de importação e o histórico da fonte continuam registrados.

## O que cada bateria verifica

| Teste | Estado exigido |
|---|---|
| `run_world_tests.sh` | Fases históricas de mundo, inventário, equipamento, joystick, combate, receitas, construções, mineração, biomas, cavernas, natação, recuperação legada e gravações. Conferir também `atlas_optimization_f` e `[Shader] TUDO CERTO`, pois a ausência de Xvfb pula essas fases |
| `run_integrity_0105.py` | Piso com duas tábuas, árvore com três madeiras, operações, validação e isolamento, hashes e gerações após encerramentos reais |
| `run_streaming_0106.py --suite` | Cache, carregamento, cancelamentos, corrupção, regiões pendentes e viagem às três cavernas |
| `building_scene.gd` | 64 peças e duas bancadas. Casas de madeira e pedra com portas, janelas, cobertura, pilar, viga e andaime. A primeira cruza quatro chunks |
| `cycle` | 120 oscilações de três pixels para cada lado da fronteira sem remontagem, saída da casa, abertura e fechamento das bancadas, 20 ciclos de remoção e retorno com três quadros de espera para checar referências fracas. Suporte, grade, máscaras e navegação sobrevivem. Fila obsoleta é cancelada e a geração permanece igual |
| `operations` e `demolished` | Recusas reais de piso, parede, substituição, porta, duas etapas do martelo, movimento e demolição. Retentativa, impacto antigo descartado, piso movido entre chunks, campo extra preservado na reversão, devolução pendente uma única vez com pilhas de tábuas cheias, ausência após novo processo |
| `interaction` | A* encontra a porta mesmo sem a cena. Abrir libera a passagem, um slime impede fechar e sair permite fechar. A bancada restaurada produz quatro gravetos pelo livro, o afastamento fecha a grade e o livro, a bancada de construção abre o catálogo |
| `before_drop`, `after_drop`, `bench`, `partial_load` | Cada processo deve morrer por SIGKILL na etapa solicitada e passar por duas reaberturas. A conferência externa compara registros, mapa, inventário e equipamentos |
| `move`, `demolish`, `travel` | Interrupção após publicação parcial ou antes da decisão. Recuperação volta ao conjunto confirmado anterior. As interrupções depois da decisão também permanecem na bateria 0.10.5 |
| `building_hall.gd` | 24 cômodos contíguos com paredes compartilhadas, 651 peças, 48 posições de observação em ida e volta. Máscaras, fade e portas alternadas nas duas direções. No final não sobra poste e os 216 pisos seguem registrados |
| `building_journey.gd` | Amplia uma partida gerada por `persist0104` em processo separado. Adiciona a segunda bancada e folhas fechadas, mantém as folhas abertas, parede parcial e os estados de árvores e pedras. Verifica 36 registros após 15 destinos, descarte, três cavernas, retorno e novo processo |
| `building_city.gd` | 200 casas em uma área compacta. O controlador recebe seis comandos alternados de 70 passos físicos. Verifica cruzamento de fronteira com retenção pelas paredes, limites de instâncias e cobertura |
| `building_soak.gd` | Teletransportes repetidos entre casas e clareira. Mede nós vivos, órfãos, cache, RSS e sequências de confirmação. Sessão cronometrada, sem equivalência a caminhar livremente |

As verificações automatizadas não são sessões manuais de todas as receitas, animações ou combinações possíveis de itens. A passagem da suíte não demonstra comportamento em todos os celulares. Resultados, contagens, limitações e mensagens negativas estão nas [evidências](0107_STREAMING_EVIDENCIAS.md).

## Mudanças justificadas nos testes antigos

O contrato de existência é o registro e sua ocupação. Ter uma cena longe do observador deixou de ser esperado. O commit separado `bbd038d` preserva as versões iniciais no histórico, sem trocar tolerâncias ou remover fases.

- `world_tests.gd` passou a preparar a área do registro com `visit_structure` antes de observar os nós de bancada, porta e piso. Verifica o conjunto lógico das 84 peças e exige que também não sobrem entradas no teste de vazio.
- `world_tests_010.gd` visita bancada, piso e porta na reabertura.
- `world_tests_0101.gd` visita as estruturas do save e verifica bancadas montadas pelo ID.
- `world_tests_0104.gd` prepara a casa antes da contagem de seus 30 nós. A verificação da posição de reabertura ocorre antes do deslocamento.
- `world_tests_atlas.gd` solicita as áreas da partida antiga antes de conferir identidade e aparência. Não altera critérios gráficos.
- `benchmark_persistencia.gd` conta ocupações da grade e expõe estatísticas separadas das instâncias. As medições `bp_measure` são observações, não asserções de gameplay.

## Medições e imagens

Em outra pasta, clone `codex/world-streaming-0.10.6` e confira `9a9ec34dbfeb5f263df1e7b5f08a79e5fdecc42a`. Importe duas vezes em um XDG próprio. Copie apenas os instrumentos `tests/building_route.gd`, `tests/building_scene.gd` e `tests/building_city.gd` para `tests/` dessa cópia descartável. A base não precisa de mudanças de produção. Use a função `usuario_isolado` acima a partir da raiz da base para gerar os dados.

```bash
for n in 200 0 1 20 100 400 800; do
    usuario_isolado "$D/f$n" "$GODOT" --headless \
      --script res://tools/world_authoring/benchmark_persistencia.gd -- \
      --test-saves --phase=bp_setup "--houses=$n"
done
fase cidade building_city city_setup
fase imagem building_scene populate
```

Os cenários de 400 e 800 casas exigem mais memória. A partir de cada raiz importada, ajuste `JOGO` para o caminho absoluto da versão nova e `nome` para um nome de saída diferente. Espere cada execução terminar.

```bash
python3 "$JOGO/tests/measure_buildings.py" "$D" "$D/$nome" 200 0 1 20 100 400 800
for i in 1 2 3; do
    cp -r "$D/f200" "$D/$nome-rota-$i"
    fase "$nome-rota-$i" building_route route
    cp -r "$D/cidade" "$D/$nome-cidade-$i"
    usuario_isolado "$D/$nome-cidade-$i" "$GODOT" --headless --max-fps 60 \
      --script res://tests/building_city.gd -- --test-saves --phase=city
done
cp -r "$D/imagem" "$D/$nome-imagem"
usuario_isolado "$D/$nome-imagem" xvfb-run -a -s "-screen 0 1280x720x24" \
  "$GODOT" --rendering-driver opengl3 --audio-driver Dummy \
  --script res://tests/building_scene.gd -- --test-saves --phase=render
```

Observe as linhas `ROUTE`, `CITY` e `PIXELS`. A comparação de RGBA esconde HUD, jogador e inimigos, pausa animações e reduz a velocidade da água apenas no processo de teste. Três enquadramentos distintos e a repetição do primeiro dão quatro imagens. Para a sessão cronometrada, na versão nova use outra cópia.

```bash
cp -r "$D/f200" "$D/longa"
usuario_isolado "$D/longa" "$GODOT" --headless --max-fps 20 \
  --script res://tests/building_soak.gd -- --test-saves --phase=soak --fixture=600
```

## Roteiro para o celular

1. Com o jogo fechado, faça uma cópia completa da pasta da partida, incluindo `generations/`, regiões e cópias de segurança. Se não tiver como copiar a pasta privada do Android, prefira uma instalação de teste com partida descartável. Não desinstale a versão que contém o progresso original.
2. Em uma partida de teste, monte uma casa próxima de uma divisão do terreno. Coloque duas portas, duas janelas e as duas bancadas. Deixe uma porta e uma janela abertas e as outras fechadas.
3. Dê uma martelada numa parede incompleta e anote a contagem. Corte uma árvore, dê um golpe em outra e minere duas pedras em estágios diferentes. Fotografe a casa e as quantidades do inventário.
4. Caminhe entre os cômodos. Observe telhado, paredes e passagem da porta. Vá até outro bioma e entre e saia das três cavernas. Anote qualquer pausa longa ou objeto aparecendo tarde.
5. Volte à casa, confira a posição das peças, o progresso, a colisão das portas e o estado das árvores e pedras. Abra o livro, fabrique um item, confira o catálogo da outra bancada e conclua a parede.
6. Espere o salvamento, mande o jogo para segundo plano, volte, feche normalmente e reabra. Confira os mesmos itens novamente. Se surgir aviso de proteção ou faltar uma peça, guarde a pasta completa e anote aparelho, versão do Android, ação anterior e texto da mensagem. Não use uma versão antiga para gravar na mesma pasta.

Para isolar o custo de escrita no Linux com a versão nova, use mais uma cópia da partida de 200 casas. A fase dura um minuto e realiza uma gravação de controle ao final. O código de saída só indica aprovação se as visitas realmente montarem as peças, a geração ficar estável e o controle posterior for detectado.

```bash
cp -r "$D/f200" "$D/escrita"
usuario_isolado "$D/escrita" "$GODOT" --headless --max-fps 20 \
  --script res://tests/building_io.gd -- --test-saves --phase=io
```
