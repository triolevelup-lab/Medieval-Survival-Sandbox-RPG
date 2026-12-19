# 0.10.3: medições da 0.10.2 e da 0.10.3 no mesmo computador e no mesmo dia

**Nenhum número antigo foi reaproveitado.** Como a 0.10.2 foi medida:

- de uma cópia exata do commit dela (`80f3e4e`), numa pasta separada;
- com a mesma ferramenta (`tools/texture_optimization/medir_memoria.gd`), nos mesmos lugares e na mesma ordem;
- 3 vezes cada versão, com a pasta de teste limpa antes de cada medição.

> **Onde foi medido.** Computador de desenvolvimento na nuvem:
>
> - Linux, Intel Xeon 2,10 GHz, 4 núcleos, 15 GB;
> - Godot 4.3 oficial;
> - **sem placa de vídeo**: as medições com tela usam renderização **por software** (Mesa llvmpipe numa tela virtual
>   de 1280 × 720).
>
> **Não é um celular. Nenhum número deste documento vem do Android.**
>
> A 0.10.3 foi medida antes de `config/version` mudar, por isso o log diz "versão do jogo 0.10.2" nas duas. O conteúdo
> medido é o da 0.10.3: atlas e SpriteFrames novos. A string de versão não carrega textura nenhuma.

## O que é cada número

São quatro coisas diferentes, e este documento não mistura umas com as outras.

| Tipo | O que é | Como foi obtido |
|---|---|---|
| **Simulação inicial** | estimativa feita antes da implementação (auditoria) | números da especificação, **não medidos aqui** |
| **Tamanho dos arquivos** | PNG no disco e `.ctex` importado (o que vai no pacote) | tamanho dos arquivos |
| **Memória importada (carregada)** | os bytes das texturas como o Godot as guarda depois de carregar (RGBA8, sem compressão) | cada textura do personagem lida de volta no jogo rodando (`get_image()`): largura, altura, formato, bytes |
| **Memória de vídeo medida** | o contador de memória de textura e de vídeo do próprio Godot | `RenderingServer.get_rendering_info()` (`TEXTURE_MEM_USED`, `VIDEO_MEM_USED`) com o jogo rodando |
| **RAM** | memória do processo inteiro | `VmRSS` de `/proc/<pid>/status` |

O PNG no disco **não** é a memória usada pela GPU. Um PNG de 226 KB vira 3,2 MiB de textura RGBA8 carregada.

## 1. Simulação inicial (não é resultado)

Números da auditoria feita antes de começar, citados da especificação:

- texturas carregadas: ~152 MiB;
- folhas do personagem: ~103,4 MiB;
- desenho efetivo: ~8,6 MiB;
- transparente: ~90 %;
- simulação após empacotar: ~12,5 MiB.

Eram estimativas. Os números reais estão abaixo.

## 2. Tamanho dos arquivos

| | 0.10.2: 41 folhas | 0.10.3: 5 páginas |
|---|---:|---:|
| PNG no disco | 1.509.543 B (1,44 MiB) | 853.689 B (0,81 MiB) |
| `.ctex` importado (WebP sem perdas; é o que vai no `.pck`/APK) | 457.238 B | 452.974 B |

O arquivo importado quase não muda. O WebP sem perdas da 0.10.2 já comprimia bem a área transparente. **A economia
não está no disco. Está na memória**, porque ao carregar cada textura é descomprimida para RGBA8 com todos os pixels,
inclusive os transparentes.

Fora do jogo, as 41 folhas originais continuam no repositório (`tools/texture_sources/player01_original/`: 4.038.674 B,
com os `.import`, os SpriteFrames de origem e o manifesto da
geração), com `.gdignore`.

**Exportação de teste:** um `.pck` gerado numa cópia descartável do projeto, com um preset Linux temporário que não
foi gravado no repositório, contém:

- 0 arquivos de `tools/texture_sources/`, `tools/texture_optimization/` e `tools/oficina_export/`;
- 0 folhas `_4dir_176x152`;
- as 5 páginas e a sombra;
- os 8 SpriteFrames.

## 3. Memória importada (carregada): medida no jogo rodando

Todas as texturas do personagem, lidas de volta com o jogo aberto: SpriteFrames do jogador + `visual_frames` de todos
os itens + a sombra do chão. Formato 5 = RGBA8, sem mipmaps. Foi igual nas 3 medições de cada versão.

