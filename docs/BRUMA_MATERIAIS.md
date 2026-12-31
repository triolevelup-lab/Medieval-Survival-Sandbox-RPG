# Véspera — Oficina, escudos e Atlas das Magias

Entre por **Criar mundo** ou abra uma partida por semente. Para testar receitas livremente, use o sandbox. Para sentir a progressão por XP e o custo de cada peça, escolha Sobrevivência. **Mundo original** continua abrindo a 0.11.0. Guarde uma cópia da partida antes de experimentar uma versão de desenvolvimento.

![As oito escolas e seus ramos, na Godot](bruma/materiais/atlas.png)

## Como fazer a primeira espada

1. Toque no tronco ou na rocha. Em terreno livre, o personagem caminha até o alcance de coleta. O controle manual interrompe a aproximação. Se uma barreira impedir a caminhada, contorne-a. Não há busca automática de uma rota longa.
2. Para começar sem ir à gruta, combine uma madeira com uma rocha. A receita da **Espada de Granito da Aurora** pede dois granitos e uma madeira do tipo escolhido. A Aurora cura 2 de vida ao colher flores.
3. Para reproduzir a espada da imagem abaixo, explore as Cerejeiras, procure veios vermelhos nas paredes da gruta e colha uma orquídea dos Campos de Vidro. Em **Criar → Equipamento** escolha **Espada**, **Rubi**, **Cerejeira** e **da Geada**. A oficina mostra a origem e o saldo de cada ingrediente. São dois rubis, uma madeira de cerejeira e uma orquídea vítrea. Golpes físicos desaceleram o alvo.
4. Toque em **Fabricar e equipar**. A peça permanece na bolsa e ocupa um espaço de equipamento. A cor da lâmina vem do minério. O acabamento usa a madeira escolhida. Para trocar uma peça sem repetir a receita, abra **Bolsa → Equipar**.
5. Crie um escudo ou broquel. Ele fica na outra mão. Olhe para o inimigo e segure **Defender** ou a tecla **R**. O escudo protege um arco maior e reduz mais a velocidade. O broquel deixa caminhar mais depressa. A guarda deixa as costas expostas e fica indisponível ao nadar ou cavalgar.

![Oficina e custo dos materiais](bruma/materiais/oficina.png)

Em **Criar → Comparar**, veja como a peça afetaria seus seis atributos antes de fabricá-la. O painel considera os talentos e os demais equipamentos, inclusive se a runa especial já estiver ativa. Também é possível tocar no ícone de um equipamento na **Bolsa**. Se já estiver equipado, o painel mostra os bônus com e sem ele. O botão **Voltar** conserva a seleção da receita ou a página da bolsa.

![Comparação entre espada de rubi e lança de ouro](bruma/materiais/comparar.png)

![Armas e escudos na mão em repouso, bloqueio e golpe](bruma/materiais/armas.png)

## De onde vêm os materiais

| Região | O que procurar |
|---|---|
| Campinas | Carvalho, bétula e nogueira, distinguíveis pelo tronco. Granito nas rochas. |
| Bosque | Pinho, cedro e xisto. |
| Neve | Pinho e mármore. |
| Sertão | Arenito e fibras dos cactos. |
| Cerejeiras | Cerejeira e xisto. |
| Mangue de Âmbar | Madeira de mangue, arenito e junco âmbar. |
| Campos de Vidro | Quartzito e ingredientes vítreos. |
| Mata Lunar | Madeira lunar, basalto e lírio lunar. |
| Gruta | Basalto e 12 tipos de veio, incluindo ouro, diamante e lápis-lazúli. |
| Provisões e mercador | Madeira e pedra comuns. Essas duas opções conservam os materiais dos primeiros mundos por semente. |

