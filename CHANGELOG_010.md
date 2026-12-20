# 0.10.0 — Expansão do mundo, Bosque das Cerejeiras, Rio Dourado e sprites definitivos

Atualização feita em cima da 0.9.0, sem recriar o projeto. Continuam iguais:
- os sistemas da 0.9.0 e de antes: chunks, biomas, terrenos, água azul, cavernas por dentro, copas transparentes,
  painel de depuração, coleta, criação, bancadas, construção com martelo, portas e telhados;
- o mapa da 0.9.0: cada pixel antigo de terreno, bioma e densidade, mais o `map_id`, a semente, as coordenadas, os IDs
  dos objetos, os marcadores, as regiões, os rios e os lagos;
- os saves `user://save_game.json` e `user://world_save.json`, e a **versão 4** do save (não existe v5);
- o `world_id = "demo_world"` e o nome do projeto (mesma pasta de save);
- a escala do jogo e a pixel art.

O relatório completo (os 17 itens pedidos) está em **`docs/010_RELATORIO.md`**. Outros documentos:
- auditoria e plano, escritos antes das mudanças: `docs/010_AUDITORIA_E_PLANO.md`;
- assets integrados, sem uso e pendentes: `docs/010_ASSETS_PENDENTES.md`;
- medições: `docs/010_MEDICOES.md`;
- capturas de tela: `docs/010_capturas/`.

> **Aviso honesto:** a versão foi executada na Godot 4.3, num computador Linux na nuvem: testes automáticos sem
> janela, ferramentas, medições e capturas de tela. **Não foi testada num aparelho Android nem dentro do editor.** O
> roteiro para o celular está no relatório, item 14.

## O que mudou

- **Mundo expandido para o oeste:** +256 colunas, e o mapa passa de 1024 × 1024 para **1280 × 1024 tiles**. A área
  nova vai do x −256 ao −1. Nenhum tile antigo mudou; o teste A compara as três imagens pixel a pixel.
  - Uma terra nova a oeste, ligada ao continente pelo **Istmo do Oeste**, no norte gelado.
  - Na terra nova ficam florestas temperada e tropical, pinheiral, norte gelado e, no centro, o Bosque das
    Cerejeiras.
- **Bioma novo: Bosque das Cerejeiras** (`pink_blossom_grove`), com ~80 mil tiles:
  - grama rosa e estradas de terra rosa com cruzamentos, tudo feito com a sua folha 1000057175;
  - cerejeiras, macieiras floridas, glicínias e as duas árvores rosa novas da folha;
  - duas pedras rosa mineráveis;
  - flores, tufos, arbusto e pedrinhas rosa como decoração.
- **Rio Dourado:** nasce numa lagoa no norte do bosque (Nascente Dourada) e corre para o sul até o mar.
  - Tem água funda, que bloqueia, e rasa, que dá para atravessar.
  - **4 vaus** onde as estradas cruzam.
  - Anima como a água azul.
  - **A arte da água dourada é provisória:** é a água azul com a paleta trocada para dourado.
- **Habitat por espécie:** cada árvore e cada pedra tem a sua lista de biomas e de terrenos.
  - Acabou pinheiro nevado na grama, árvore de outono no pinheiral, palmeira na floresta temperada e cerejeira fora
    do bosque rosa.
  - Em 61 012 posições do mapa inteiro há zero combinações inválidas.
- **Resistência por tamanho:**
  - pequena 2 de vida e 2 madeiras;
  - média 3 e 3;
  - grande 5 e 5;
  - gigante 8 e 8.

  As árvores antigas de ~60 px (carvalhos originais e as provisórias da 0.8.0) passaram a pequenas.
- **Pedras auditadas:** a resistência e a recompensa continuam as da 0.9.0, de acordo com o tamanho:
  - pequena: 2 golpes e 1 pedra;
  - média: 4 golpes e 2 pedras (as rochas da 0.8.0, 3 golpes);
  - grande: 6 golpes e 3 pedras.

  A regra nova é de lugar: a variante grande só nasce em ambiente rochoso (montanhas e terras altas; frio para as
  nevadas, seco para as desérticas). As pedras rosa são médias.
- **Avião definitivo** com a sua folha 1000057173:
  - 66 das 70 peças em uso, sem redimensionar;
  - 68 partes montadas;
  - 26 retângulos de colisão que seguem o desenho;
  - partes deitadas no chão;
  - transparência da cabine quando o jogador passa atrás;
  - início livre;
  - `placeholder = false`. A ilustração completa da folha foi usada só como referência.
- **Entradas e saídas das cavernas** com a sua folha 1000057174:
  - a Gruta do Bosque, na floresta densa, usa a arte de **raízes**;
  - a Caverna da Montanha e as Cavernas Profundas, nas montanhas, usam a arte de **rocha**;
  - a versão **escura** fica do lado de fora, e a **iluminada** na saída de dentro;
  - as laterais têm colisão.

  O interior das cavernas não mudou. Para caber na tela, as imagens foram reduzidas a 1/3: cada pixel é um pixel da
  folha, sem filtro e sem cor nova.
- **"O registro manda":** uma árvore ou pedra que você já mexeu continua do jeito que você deixou, mesmo quando a
  regra de habitat mudou a espécie daquele lugar. Por isso o save continua na versão 4, sem migração.
- **Correção:** o arquivo `overworld.tres` tinha uma região (`r10_1`) repetida 6 vezes, por um erro da ferramenta de
  expansão na etapa 3. A ferramenta e o arquivo foram corrigidos, e um teste novo impede blocos repetidos.
- **Testes:**
  - testes novos de A a K (`tests/world_tests_010.gd`), incluindo livro de receitas, combate e slimes pela interface
    de verdade;
  - bateria completa: 22 fases, 537 verificações, 0 falhas; validador do mundo sem problemas;
  - um save real da 0.9.0, gravado pelo código da 0.9.0, em `tests/fixtures/save_090/`;
  - a bateria completa em `tests/run_world_tests.sh`.
- **Ferramentas:**
  - `expand_world_010.py` expande o mapa;
  - `user_pink_blossom.py`, `user_aircraft.py` e `user_caves.py` recortam as folhas;
  - `golden_water.py` gera a água dourada;
  - `habitats.py` aplica a matriz de habitats;
  - `capture_world.gd` faz capturas de tela, inclusive dentro das cavernas;
  - o medidor de desempenho ganhou a rota oeste.

## Arte provisória e pendente

Ainda falta:
- a água dourada;
- os estágios de dano e queda das árvores e pedras rosa;
- os tocos das árvores rosa.

Os terrenos da 0.8.0 continuam como estavam. Lista exata em `docs/010_ASSETS_PENDENTES.md`.

## Save

Abrir na 0.10.0 um save da 0.9.0 funciona: a versão continua 4, nada é migrado e o progresso continua. Isso foi
testado com um save real gravado pela 0.9.0. **Voltar para a 0.9.0 com um save que passou pela 0.10.0 não foi
testado.** A 0.9.0 não conhece a área nova: o que for feito lá não aparece nela, e não se sabe onde ela colocaria um
jogador que está na área nova.