| | 0.10.2 | 0.10.3 |
|---|---:|---:|
| Texturas | 42 (41 folhas + sombra) | 6 (5 páginas + sombra) |
| SpriteFrames / quadros | 8 / 1012 | 8 / 1012 |
| **Bytes carregados (RGBA8)** | **108.399.104 B (103,38 MiB)** | **12.293.120 B (11,72 MiB)** |
| Pixels | 27.099.776 | 3.073.152 |
| Pixels transparentes (alfa 0) | 26.042.645 (96,1 %) | 2.019.377 (65,7 %) |

**Redução: 91,66 MiB (−88,7 %).** Por categoria:

| Categoria | 0.10.2 | 0.10.3 |
|---|---:|---:|
| Corpo em terra | 7 folhas, 15,10 MiB | 1 página 512 × 1622, 3,17 MiB |
| Corpo na água | 3 folhas, 11,43 MiB | 1 página 512 × 1562, 3,05 MiB |
| Armaduras (Túnica e Peitoral, em terra e na água) | 20 folhas, 53,07 MiB (30,21 em terra + 22,86 na água) | 1 página 1024 × 1124, 4,39 MiB |
| Armas (espada, espada de madeira) | 8 folhas, 17,14 MiB | 1 página 512 × 388, 0,76 MiB |
| Ferramentas (machado, picareta, martelo) | 3 folhas, 6,53 MiB | 1 página 512 × 130, 0,25 MiB |
| Sombra do chão (fora do atlas, igual) | 0,10 MiB | 0,10 MiB |

**Comparação com a simulação.** As 5 páginas somam 11,62 MiB (11,72 com a sombra), abaixo dos ~12,5 MiB simulados.

A primeira versão da ferramenta (1.0.0) já usava 4 pixels de espaçamento entre regiões e fazia só o recorte justo.
Ela chegava a 10,33 MiB, mas a tela não ficava idêntica à da 0.10.2 (ver o relatório). A diferença de 1,29 MiB vem de
duas regras acrescentadas para a tela ficar idêntica:

- 1 pixel transparente em volta de cada recorte;
- alinhamento do recorte em coordenadas pares.

Elas estão descritas em `tools/texture_optimization/LEIA-ME.md` e no relatório. Os 65,7 % de pixels transparentes que
sobram são:

- a área fora do contorno do desenho dentro de cada retângulo recortado;
- a borda e o alinhamento;
- o espaçamento entre regiões;
- a sobra no fim de cada página.

## 4. Memória de vídeo medida (contador do Godot) e RAM

Média de 3 medições por versão. As 3 deram o mesmo valor de textura e de vídeo até o byte. O RSS variou no máximo
0,6 MiB entre as 3 medições.

| Cenário | Textura 0.10.2 | Textura 0.10.3 | Vídeo 0.10.2 | Vídeo 0.10.3 | RSS 0.10.2 | RSS 0.10.3 |
|---|---:|---:|---:|---:|---:|---:|
| Abertura (itens carregados, sem mundo) | 131,45 | 36,34 | 137,56 | 42,44 | 306,30 | 233,22 |
| Início do jogo (equipamento inicial) | 210,40 | 88,19 | 218,54 | 96,33 | 429,81 | 336,36 |
| Sem equipamento | 210,40 | 88,19 | 218,54 | 96,33 | 429,81 | 336,36 |
| Túnica Acolchoada | 210,40 | 88,19 | 218,54 | 96,33 | 429,81 | 336,36 |
| Peitoral de Madeira | 210,40 | 88,19 | 218,54 | 96,33 | 429,81 | 336,36 |
| Armas e ferramentas (todas usadas) | 210,40 | 88,19 | 218,54 | 96,33 | 430,31 | 336,86 |
| Entrando na água (lago azul) | 210,40 | 88,19 | 218,54 | 96,33 | 432,37 | 338,91 |
| Nadando (lago azul) | 210,40 | 88,19 | 218,54 | 96,33 | 432,38 | 338,92 |
| Boiando (lago azul) | 210,40 | 88,19 | 218,54 | 96,33 | 432,38 | 338,92 |
| Nadando (Rio Dourado) | 210,40 | 88,19 | 218,54 | 96,33 | 432,53 | 339,07 |
| Boiando (Rio Dourado) | 210,40 | 88,19 | 218,54 | 96,33 | 432,54 | 339,08 |

Valores em MiB.