Em **Construir** ou pelo botão ao lado do material na **Bolsa**, escolha parede, piso ou cerca e confira a amostra antes de posicionar. Há 16 acabamentos, 9 de madeira e 7 de pedra. Cada peça custa uma unidade. Pisos permitem passagem. Cercas e paredes bloqueiam. **Desmontar** devolve a matéria-prima correspondente em Sobrevivência. Também é possível usar as madeiras na sela e as pedras na chave dimensional. A construção deste modo usa a grade por células. A construção modular e a pecuária completas continuam disponíveis no mundo original.

[Construção](bruma/materiais/construir.png) · [Bolsa](bruma/materiais/bolsa.png) · [Guarda](bruma/materiais/defesa.png)

## O que muda entre os equipamentos

A oficina combina 12 formas × 19 componentes principais (12 minérios e 7 rochas) × 9 madeiras × 16 runas. São **32.832 variantes fabricáveis**, com 32.832 nomes, 32.832 miniaturas distintas e 18.377 combinações de seis atributos. A comparação das miniaturas considera os pixels RGBA, incluindo cor. Formas, movimentos e efeitos se repetem de maneira intencional. Duas receitas podem dar os mesmos números. O equilíbrio entre todas as escolhas ainda precisa de partidas longas.

| Espaço | Função |
|---|---|
| Arma | Espada atinge um arco. Machado rende mais madeira. Arco ataca a distância. Cajado economiza mana. Lança alcança mais longe que a espada. Adaga tem intervalo curto. |
| Defesa | Escudo e broquel equilibram ângulo de proteção e mobilidade. |
| Pés | Botas aumentam a velocidade. |
| Talismã | Anel fortalece magia. Amuleto aumenta a vida máxima. |
| Ferramenta | Picareta melhora a extração de minério. |

Os atributos se somam entre os cinco espaços. A mesma runa em duas peças ativa a habilidade especial uma vez. Aurora e Seiva curam na coleta. Ecos e Lua ajudam a recuperar mana. Geada desacelera o inimigo. Dunas melhora a extração de rochas. Ocaso, Maré e Estrelas recompensam vitórias com vida, mana ou XP. Ventos melhora a corrida. Cinzas, Tempestade e Chama reforçam fogo, eletricidade e combate próximo. Céu estende a mira. Vazio pune inimigos feridos. Bruma devolve mana ao bloquear.

O jogo calcula a receita e desenha a miniatura quando precisa dela. A janela libera a página ao fechar. O catálogo completo só é percorrido pela ferramenta de teste. Os 2.304 identificadores numéricos anteriores continuam válidos. Os novos IDs acrescentam a madeira e, quando necessário, a rocha. Uma parede histórica marcada como `built` continua sendo uma parede de madeira.

## Como gastar os pontos

Abra **Talentos → Atlas arcano**, toque numa escola e escolha o feitiço. Toque em um nó para ver custo, requisito e efeito. Primeiro aprenda **Despertar**. Cada desbloqueio custa **um ponto**. Você começa com dois pontos arcanos e recebe mais dois ao passar de nível. O nível 2 chega com 22 XP. Cada árvore de feitiço tem uma raiz, três ramos e nove melhorias finais. São **32 feitiços e 384 melhorias**, totalizando **416 nós**. Os 12 tipos de melhoria se repetem entre feitiços e alguns têm efeitos próprios, como ampliar uma área ou prolongar a proteção.

A magia aprendida fica ativa. Feche o painel, toque no atalho da magia ou aperte **Q** e toque no alvo. Para efeitos centrados no personagem, toque nele. **Usar magia padrão** volta ao ataque mágico do caminho de vocação. O caminho anterior de dez etapas continua separado, com uma escolha disponível por nível até o limite de dez. Recomeçar esse caminho não devolve pontos arcanos. No sandbox, a compra é livre e os pré-requisitos continuam valendo.

![Seleção de um ramo de Fenda](bruma/materiais/talentos.png)

