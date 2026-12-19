# Evidências e reprodução

## Revisões

|Revisão|Uso|
|---|---|
|1d40eda0447e93f5d6450c48cef25eba2e11bfd4|Base 0.10.5 sem edições. Dez falhas reproduzidas, route.gd externo, matriz de transações, três percursos e duas cargas de construção com três processos cada|
|83f03a991af1403555744f00e0c6fd158392e618|Primeira revisão de contratos, 104 verificações|
|4bf95b003b6475960691e7d55a8af0839871b256|Mesmo comportamento da base, com contadores e três ensaios de instrumentação|
|156e2812c15a3a72ce9412edc357296b00b5e178|Última mudança da lógica de execução. Matriz com pressão, primeira suíte histórica e comparação gráfica dos atlas e shader. As execuções longas começaram aqui e a instrumentação de testes e a identificação da versão foram atualizadas durante a campanha, sem alteração posterior de scripts de produção|
|4462203|Ensaios iniciais de casa e cache, cenas comparadas e sessão de dez minutos|
|96302739428497cca84f49ce7d9966187d479456|Identificação da versão, travessia e suíte de streaming em árvore limpa|
|96cfd40fefc8cbe42ad4bb148d2c38a07b8590cb|Árvore limpa com cenário fixo, medições finais, leitura da pasta da 0.10.5 e reexecução das fases de cache|
|8a4c256d734654820e9823a5e0ae9a8e63599a44|Teste de seleção da origem pelo hash. Reexecução das dez fases e ensaios independentes com .bak igual e divergente. Última revisão executável antes da consolidação documental. Nova árvore limpa, importação dupla, repetição da suíte integral e duas rodadas extras de medições por versão|

Os scripts novos foram desenvolvidos na árvore de trabalho e incluídos nas revisões indicadas. Para repetir em um checkout antigo, use caminhos absolutos para os scripts de medição da versão nova, preservando o projeto antigo como --path.

## Saída e dados

- [Fases](0106_dados/fases.txt) conserva os resultados por fase, inclusive falhas. Fases de limpeza sem asserções não contam.
- [Séries de exploração](0106_dados/stream.csv), [sessão de dez minutos](0106_dados/soak.csv) e [construções](0106_dados/houses.csv). Nomes originais dos contadores. Sufixo us em microssegundos. VmRSS e VmHWM já convertidos em MB. Campo vazio indica métrica ausente.
- [Hashes](0106_dados/hashes.txt) contém as duas voltas em janela fixa e os SHA-256 das capturas iguais entre as versões. A geometria é ordenada por conteúdo. A comparação visual é feita separadamente sobre todos os bytes RGBA8.
- [Amostras do console](0106_dados/eventos.txt) inclui referência, falhas simuladas, recuperação, transações, colisões, travessia, importação e observação de natação. Logs completos contendo caminhos locais e repetições foram reduzidos.

## Comandos

Em Linux com Godot 4.3, Python 3 e, para renderização, xvfb-run e OpenGL. Comece num checkout novo. Use um diretório temporário exclusivo por ensaio e mantenha a mesma pasta entre fases que fecham e reabrem a partida. Nunca passe saves reais aos testes. O modo --test-saves é obrigatório nos scripts do jogo.

```bash
export GODOT="$(command -v godot)"
export LAB="$(mktemp -d)"
export XDG_DATA_HOME="$LAB/data" XDG_CACHE_HOME="$LAB/cache" XDG_CONFIG_HOME="$LAB/config"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --import
bash tests/run_world_tests.sh
STREAMING_PRESSURE=1 python3 tests/run_integrity_0105.py
python3 tests/run_streaming_0106.py "$LAB/check" --suite
python3 tests/run_streaming_0106.py "$LAB/run"
python3 tests/replay_cache_0106.py "$LAB/run/0/stream.log"
"$GODOT" --headless --max-fps 20 --path . --script res://tests/soak_0106.gd -- --test-saves --phase=soak
XDG_DATA_HOME="$LAB/cross" "$GODOT" --headless --fixed-fps 60 --path . --script res://tests/traversal_0106.gd -- --test-saves --phase=cross
```

A identificação base nas tabelas corresponde a 1d40eda, counters a 4bf95b0 e after a 96cfd40 nas rodadas 0–2 e 8a4c256 nas rodadas 3–4. Só o teste de recuperação mudou entre essas duas últimas revisões. As campanhas extras usaram o mesmo harness na ordem base, nova, nova, base.

A suíte histórica chama também as fases gráficas se xvfb-run estiver no PATH. Para repeti-las separadamente, use a tela virtual abaixo com tests/world_tests_atlas.gd e fase atlas_optimization_f ou tools/world_authoring/check_swim_shader_render.gd. O diretório XDG deve ser novo. Para comparar o ambiente, prepare uma pasta de casa com a fase persist0104 e guarde uma cópia integral antes de cada leitura. Use o mesmo save nas duas versões.

```bash
XDG_DATA_HOME="$LAB/house" "$GODOT" --headless --path . --script res://tests/world_tests_0104.gd -- --test-saves --phase=persist0104
cp -a "$LAB/house" "$LAB/fixed"
cp -a "$LAB/house" "$LAB/image"
XDG_DATA_HOME="$LAB/fixed" "$GODOT" --headless --path . --script "$PWD/tests/streaming_0106.gd" -- --test-saves --phase=fixed
XDG_DATA_HOME="$LAB/image" LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=1 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --path . --script "$PWD/tests/world_render_0106.gd" -- --test-saves --phase=render
```

Para a comparação de versões, repita com --path apontando para a outra árvore importada e uma cópia nova da pasta original. Filtre as linhas FIXED e SCENE e compare com diff. Na campanha foram usadas cópias da casa de teste já reaberta da 0.10.5. Coordenadas e identificadores de uma nova partida podem variar.

Para as cargas de construção, no checkout da 0.10.4 prepare as duas pastas abaixo. Em seguida, na revisão a testar, execute o medidor usando o mesmo LAB. Para testar a base original a partir da árvore nova, acrescente --project com a pasta da base importada. O executor exige pasta de saída inédita.

```bash
for n in 20 200; do
  XDG_DATA_HOME="$LAB/bench104-$n/data" "$GODOT" --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_setup --houses="$n"
done
python3 tests/run_streaming_0106.py "$LAB/with_houses" --houses "$LAB"
```

bp_measure é observacional. O executor exige conclusão e a quantidade de peças no JSON de saída. A validação dos dados pertence às outras fases. O teste de recuperação adicional foi feito em duas cópias de persist0104_b. Na primeira, os dois .bak receberam os bytes exatos dos respectivos principais. Na segunda, ambos receberam JSON com um campo extra. Em cada pasta foram executadas recover0104_break e recover0104 nessa ordem.
