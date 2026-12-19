# Reproduzir os testes da 0.10.8

Use Linux, Godot 4.3 oficial, Python 3, git e, para imagens, Xvfb com OpenGL. Trabalhe em clones descartáveis e fora da pasta de saves. Os comandos abaixo partem de um checkout da entrega. A variável GODOT deve apontar para o executável. Se for root, siga a seção 8 do AGENTS para testar permissões com outro usuário. Não execute dois processos na mesma pasta XDG nem misture cargas de desempenho.

```bash
set -eu
export GODOT=/caminho/para/Godot_v4.3-stable_linux.x86_64
export D="$(mktemp -d)"
git clone --no-local . "$D/novo"
git clone --no-local . "$D/base"
git -C "$D/base" checkout --detach df06a00ba96723ec11aeadf21873760e139d23d3
cp tests/map_*0108.gd tests/measure_maps_0108.py "$D/base/tests/"
function isolado() {
  local pasta="$1"
  shift
  mkdir -p "$pasta"
  XDG_DATA_HOME="$pasta/data" XDG_CONFIG_HOME="$pasta/config" XDG_CACHE_HOME="$pasta/cache" "$@"
}
function fase() {
  local pasta="$1" teste="$2" nome="$3"
  shift 3
  isolado "$D/$pasta" "$GODOT" --headless --script "res://tests/$teste.gd" -- --test-saves "--phase=$nome" "$@"
}
for versao in base novo; do
  cd "$D/$versao"
  for rodada in 1 2; do
    isolado "$D/import-$versao" "$GODOT" --headless --editor --import >"$D/import-$versao-$rodada.log" 2>&1
  done
done
python3 tests/run_maps_0108.py "$D/seguranca" --base "$D/base"
isolado "$D/completa" bash tests/run_world_tests.sh
python3 tests/run_integrity_0105.py
python3 tests/run_streaming_0106.py "$D/regioes" --suite
python3 tests/run_building_stream.py "$D/construcoes"
isolado "$D/validacao" "$GODOT" --headless --script res://tools/world_authoring/validate_world.gd -- --test-saves
fase corredor traversal_0106 cross
cp -a "$D/seguranca/seed" "$D/casa"
for p in extend tour return; do fase casa building_journey "$p"; done
```

O executor de mapas cria a partida `persist0104` na base, altera apenas cópias e abre um processo separado por etapa. Sem `--base`, gera os saves na própria entrega. Em `reject`, os erros com “Partida preservada” são deliberados. Cada recusa precisa demonstrar bloqueio, painel acessível, ausência de mapa montado e mesmos hashes em disco. `bad_link` injeta destinos, pixels, chegadas e gravação inválidos, testa dois pedidos e nova tentativa. `release` observa o fim de vida de texturas, partes e passagem, notifica pressão e confere a identidade das fontes.

## Experimentos, desempenho e imagens

```bash
cd "$D/base"
for i in 1 2 3; do fase "inventario$i" map_inventory_0108 inventory; done
for p in disk pack; do fase "$p" map_experiment_0108 "$p"; done
fase far building_route bp_setup --houses=200
fase city building_city city_setup
for versao in base novo; do
  cd "$D/$versao"
  python3 tests/measure_maps_0108.py "$D" "$D/serie-$versao"
  for i in 1 2 3; do
    isolado "$D/painel-$versao-$i" xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --script res://tests/map_controls_0108.gd -- --test-saves --phase=debug
    isolado "$D/toque-$versao-$i" "$GODOT" --headless --max-fps 60 --script res://tests/map_controls_0108.gd -- --test-saves --phase=walk
  done
  fase "geo-$versao" map_digest_0108 digest >"$D/geo-$versao.log"
  cp -a "$D/seguranca/seed" "$D/foto-$versao"
  isolado "$D/foto-$versao" xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --script res://tests/map_render_0108.gd -- --test-saves --phase=render >"$D/foto-$versao.log"
done
diff <(grep ^GEOGRAPHY "$D/geo-base.log") <(grep ^GEOGRAPHY "$D/geo-novo.log")
diff <(grep ^SCENE "$D/foto-base.log") <(grep ^SCENE "$D/foto-novo.log")
cp -a "$D/far" "$D/longo"
fase longo map_route_0108 soak --fixture=600
python3 tests/report_maps_0108.py
```

As ferramentas do ensaio `disk/pack` alteram apenas referências transitórias de um processo da base. Não usar no jogo. Para os saves antigos, usar os commits em [evidências](0108_EVIDENCIAS.md) e importar duas vezes em cada clone. Rodar `fase old103 world_tests rooms_setup` na 0.10.3 e `fase old103 world_tests rooms_check` numa cópia dos dados na entrega. Nas outras, usar `world_tests_0104` com `persist0104` e `persist0104_b`. Para água usar `world_tests_0101` com `swim0101` e `swim0101_b`. Fazem parte do teste os arquivos de expectativa ao lado dos saves.

## Teste manual no Android

1. Guarde uma cópia completa da partida, inclusive as pastas de gerações e regiões, por um método de backup que você saiba restaurar. Se o celular não permitir copiar os dados, use um aparelho ou perfil de teste e outra partida. Não desinstale nem limpe os dados da instalação principal. Não volte a uma versão anterior com a mesma pasta.
2. Anote modelo, versão do Android, RAM total, resolução e versão do jogo. Comece perto do avião. Confira a passagem ao redor dos destroços e tire uma foto da posição.
3. Faça uma casa com duas bancadas, uma porta aberta, outra fechada, janelas e telhado. Dê só uma martelada em uma parede. Guarde uma foto do inventário. Corte uma árvore, danifique outra e faça o mesmo com duas pedras.
4. Abra e feche o diagnóstico com três dedos. Confira que o minimapa volta inteiro. A memória exibida pela Godot é diferente da RAM do processo. Se o aparelho não mostrar a RAM do jogo, registre como indisponível.
5. Atravesse mata, neve e um rio. Entre na gruta pequena, minere uma vez e feche normalmente. Abra, confira o local e a iluminação e volte pela saída. Repita para a média e a grande. Observe pausas ou tela preta persistente.
6. Retorne à casa. Compare as fotos, teste portas, colisões, telhado e bancadas e complete a parede. Confira árvores, pedras e materiais. Feche e abra mais uma vez. Se algo divergir, guarde a cópia original e informe o mapa, o último passo e o que viu. Não apague a partida.