| Escola | Feitiços |
|---|---|
| Ruptura | Fenda, Abalo, Lenhador, Escavação |
| Fogo | Brasa, Explosão, Cone de fogo, Cinzas |
| Gelo | Agulha, Nevasca, Estase, Geada |
| Tempestade | Raio, Corrente, Vendaval, Trovão |
| Natureza | Raízes, Colheita, Espinhos, Seiva |
| Luz | Alento, Aurora, Clarão, Sentinela |
| Sombra | Dreno, Pavor, Ceifa, Eclipse |
| Éter | Passo, Refluxo, Pulso, Transfusão |

**Fenda** rompe uma linha de até quatro células naturais no nível inicial. **Escavação** abre até seis células de rocha e minério. **Abalo** atua em cruz. **Lenhador** derruba árvores próximas. A colheita passa pela mesma rotina de recursos da ferramenta manual. O terreno editado e o saldo ficam registrados no mundo. As magias respeitam estruturas do jogador, água, objetos protegidos e o avião. Um lançamento inválido não consome mana. [Veja Fenda em ação](bruma/materiais/ruptura.png).

## Cooperação e gravação

Todos precisam da mesma versão do protocolo local VSP2. A equipe compartilha bolsa, XP, vida, talentos e equipamento. O anfitrião fabrica e decide o feitiço ativo. O convidado pode mirar, lançar, colher, defender e construir. Se a magia ou o mapa mudar enquanto o convidado mira, o comando antigo perde a validade. O anfitrião resolve custos e efeitos. Use rede privada de confiança. Dois processos no mesmo computador passaram na validação. Faltam aparelhos reais, quatro jogadores e simulação de perdas de conexão.

O saldo arcano é calculado a partir do nível e dos nós comprados, registrados em uma máscara por feitiço. Abrir uma partida por semente sem a nova árvore preserva o XP. Não há conversão da partida clássica. Evite abrir um mundo atualizado com um executável mais antigo.

## Inspirações consultadas

