# Testes de Véspera

A rodada da oficina, dos materiais e das artes arcanas está no [relatório de testes dos equipamentos](BRUMA_MATERIAIS.md#validação). Os resultados abaixo são da entrega anterior.

Base `77808fab09808e9fd3b9fbbe200ef131100893c4`. Código de jogo em `d17427d`. Clone novo do GitHub em `53c0f95ae24d03bc5f0d4e08903713963748e50f`. Os acréscimos subsequentes são testes e documentação. Godot 4.3 stable 77dcf97d8, Linux Debian 13, AMD EPYC 9V45, limite de CPU equivalente a dois núcleos, Xvfb 1280 × 720, OpenGL 3 Mesa 25.0.7 llvmpipe. As capturas de [título](bruma/titulo.png), [avião](bruma/acidente.png), [encosta](bruma/entrada.png) e [partida clássica](bruma/classico.png) foram feitas na Godot.

| Bateria | Aprovadas | Falhas | Cobertura |
|---|---:|---:|---|
| run_world_tests.sh | 1.173 | 0 | Mundo original, progresso, inventário, construção, mapas, persistência, água e atlas. Shader aprovado. |
| run_wildlife.py, execução padrão | 208 | 0 | Fauna clássica, captura, receitas, árvores, cercados, reabertura e família. |
| test_revisao_fauna.py | 7 | 0 | Fluxo das revisões de arte. |
| bruma_fluxo.gd | 60 + 11 | 0 | Toque, aparência, sementes, portal, veio, túnel, receitas, habilidades, cavalo, gravação e outro processo. |
| bruma_retorno.gd | 66 | 0 | 40 combinações de movimento e direção do player01, controle por toque, dois modelos, 68 partes do avião, gruta e entrada na 0.11.0. |
| bruma_grutas.gd | 121 | 0 | 24 sementes divididas pelos quatro tamanhos, 22 posições diferentes. Busca de caminho por células, descida e retorno reais na engine. |
| **Total** | **1.646** | **0** | Sem contar repetições, análise das poses ou conexão LAN. |

O clone limpo repetiu 66 + 60 + 11 verificações. Na primeira importação reapareceu a falha histórica do tema ao procurar `pixel_font.fnt` antes da conversão. A segunda importação terminou sem esses erros. A Godot gerou uma alteração local de `pixel_font.png.import`, que ficou fora do commit. Os testes da suíte que alimentam saves deliberadamente inválidos imprimem erros esperados. O teste gráfico intermitente de natação passou nesta rodada, sem alterar tolerâncias, shader ou animações clássicas.

O teste de LAN usou dois processos separados no mesmo computador. Descoberta por broadcast, entrada do segundo jogador, deslocamento, construção e replicação de uma parede, viagem para a palavra `caju` e desconexão foram confirmados. Não houve validação com dois celulares, rede congestionada ou quatro participantes.

Felipe e André trabalharam nos modelos procedurais e na revisão das silhuetas. Mariana e Periquito iteraram sobre a marcha e o galope. A conferência final da animação A3 abrangeu 3.840 poses em 480 sequências nos 30 modelos, com inspeção visual por amostra. O teste de apoio nos oito rumos a 52, 365 e 480 px/s encontrou deriva máxima de 1,10 px no cavalo após a correção. A parada brusca, antes com salto de 19,59 px entre dois quadros consecutivos do ensaio, marcou zero nesse par. Não se trata de uma revisão nova de todos os 90 modelos clássicos.

## O que falhou durante o desenvolvimento

- O primeiro desenho da gruta tinha placas pequenas com polígonos inválidos. As pedras menores receberam contornos próprios. Na troca para malhas de terreno, a referência precisava durar até a liberação do bloco. O nó agora retém a malha.
- Restaurar o avião na escala real colocou destroços sobre a célula do teste de escavação. O teste agora exige que (2, 2) seja protegida, cava em (1, 2) e volta a verificar os doze minérios e a persistência. O cenário antigo de escavação sobre piso livre continua coberto.
- O fundo estático era caro a cada quadro no renderizador por software. Uma única renderização do cenário em 1280 × 720 atende ao menu, que mantém os elementos móveis separados. As camadas do terreno usam malhas por bloco e são reconstruídas após edições. O mapa inteiro não é montado na abertura.

## Desempenho

Três processos por cenário, em ordem alternada, 36 execuções finais, mesma semente `maré` nos mapas novos. A referência clássica direta usa `c8210093ca4a413eac5f78d11824f67e5795b635`, com cenas, código, dados e arte de jogo idênticos a 77808fa. O cenário original pelo menu chama o caminho novo para a mesma cena. A lista monta 24 fichas de teste. A sonda espera 60 quadros e mede os próximos 180. Cada coluna é a mediana de três resultados, inclusive dos percentis por rodada. A opção `--fixed-fps 60` fixa o passo de simulação. Os tempos representam intervalos reais de relógio, sem teto de FPS imposto pelo teste. O tempo até o quadro 60 inclui a criação da cena e a preparação da amostra. Não equivale ao tempo de um toque até a primeira imagem.

RSS e pico são VmRSS e VmHWM da leitura de /proc no momento da amostra, em MB de 1.000.000 bytes. Estática e texturas vêm de contadores da Godot e podem se sobrepor ao RSS. Texturas sem renderização ficaram sem medida útil. O tamanho do ZIP mede armazenamento, separado da RAM. As medições curtas não caracterizam picos de uma campanha inteira.


### Com janela, Mesa llvmpipe

| Cenário | RSS MB | Pico MB | Estática MB | Texturas MB | Nós | Até quadro 60 ms | P50 ms | P95 ms | P99 ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0.11.0 direta | 413,64 | 413,64 | 68,44 | 146,39 | 1815 | 2035,51 | 11,37 | 34,78 | 39,14 |
| Original pelo menu | 413,90 | 413,90 | 71,00 | 146,39 | 1815 | 2184,26 | 10,11 | 34,35 | 37,16 |
| Título | 285,69 | 285,69 | 36,37 | 27,47 | 21 | 1294,41 | 8,36 | 26,25 | 29,75 |
| Lista de 24 mundos | 288,36 | 288,36 | 37,43 | 28,34 | 37 | 1508,55 | 10,48 | 29,43 | 34,80 |
| Pequeno | 319,90 | 319,90 | 40,80 | 25,74 | 178 | 2466,82 | 22,30 | 35,47 | 38,36 |
| Imenso | 319,87 | 319,87 | 40,80 | 25,74 | 178 | 2497,16 | 21,79 | 34,14 | 39,22 |

A diferença de RSS entre a 0.11.0 direta e o mundo pequeno foi de 93,74 MB. A diferença entre imenso e pequeno foi de -0,03 MB.

### Sem janela, sem renderização

| Cenário | RSS MB | Pico MB | Estática MB | Texturas MB | Nós | Até quadro 60 ms | P50 ms | P95 ms | P99 ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0.11.0 direta | 261,73 | 261,73 | 220,28 | — | 1815 | 727,01 | 0,27 | 0,42 | 8,27 |
| Original pelo menu | 265,96 | 265,96 | 222,83 | — | 1815 | 882,79 | 0,27 | 0,42 | 7,60 |
| Título | 115,17 | 115,17 | 34,81 | — | 21 | 72,26 | 0,01 | 0,27 | 0,31 |
| Lista de 24 mundos | 115,92 | 115,92 | 36,01 | — | 37 | 84,54 | 0,01 | 0,25 | 0,28 |
| Pequeno | 132,42 | 132,42 | 47,36 | — | 178 | 289,20 | 0,86 | 1,68 | 1,77 |
| Imenso | 132,54 | 132,54 | 47,36 | — | 178 | 286,42 | 0,70 | 1,66 | 1,99 |

A diferença de RSS entre a 0.11.0 direta e o mundo pequeno foi de 129,31 MB. A diferença entre imenso e pequeno foi de 0,12 MB.

No ensaio gráfico intermediário, o título tinha P50 de 80,73 ms e P95 de 95,45 ms. Com o cenário estático desenhado uma vez, esses valores ficaram em 8,36 e 26,25 ms. O contador de texturas aumentou 6,45 MB nesse menu. O custo do fundo sai ao entrar no mapa.

Os dois tamanhos aproximam-se porque o ponto inicial, a janela de blocos de 8 × 8 e os recursos visíveis são os mesmos. O mundo pequeno usou menos RAM que o original direto, mas sua mediana gráfica de 22,30 ms por quadro foi pior que os 11,37 ms do clássico, e o tempo até o quadro 60 aumentou. A geometria procedural ainda exige trabalho de CPU e GPU. Assim, não se pode prometer mais fluidez por trocar imagens por código. Os modos diferem também na quantidade de sistemas de jogo ativos. O custo dos arquivos no aparelho dependerá da exportação dos recursos dos dois modos.

## Repetir com partidas descartáveis

Use a raiz do projeto, Godot 4.3, Bash e Xvfb. A pasta de saída de cada bateria deve ser nova. Para repetir a coleta, importe também uma cópia separada da referência clássica e forneça seu caminho absoluto como primeiro argumento de medir_bruma.sh.

```bash
export GODOT=/caminho/para/Godot_v4.3-stable_linux.x86_64
temp=$(mktemp -d)
export XDG_DATA_HOME="$temp/data" XDG_CONFIG_HOME="$temp/config" XDG_CACHE_HOME="$temp/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$temp/fotos"
"$GODOT" --headless --import --path . -- --test-saves
"$GODOT" --headless --import --path . -- --test-saves
bash tests/run_world_tests.sh
python3 -B tests/run_wildlife.py "$temp/fauna"
python3 -B tests/test_revisao_fauna.py
function vespera_tela() {
  xvfb-run -a -s '-screen 0 1280x720x24' "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s "$PWD/tests/$1.gd" -- --test-saves --menu
}
vespera_tela bruma_fluxo
"$GODOT" --headless -s "$PWD/tests/bruma_fluxo.gd" -- --test-saves --menu --again
export VESPERA_OUT="$temp/fotos"
vespera_tela bruma_retorno
"$GODOT" --headless -s "$PWD/tests/bruma_grutas.gd" -- --test-saves --menu
XDG_DATA_HOME="$temp/host" "$GODOT" --headless --max-fps 60 -s "$PWD/tests/bruma_lan.gd" -- --test-saves --menu --host &
pid=$!
sleep 1
XDG_DATA_HOME="$temp/guest" "$GODOT" --headless --max-fps 60 -s "$PWD/tests/bruma_lan.gd" -- --test-saves --menu
wait "$pid"
bash tests/medir_bruma.sh /caminho/da/base/importada "$temp/medicoes"
```

A opção `--menu` em testes com SceneTree personalizada adia o catálogo do jogo clássico, como no lançamento normal. Os utilitários históricos continuam com a inicialização de sempre. Para reproduzir o vídeo do passeio, use `tests/bruma_passeio.gd` com uma nova raiz XDG, `VESPERA_MOVIE` apontando para uma pasta de saída inexistente e 24 no lugar de 60 em `--fixed-fps`. O roteiro reposiciona o ator entre tomadas para mostrar o acidente, a montaria e a entrada. Os quadros são capturas da engine. A sequência inclui 298 imagens e dura 12,42 s a 24 quadros/s.

Não houve teste em dispositivo Android, exportação de APK, simulação de campanha longa nessa linha ou medição do consumo de bateria. Para testar no celular, guarde a cópia da partida original, abra o menu, alterne a aparência e volte a **Original**, crie um mundo de teste, use o joystick e os botões, encontre a gruta pelo Guia, desça e suba, salve e reabra. Confira o mundo original separadamente. Teste a rede em dois aparelhos com a mesma versão e no mesmo Wi-Fi privado.