- **Textura e vídeo: −122,20 MiB** em todos os cenários do jogo (−95,12 MiB na abertura).
- **RSS: −93,45 MiB** no jogo (−73,07 MiB na abertura).
- Buffers: 6,11 / 8,14 MiB, iguais nas duas versões.
- Memória estática do Godot: −0,07 MiB no jogo, −0,13 MiB na abertura.

Por que a memória não muda entre os cenários: as duas versões carregam **todas** as texturas do personagem na
abertura. O `Game` carrega todos os itens, e cada item segura os seus SpriteFrames. A comparação é justa: as duas
carregam o mesmo conjunto, nas mesmas cenas, com os mesmos equipamentos e as mesmas animações.

### Por que o contador do Godot caiu 122,20 MiB e os bytes carregados 91,66 MiB

122,20 = 91,66 × 4/3. O contador de memória de textura da Godot 4.3 (`drivers/gles3/storage/texture_storage.cpp`,
`texture_2d_initialize`, linha 764) chama `get_image_data_size(..., texture.mipmaps)`:

- o último parâmetro é um **booleano** ("tem mipmaps");
- `texture.mipmaps` vale 1 numa textura sem mipmaps (a quantidade de níveis);
- então **toda textura 2D é contada como se tivesse a cadeia inteira de mipmaps** (+1/3).

A textura enviada à GPU tem só o nível 0, porque a importação é sem mipmaps nas duas versões.

Portanto:

- a redução de **bytes de textura de fato** é de **91,66 MiB**;
- o contador do Godot mostra 122,20 MiB porque infla tudo em 1/3, nas duas versões igualmente;
- no Android, um GPU real aloca o que a textura tem (nível 0) mais o que o driver acrescentar. Esse acréscimo não pode
  ser medido aqui.

### RAM

Com renderização por software (llvmpipe), as texturas "de vídeo" moram na RAM do processo. Por isso o RSS caiu
93,45 MiB, perto dos 91,66 MiB de texturas. **Num celular com GPU a divisão entre RAM e memória de vídeo é outra.**
A queda de memória de textura vale lá também, mas este número de RSS não. O Android não foi medido.

## 5. Desempenho (renderização), para confirmar que nada piorou

`tools/world_authoring/benchmark_render.gd`, 8 s por cena. Foram 2 rodadas alternadas: 0.10.2, 0.10.3, 0.10.2,
0.10.3.

| Cena | Chamadas de desenho 0.10.2 / 0.10.3 | Tempo médio por quadro 0.10.2 (2 rodadas) | 0.10.3 (2 rodadas) |
|---|---:|---:|---:|
| Início (parado) | 153,0 / 153,0 | 15,63 / 16,40 ms | 14,10 / 14,04 ms |
| Lago azul (parado) | 258,2 / 258,2 | 14,06 / 14,58 ms | 15,63 / 13,25 ms |
| Rio Dourado (parado) | 225,0 / 225,0 | 14,10 / 12,96 ms | 14,91 / 11,61 ms |
| Margens floridas | 305,0 / 305,0 | 14,48 / 15,44 ms | 16,27 / 13,91 ms |
| Andando junto ao rio | 162,4 / 162,4 | 14,05 / 13,68 ms | 13,41 / 12,78 ms |
| Nadando no lago | 61,1 e 61,0 / 61,1 e 61,1 | 11,99 / 11,04 ms | 11,82 / 11,04 ms |
| Parado na água | 61,0 / 61,0 | 11,07 / 11,43 ms | 13,23 / 10,96 ms |

- As **chamadas de desenho são idênticas**. A única variação é a cena "nadando no lago", que deu 61,0 ou
  61,1 conforme a rodada (na 0.10.2 deu uma de cada), porque a média depende do momento da animação.
- O tempo por quadro varia de rodada para rodada dentro do ruído da renderização por software, sem tendência.
- Abertura com tela: 1394 / 1458 ms na 0.10.2 e 1379 / 1428 ms na 0.10.3.
- Não houve mudança de processamento: o shader é o mesmo e cada quadro continua sendo 1 retângulo por camada.

## Arquivos brutos

Os logs e os JSON destas medições ficaram fora do repositório: são saídas da ferramenta. Para refazer:

```
godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=clean
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . \
    --script res://tools/texture_optimization/medir_memoria.gd -- --test-saves --out=medidas.json
```

Para a 0.10.2, rode o mesmo numa cópia do commit `80f3e4e`, com este `medir_memoria.gd` copiado para lá.