- [Ars Nouveau](https://www.arsnouveau.wiki/category/sourcecraft/entry/getting_started) inspirou usos de magia para transformar terreno, além do combate.
- [Tinkers’ Construct](https://www.curseforge.com/minecraft/mc-mods/tinkers-construct) serviu como referência para construir ferramentas por componentes.
- [Path of Exile](https://www.pathofexile.com/passive-skill-tree) motivou a visão geral de caminhos ligados e o investimento ao subir de nível.
- [Grim Dawn](https://www.grimdawn.com/guide/items/components/) inspirou componentes que concedem habilidades. Aqui as runas disparam efeitos em eventos como bloqueio, coleta e vitória.

Os desenhos, nomes das combinações, custos, feitiços e implementação são próprios de Véspera.

## Validação

Base `a93aad43f0466ac7ed61304aeae74f45e39f1656`. Primeira bateria publicada em `ebf1c3f808853d14a7d497b8ee5c5d283bd5e9c1`. Código com o comparador e as correções de Maré e Passo em `5817f7a66e4bda593faa4e919dc9b0df56469495`. Os testes usam mundos isolados e alguns preparam estoques, terreno livre, barreiras e criaturas. As imagens são capturas da Godot. A prancha com quatro conjuntos foi montada na engine para comparar poses. O filme usa uma clareira preparada, duas árvores reais no sistema de coleta e ingredientes de laboratório para a forja.

### Resultados

| Ensaio | Passaram | Falhas | O que foi observado |
|---|---:|---:|---|
| Catálogo | 33.423 | 0 | Custos, recusa por falta de ingrediente, IDs, bônus, miniaturas e compra única de todos os nós. |
| Materiais e reabertura | 123 + 10 | 0 | Coleta, toque, estoque, comparação, fabricação, guarda, custos, montagem, devolução, viagem, preservação em novo processo. Inclui oito gravações de captura. |
| Armas | 225 | 0 | Equipamento, movimento, mãos, cores e troca de representação. |
| Magias e runas | 211 | 0 | Efeitos das 32 magias, 16 runas, alvos válidos, custo, recarga, obstáculos, proteção das montarias e liberação dos efeitos. |
| Fluxo, retorno e grutas | 60 + 11 + 66 + 121 | 0 | Abertura, toque, persistência, portal, grutas em 24 sementes, aparência, avião e acesso ao jogo clássico. |
| Cooperação dos materiais | 18 + 22 | 0 | Anfitrião e convidado, equipamento e guarda, comando antigo, mapa errado, construção e restituição. |
| **Subtotal da linha de sementes** | **34.290** | **0** | Clone local limpo de 5817f7a, incluindo a execução gráfica. A bateria LAN anterior também terminou com sucesso nos dois processos, fora da contagem. |
| Suíte histórica | 1.173 | 0 | Executada nesta etapa antes dos últimos ajustes isolados em Véspera. Sem mudanças nos scripts, cenas e artes clássicos. |
| **Total** | **35.463** | **0** | Verificações automáticas, sem somar as repetições. |

A maior parte da contagem é uma verificação composta por receita. Isso não equivale a dezenas de milhares de batalhas ou avaliações artísticas individuais. O relatório do teste histórico de natação registrou uma diferença de 954 pixels em uma das seis posições com empate numérico junto ao lago azul. O teste e o shader passaram com os critérios originais. A pendência histórica continua aberta.

A primeira versão do ensaio de materiais usou uma área protegida pelo avião. A montagem foi levada para uma área livre e a proteção dos destroços permaneceu coberta. A primeira demonstração ficou sem madeira para o escudo. A oficina recusou a compra e a gravação seguinte incluiu uma segunda árvore. A revisão independente identificou dois problemas de interação entre bônus. Ímpeto encobria a duração adicional de Passo, e uma vitória com a reserva cheia podia perder a recuperação de Maré antes de pagar o lançamento. A correção 6c66ac5 tem testes para ambos. A demonstração final tem 646 quadros a 24 quadros por segundo.

Ainda faltam Android físico, balanceamento em campanhas, interrupções de escrita no formato por semente e rede entre aparelhos distintos. As baterias extras de fauna, integridade e streaming do mundo clássico têm resultados próprios em relatórios anteriores e não entram nesta contagem. Nenhum APK foi gerado.

### Custo de abrir uma partida pequena

Comparação entre a base e `ebf1c3f`, antes da tela Comparar e dos dois ajustes de efeito. Linux Debian 13, AMD EPYC 9V45 com cota de dois núcleos, Godot 4.3 stable 77dcf97d8, janela 1280 × 720 em Xvfb, Mesa 25.0.7 llvmpipe. Três processos por versão em ordem A B B A A B, com perfis isolados. Mundo pequeno, semente **maré**, posição inicial. Mediana das três medições por coluna. 1 MB = 1.000.000 bytes.

| Métrica | Base | Com materiais | Diferença |
|---|---:|---:|---:|
| RSS do processo | 319,28 MB | 324,30 MB | +5,02 MB |
| Pico RSS mediano | 319,28 MB | 324,30 MB | +5,02 MB |
| Maior pico entre as três amostras | 340,23 MB | 346,25 MB | +6,02 MB |
| Memória estática da Godot | 40,80 MB | 42,51 MB | +1,71 MB |
| Texturas da Godot | 25,74 MB | 25,74 MB | 0,00 MB |
| Nós | 178 | 182 | +4 |
| Até o quadro 60 | 2.382,66 ms | 2.453,98 ms | +71,32 ms |
| Quadro mediano | 20,88 ms | 20,96 ms | +0,08 ms |
| P95 | 31,54 ms | 32,05 ms | +0,51 ms |
| P99 | 37,58 ms | 35,22 ms | −2,36 ms |
| Máximo por rodada, mediana | 39,12 ms | 37,17 ms | −1,95 ms |

O RSS variou de 318,80 a 340,23 MB na base e de 322,50 a 346,25 MB com materiais. Essa dispersão é maior que a diferença entre medianas. Houve aumento da memória estática. As três rodadas curtas não bastam para atribuir todo o aumento do RSS ao código. As leituras de memória se sobrepõem. O tempo até o quadro 60 inclui inicialização da cena e simulação. As amostras de quadro medem os 180 intervalos seguintes com o relógio real. O passo fixo só governa o tempo simulado. O teste não percorre o catálogo, nem mede campanhas longas ou o consumo de um celular.

As saídas individuais das duas rodadas estão no pacote externo de evidências da entrega. Abaixo estão os comandos para repetir a medição.

### Conferência com o comparador

Nova sequência em perfis e clones limpos, base e 5817f7a, com o mesmo método. Cinco processos por versão. A ordem foi A B B A A B B A A B. Acrescentamos os últimos dois pares porque no terceiro processo da revisão apareceu um quadro de 114,17 ms. Estes são os resultados com todas as rodadas incluídas.

| Métrica | Base | 5817f7a | Diferença |
|---|---:|---:|---:|
| RSS mediano | 318,74 MB | 324,88 MB | +6,14 MB |
| Maior pico | 319,28 MB | 325,13 MB | +5,85 MB |
| Estática | 40,80 MB | 42,57 MB | +1,76 MB |
| Texturas | 25,74 MB | 25,74 MB | 0,00 MB |
| Até o quadro 60 | 2434,68 ms | 2442,22 ms | +7,53 ms |
| Quadro mediano | 19,95 ms | 20,54 ms | +0,59 ms |
| P95 | 31,61 ms | 32,14 ms | +0,52 ms |
| P99 | 36,71 ms | 39,08 ms | +2,37 ms |
| Mediana dos máximos | 42,14 ms | 43,97 ms | +1,83 ms |
| Maior quadro observado | 59,67 ms | 114,17 ms | +54,50 ms |

Os tempos foram medidos na posição inicial, sem menus abertos. O teste não isola a origem de um quadro lento. Não atribuímos o pico à oficina nem o descartamos. O intervalo longo segue como ponto a investigar na exploração e em aparelho.

### Reprodução

Em cada clone isolado, defina `GODOT` com o caminho do binário 4.3. Use Linux com Xvfb, Bash e GNU timeout. O executável e o cache da engine ficam fora do Git. A primeira importação pode emitir os erros conhecidos de `pixel_font.fnt` e `pixel_theme.tres`. A segunda leu os recursos com sucesso. A alteração local de `pixel_font.png.import` que a engine produziu no clone foi mantida fora da entrega.

```bash
perfil=$(mktemp -d)
export XDG_CONFIG_HOME="$perfil/config" XDG_DATA_HOME="$perfil/data" XDG_CACHE_HOME="$perfil/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
"$GODOT" --headless --import -- --test-saves --menu
"$GODOT" --headless --import -- --test-saves --menu
bash tests/testar_materiais.sh
bash tests/run_world_tests.sh
```

Para a memória, repita em cada revisão com um novo perfil por processo. A sonda imprime uma linha JSON precedida de `VESPERA`.

```bash
xvfb-run -a -s '-screen 0 1280x720x24' "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s "$PWD/tests/bruma_ram.gd" -- --test-saves --menu small
```

Para refazer a demonstração, use perfil isolado, destino novo e FFmpeg para juntar os quadros.

```bash
export VESPERA_MOVIE="$perfil/quadros"
xvfb-run -a -s '-screen 0 1280x720x24' "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 24 -s "$PWD/tests/bruma_filme.gd" -- --test-saves --menu
ffmpeg -framerate 24 -i "$VESPERA_MOVIE/%04d.png" -pix_fmt yuv420p -preset fast -crf 16 -movflags +faststart "$perfil/oficina.mp4"
```
