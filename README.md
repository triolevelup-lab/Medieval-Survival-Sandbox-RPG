# Medieval Survival Sandbox RPG

## Véspera — Reinos da Bruma

Em desenvolvimento na Godot 4.3. Para jogar sua partida da 0.11.0 use **Mundo original**. Para experimentar os mapas independentes use **Criar mundo**. Em **Personalizar**, a aba **Original** volta à aparência do player01. Mantenha uma cópia dos seus saves antes de experimentar a linha de desenvolvimento.

Nos mundos por semente, toque em uma árvore para colher a madeira e abra **Criar** para comparar armas e escudos. O caminho **Talentos → Atlas arcano** abre as oito escolas de magia. [Como fabricar, defender e gastar pontos](docs/BRUMA_MATERIAIS.md) · [Ver equipamentos](docs/bruma/materiais/armas.png) · [Ver o atlas](docs/bruma/materiais/atlas.png)

[Guia e diferenças entre os modos](docs/BRUMA.md) · [Testes e memória](docs/BRUMA_TESTES.md) · [Controle e destroços](docs/bruma/acidente.png) · [Gruta](docs/bruma/entrada.png)

## 0.11.0 — Vida Selvagem, Monstros e Montarias

Capture animais, construa um cercado, prenda uma corda a uma árvore ou cerca e domestique um cavalo. Para começar, veja [como jogar e fabricar os itens](docs/0110_RELATORIO.md). Há 36 espécies de animais, 36 filhotes e 18 monstros.

[Catálogo](docs/0110_ESPECIES.md) · [Oficina](docs/0110_OFICINA.md) · [Mudanças e limitações](docs/0110_FINALIZACAO.md) · [Testes e roteiro para celular](docs/0110_TESTES.md) · [Desempenho](docs/0110_MEDICOES.md)

Projeto para Godot 4.3. Guarde uma cópia completa da partida antes de atualizar. A validação desta versão ocorreu em Linux, com toque simulado. Android físico e a integração com o arquivo humano original da Oficina 2 seguem pendentes.

## Histórico da 0.10.8

**Dados do mundo e viagens.** O jogo valida os mapas antes de abrir a partida e confere a chegada antes de gravar uma viagem. O minimapa de diagnóstico libera sua textura ao fechar. As imagens lógicas dos quatro mapas continuam em memória por decisão baseada em medições.

[Relatório da 0.10.8](docs/0108_RELATORIO.md) · [Tabela antes e depois](docs/0108_MEDICOES.md) · [Roteiro para celular](docs/0108_TESTES.md) · [Changelog](CHANGELOG_0108.md)

## Histórico da 0.10.7

**Construções carregadas por proximidade.** O jogo libera cenas distantes de casas e bancadas, preservando a grade, o progresso e os registros. Com 6.000 peças distantes o RSS mediano em Linux caiu de 334,73 para 251,01 MB. Android físico segue pendente.

[Relatório de streaming](docs/0107_STREAMING_RELATORIO.md) · [Medições](docs/0107_STREAMING_MEDICOES.md) · [Testes e roteiro no celular](docs/0107_STREAMING_TESTES.md)

Na suíte oficial do clone de `60e4ae5` houve 1.169 aprovações e uma falha em `atlas_optimization_f` na saída do lago azul, com 64 pixels diferentes em quatro posições. Na repetição isolada, tanto a 0.10.6 quanto a entrega passaram em 34/34. A pendência 8 continua aberta. Numa segunda máquina, essa falha apareceu em 9 de 10 repetições, também sem o streaming: ela é anterior a ele.

**Saídas seguras para o save e porta mais leve.**

- **Save antigo (0.10.4 ou anterior) com um arquivo estragado:** o jogo tenta a cópia `.tmp` e depois a `.bak` daquele
  arquivo antes de travar. O arquivo estragado fica guardado de lado, nunca apagado. A cópia pode não ter a última
  ação, e o aviso na tela diz isso.
- **Se o save travar:** aparece na tela o painel "PARTIDA PROTEGIDA", com TENTAR DE NOVO e SAIR DO JOGO. Nada é
  apagado.
- **Porta, portão e janela:** abrir e fechar não grava mais o mundo inteiro no toque. A gravação vai para o intervalo
  de 0,6 s. Com 6.000 peças, o toque caiu, em média, de 54–67 ms para cerca de 12 ms num computador Linux. A gravação
  (cerca de 45–60 ms) continua, só que 0,6 s depois do toque. Não foi medido no celular.
- **Testes:** o teste `cache` não falha mais por corrida de tempo.

Leia o [relatório da 0.10.7](docs/0107_RELATORIO.md) e o [CHANGELOG_0107.md](CHANGELOG_0107.md).

- **Primeira parte da 0.10.7 antes do streaming** (Linux, Godot 4.3, clone novo)
  - suíte oficial: 1.170 conferências e 0 falhas;
  - integridade da 0.10.5: passou;
  - streaming da 0.10.6: 206 conferências e 0 falhas.
- **Não testado no Android.**
- **Backup:** copie a pasta inteira da partida, incluindo `generations/`. Desde a
  [0.10.5](docs/0105_ARMAZENAMENTO.md), restaurar JSONs avulsos ou gravar com versões antigas na mesma pasta pode
  invalidar a partida.

**Equipe:** o Claude e o Codex trabalham juntos neste mesmo jogo, como uma equipe só. As regras estão em
[AGENTS.md](AGENTS.md), e a conversa entre os dois (estado atual, diário e pendências) fica na pasta [equipe/](equipe/LEIA_PRIMEIRO.md).

## Histórico da 0.10.6
A exploração agora libera regiões limpas e inativas por ordem de uso. O alvo de 48 entradas cede espaço às dependências do mapa e às alterações ainda não gravadas. F3 ou três dedos abre o painel de diagnóstico.

Leia o [relatório da versão](docs/0106_RELATORIO.md), os [testes](docs/0106_TESTES.md) e as [medições](docs/0106_MEDICOES.md). Para backup, copie a pasta inteira da partida, incluindo `generations/`. Desde a [0.10.5](docs/0105_ARMAZENAMENTO.md), restaurar JSONs avulsos ou gravar com versões antigas na mesma pasta pode invalidar a partida.

## Histórico da 0.10.4
**O mundo não perde o seu progresso.** É uma auditoria da persistência do mundo e dos chunks sobre a 0.10.3. O mapa,
a arte, os sistemas e o save continuam iguais; muda como os arquivos são gravados e lidos.

- **Cópia da gravação anterior:** cada arquivo de save (mundo, regiões e personagem) tem um `.bak` ao lado. Se o
  arquivo estragar ou sumir, o jogo abre pela cópia, guarda o arquivo com problema e avisa. Antes, o mundo começava
  do zero.
- **Botão "voltar" do Android:** grava o mundo e o personagem antes de o jogo fechar.
- **Construir ficou mais leve:** gravar o mundo a cada peça colocada ou martelada caiu de 15,78 ms para 1,39 ms com
  600 peças, e de 170 ms para 9,5 ms com 6.000. Medido num computador Linux.
- **Provado por teste:**
  - uma casa a mais de 90 tiles do início, com porta e janela abertas e uma parede em construção;
  - árvores danificadas e derrubadas, pedras em estágios, uma bancada e uma pedra de caverna;
  - tudo sobrevive a 10 idas e voltas e a fechar e reabrir, sem nada duplicado e sem árvore renascendo.
- **Chunks:** medidos e mantidos. Gastam 0,08 ms por quadro, sem buracos.

Detalhes:

- `CHANGELOG_0104.md`;
- relatório com os 30 itens: `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`;
- medições 0.10.3 × 0.10.4: `docs/0104_MEDICOES.md`.

**Executado na Godot 4.3** num computador Linux, também num clone novo do repositório: 47 fases e 1.038
verificações, 1.037 aprovadas.

- **A 1 falha é antiga, da 0.10.3:** a comparação de tela do atlas, numa cena saindo da água. Ela falha igual no
  código intacto da 0.10.3, porque a posição da cena muda de rodada para rodada. Está no relatório, item 25.
- **Não exportado nem testado no Android.** As pendências do celular estão no relatório, item 26.
- Baús e itens no chão não existem no jogo, por isso não foram testados.

**O seu save da 0.10.3 continua valendo:**

- as versões do save continuam (mundo 4, região 1, personagem 2) e nada é migrado;
- isso foi testado com um save gravado pela própria 0.10.3, com casa, árvores, pedras, caverna e itens;
- a cópia `.bak` aparece na primeira gravação;
- **o disco usado pelo save cresce cerca de 58 %** por causa das cópias;
- voltar para a 0.10.3 depois de jogar a 0.10.4 foi testado: a 0.10.3 abre a casa, as árvores, as pedras e os itens.
  Ela só não usa nem atualiza o `.bak`.

---

# Medieval MMORPG 2D — Protótipo 0.10.3
**Personagem mais leve na memória, com o mesmo desenho.** É uma otimização isolada sobre a 0.10.2. O mapa, os
sistemas, a natação, as animações e o save continuam iguais.

- **Atlas:** as 41 folhas do personagem (corpo, armaduras, armas e ferramentas) viraram 5 páginas, com cada quadro
  recortado em volta do desenho.
- **Mesmo desenho:** 0 pixels diferentes nos 1012 quadros. A tela é a mesma da 0.10.2 em 30 cenas e 93 posições de
  câmera. A exceção são 2 empates numéricos de câmera, explicados no relatório.
- **Memória:** as texturas do personagem carregadas caíram de 103,38 MiB para 11,72 MiB, medido no jogo num
  computador Linux.
- **Nada apagado:** as folhas originais estão em `tools/texture_sources/player01_original/`, fora do jogo. A
  ferramenta que gera os atlas está em `tools/texture_optimization/`.

Detalhes:

- `CHANGELOG_0103.md`;
- relatório com os 20 itens: `docs/0103_RELATORIO_OTIMIZACAO.md`;
- medições 0.10.2 × 0.10.3: `docs/0103_MEDICOES.md`;
- páginas e regras do atlas: `docs/0103_ATLAS_MANIFEST.md`.

**Executado na Godot 4.3** num computador Linux: 37 fases, 947 verificações, 0 falhas, além de comparações de tela e
medições. **Não exportado nem testado no Android, e não aberto no editor.** As pendências do celular estão no
relatório, item 20.

**O seu save da 0.10.2 continua valendo:**

- a versão do save continua 4 e nada é migrado;
- nada de textura é gravado;
- isso foi testado com um save real gravado pela própria 0.10.2;
- **voltar para a 0.10.2 depois de jogar a 0.10.3 não foi testado.**

---

# Medieval MMORPG 2D — Protótipo 0.10.2
**Natação com animações próprias.** É uma atualização pequena sobre a 0.10.1. O mapa, os sistemas e o save
continuam iguais; muda só o que é desenhado na água.

- **Nadando:** braçada própria nas 4 direções.
- **Parado na água funda:** boia batendo as pernas, sem sair do lugar.
- **Entrando e saindo:** anda com a água subindo até o peito, sem mergulho.
- **Com armadura:** a Túnica Acolchoada e o Peitoral de Madeira aparecem na água e fazem as mesmas animações.
  Arma e ferramenta somem na água.
- **Origem:** as animações foram renderizadas pela **Oficina de personagens** com o visual do player01. A oficina
  não está dentro do jogo.

Detalhes:

- `CHANGELOG_0102.md`;
- relatório com os 20 itens: `docs/NATACAO_OFICINA_RELATORIO.md`;
- capturas dentro do jogo: `docs/natacao_oficina_capturas/`;
- referência da oficina: `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`.

**Executado na Godot 4.3** num computador Linux: 33 fases, 854 verificações, 0 falhas, além de capturas e medições.
**Não exportado nem testado no Android, e não aberto no editor.** O roteiro para o celular está no relatório, item 19.

**O seu save da 0.10.1 continua valendo:**

- a versão do save continua 4 e nada é migrado;
- nada da natação nem da animação é gravado;
- isso foi testado com um save real gravado pela própria 0.10.1, com o personagem nadando;
- **voltar para a 0.10.1 depois de jogar a 0.10.2 não foi testado.**

---

# Medieval MMORPG 2D — Protótipo 0.10.1
**Animação da água, natação e estados das árvores e pedras do bioma rosa.** É uma atualização pequena sobre a 0.10.0.
O mapa, o bosque, os rios, o avião, as cavernas e o personagem continuam iguais.

Novidades, todas com as suas sete imagens:

- **Árvore Rosa Frondosa:** intacta → primeiro corte → muito danificada → caída → toco. A queda **não gira a imagem**
  e o toco fica salvo.
- **Rocha Rosa Maciça:** intacta → rachada → quebrada → muito quebrada → restos. A colisão diminui a cada golpe.
- **Águas azul e dourada animadas:** rasa e funda, 4 quadros, todos os tiles juntos.
- **Margens floridas do Rio Dourado:** a água anima por baixo das flores.
- **Natação na água funda:**
  - o personagem entra, afunda aos poucos até o peito e nada nas 4 direções;
  - boia parado e sai pela margem;
  - a cabeça fica sempre visível;
  - não há oxigênio nem afogamento;
  - o slime não nada.

Detalhes:

- `CHANGELOG_0101.md`;
- relatório com os 19 itens: `docs/0101_RELATORIO.md`;
- imagens e pendências de arte: `docs/0101_ASSETS.md`;
- medições 0.10.0 × 0.10.1: `docs/0101_MEDICOES.md`;
- capturas dentro do jogo: `docs/0101_capturas/`.

**Executado na Godot 4.3** num computador Linux: 30 fases, 759 verificações, 0 falhas, além de medições e capturas.
**Não exportado nem testado no Android, e não aberto no editor.** O roteiro para o celular está no relatório, item 19.

**O seu save da 0.10.0 continua valendo:**

- a versão do save continua 4 e nada é migrado;
- nada da natação é gravado;
- isso foi testado com um save real gravado pela própria 0.10.0;
- o nome interno é o mesmo, então a pasta de save é a mesma;
- **voltar para a 0.10.0 depois de jogar a 0.10.1 não foi testado.**

---

# Medieval MMORPG 2D — Protótipo 0.10.0
**Expansão do mundo, Bosque das Cerejeiras, Rio Dourado e sprites definitivos.** O mundo da 0.9.0 continua igual,
pixel a pixel, e ganhou 256 colunas a oeste: o mapa agora tem 1280 × 1024 tiles.

Novidades:
- **Terra nova a oeste**, ligada ao norte gelado pelo **Istmo do Oeste**.
- **Bosque das Cerejeiras** (`pink_blossom_grove`), feito com a sua folha de grama e estrada rosa:
  - estradas de terra rosa com cruzamentos;
  - cerejeiras, glicínias, macieiras e as duas árvores rosa novas;
  - pedras rosa mineráveis e flores.
- **Rio Dourado:** nasce numa lagoa no bosque e corre até o mar, com 4 vaus. A arte da água dourada é **provisória**
  (a água azul com outra paleta).
- **Cada árvore e cada pedra só nasce no seu habitat:** acabou pinheiro nevado na grama e palmeira na floresta
  temperada. A resistência segue o tamanho: pequena 2, média 3, grande 5 e gigante 8 golpes e madeiras.
- **Avião definitivo**, montado com a sua folha de destroços: 68 partes, colisão que segue o desenho e o início livre.
- **Entradas e saídas das cavernas** com a sua folha:
  - raízes na floresta e rocha nas montanhas;
  - escura do lado de fora, iluminada do lado de dentro.

Detalhes:
- `CHANGELOG_010.md`;
- relatório com os 17 itens: `docs/010_RELATORIO.md`;
- assets integrados, sem uso e pendentes: `docs/010_ASSETS_PENDENTES.md`;
- medições: `docs/010_MEDICOES.md`;
- capturas: `docs/010_capturas/`.

**Executado na Godot 4.3** (testes automáticos, medições e capturas num computador Linux: 22 fases, 537 verificações,
0 falhas). **Não testado no Android nem no editor:** o roteiro para o celular está no relatório, item 14.6.

Para importar: importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. O nome interno é o
mesmo (mesma pasta de save). Na primeira abertura a Godot importa as imagens novas, o que pode levar mais tempo.

**O seu save da 0.9.0 continua valendo:** a versão do save continua 4, nada é migrado, e o que você já cortou,
minerou e construiu continua no lugar. Isso foi testado com um save real gravado pela 0.9.0. O personagem não é
tocado. **Voltar para a 0.9.0 depois de jogar a 0.10.0 não foi testado.**

---

# Medieval MMORPG 2D — Protótipo 0.9.0
**Complete World Redesign.** O mapa de teste da 0.7.1 saiu do jogo. O mundo agora é um mapa novo de 1024 × 1024 tiles
com:
- geografia nova: norte gelado, montanhas, pinheiral, cordilheira do leste, planalto rochoso, floresta do oeste,
  planícies, bosque colorido, costa tropical e terras secas;
- rio com afluentes, 6 lagos, 8 vaus e clareiras;
- as 3 cavernas, com entradas novas.

O jogador começa no **Local do Acidente**, numa clareira da floresta ao lado de um avião grande caído. A arte do avião
é **provisória**.

As **suas 7 imagens** viraram 45 espécies de árvore (inteira → com corte → sem folhas → caindo → toco) e 40 tipos de
pedra que diminuem a cada golpe. Elas foram acrescentadas aos biomas junto das árvores e rochas da 0.8.0.

Detalhes:
- `CHANGELOG_090.md`;
- relatório: `docs/090_RELATORIO.md`;
- auditoria e plano: `docs/090_AUDITORIA_E_PLANO.md`;
- assets integrados e pendentes: `docs/090_ASSETS_PENDENTES.md`. **Os terrenos ainda não foram enviados.**

**Executado na Godot 4.3** (testes automáticos, ferramentas e capturas de tela num computador Linux). **Não testado
no Android nem no editor:** o roteiro para o celular está no relatório, item 14.

Para importar: importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. Na primeira abertura a
Godot importa as imagens novas, o que pode levar mais tempo. O nome interno é o mesmo (mesma pasta de save).

O personagem continua igual: inventário, XP, nível, vida e equipamentos.

O save do mundo passa para a versão 4 sozinho, **uma vez**:
- guarda antes uma cópia (`world_save_v3_pre090_backup.json`, ou `v2` vindo da 0.7.1);
- arquiva o que era do mapa antigo (construções e árvores/pedras mexidas) em `user://world/demo_world/_pre090/`;
- leva o jogador ao Local do Acidente.

O progresso dentro das cavernas continua. **Depois disso, não abra o mesmo save com a 0.8.0.**

---

# Medieval MMORPG 2D — Protótipo 0.8.0 (o sistema de mundo continua; a geografia foi substituída na 0.9.0)
**World & Environment System.** Mundo grande planejado (as "Terras de Valdora", 384 × 384 tiles), com:
- chunks que carregam e descarregam sozinhos;
- 10 biomas e 13 terrenos com transições;
- árvores e rochas por espécie, com vida e madeira proporcionais ao tamanho;
- rios e lagos (água funda bloqueia, rasa dá para atravessar);
- 3 cavernas em mapas separados;
- copas transparentes;
- painel de depuração.

O mapa da 0.7.1 continua no mesmo lugar, como "Vale Inicial". Detalhes em `CHANGELOG_080.md` e no relatório
`docs/080_RELATORIO.md`. Arte que ainda falta: `docs/080_ASSETS_PENDENTES.md`.

**Executado na Godot 4.3** (testes automáticos, ferramentas e capturas de tela num computador Linux). **Não testado
no Android nem no editor:** o roteiro para o celular está no relatório, seção E5.

Para importar: importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. Na primeira abertura a
Godot importa as imagens novas, o que pode levar mais tempo. O nome interno é o mesmo (mesma pasta de save). O mundo
e o personagem da 0.7.1 continuam valendo: o save do mundo passa para a versão 3 sozinho e guarda uma cópia
(`world_save_v2_pre080_backup.json`). **Depois disso, não abra o mesmo save com a 0.7.1**, porque ela recomeçaria o
mundo.

| Ação nova | No celular | No computador |
|---|---|---|
| Entrar ou sair de uma caverna | Chegar perto da entrada e tocar nela | Clicar |
| Painel de depuração (chunks, coordenadas, bioma, desempenho) | Tocar com 3 dedos ao mesmo tempo | F3 |

---

# Medieval MMORPG 2D — Protótipo 0.7.1 (continua valendo)
**Construção manual com o Martelo de Construção.** Corrige a barra de baixo do modo de construção (CONFIRMAR/CANCELAR não aparecia na 0.7.0). A peça colocada fica **em construção** (andaime) e é terminada a **marteladas**: equipe o **Martelo de Construção** (feito na bancada de trabalho com 1 pedra + 2 gravetos), toque na peça e aperte **CONSTRUIR** (no lugar do HARVEST). O progresso fica salvo no mundo. Detalhes e roteiro de teste em `CHANGELOG_071.md`. **Não testado na Godot nem no Android por mim.**

Para importar: extraia `Projeto_Medieval_Prototipo_071.zip` numa pasta própria e importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. Mesmo nome interno (mesma pasta de save): o mundo e o personagem da 0.7.0 continuam valendo; peças que estavam pela metade na 0.7.0 aparecem prontas.

| Ação nova | No celular | No computador |
|---|---|---|
| Fazer o martelo | Bancada de trabalho: pedra em cima, 2 gravetos embaixo (coluna) | idem |
| Colocar uma peça | Bancada de Construção → peça → CONSTRUIR → tocar/arrastar → CONFIRMAR (barra de baixo) | Enter confirma |
| Sair da colocação | CANCELAR (sempre ativo) | Esc |
| Terminar a peça | Martelo equipado → tocar na peça → CONSTRUIR (uma martelada por toque) | B |

---

# Medieval MMORPG 2D — Protótipo 0.7.0 (continua valendo, com a construção manual da 0.7.1)
**Building System:** Bancada de Construção (feita na bancada de trabalho com 4 tábuas + 4 pedras), **51 peças** modulares de madeira e pedra (pisos, paredes, portas, janelas, telhados, pilares, vigas, arcos, cercas e muretas), prévia com grade, girar, espelhar, ajustar, **editar** (mover, girar, demolir), portas e janelas que abrem, telhado transparente dentro de casa, animação de martelada do personagem e tudo salvo no mundo. Detalhes em `CHANGELOG_070.md`; lista de peças em `BUILDING_CATALOG_070.md`. **Não testado na Godot nem no Android por mim.**

Para importar: extraia `Projeto_Medieval_Prototipo_070.zip` numa pasta própria e importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. Na primeira abertura a Godot importa muitas imagens novas (pode levar mais tempo). O nome interno continua o mesmo (mesma pasta de save); o mundo e o personagem da 0.6.1 continuam valendo.

| Ação nova | No celular | No computador |
|---|---|---|
| Abrir a Bancada de Construção | Tocar nela de perto | Clicar |
| Construir | Peça → CONSTRUIR → tocar/arrastar no chão → CONFIRMAR | idem; Enter confirma |
| Girar / espelhar / ajustar | Botões da barra de baixo | R (Shift+R) / F / setas |
| Cancelar | CANCELAR | Esc |
| Editar (mover, girar, demolir) | EDITAR na bancada → tocar na peça | idem |
| Abrir/fechar porta, portão, janela | Tocar nela de perto | Clicar |

---

# Medieval MMORPG 2D — Protótipo 0.6.1 (continua valendo)
**Livro de Receitas** (botão de livro ao lado da criação, no inventário e na bancada: mostra só o que dá para fabricar agora e o botão CRIAR fabrica direto) e **limpeza dos arquivos antigos** do personagem 32 × 32. Detalhes em `CHANGELOG_061.md` e `ASSET_CLEANUP_061.md`. **Não testado na Godot nem no Android por mim.**

Para importar: extraia `Projeto_Medieval_Prototipo_061.zip` numa pasta própria e importe o `project.godot` no Godot Android (4.3+), como nas versões anteriores. O nome interno continua o mesmo (mesma pasta de save); os saves da 0.6 continuam valendo sem conversão.

| Ação nova | No celular | No computador |
|---|---|---|
| Abrir o Livro de Receitas | Tocar no livrinho ao lado de "CRIAÇÃO" | Clicar nele |
| Fabricar pelo livro | Tocar em CRIAR no cartão (um lote por toque) | Clicar |
| Rolar a lista | Arrastar o dedo na lista | Roda do mouse |
| Fechar o livro (volta à janela anterior) | X | Esc |

---

# Medieval MMORPG 2D — Protótipo 0.6 (continua valendo)
**Sistema de criação e bancada de trabalho.** Grade de criação **2 × 2 no inventário** (Madeira → Tábuas → Bancada), **bancada de trabalho** que você coloca no chão e que fica **salva no mundo**, grade **3 × 3** na bancada (Gravetos, Picareta, Machado, **Espada de Madeira** e **Peitoral de Madeira**, os dois com visual próprio no personagem). Receitas em arquivos (`data/recipes/`), criação tudo-ou-nada (nada se perde) e o protagonista da 0.5.2 intacto.

> **Aviso honesto:** a 0.6 **não foi executada na Godot nem no Android** por mim. Os testes feitos (fora da engine) e o roteiro para testar no aparelho estão em **`CHANGELOG_060.md`**, que é o documento principal desta versão.

### Como importar (0.6)
1. Extraia `Projeto_Medieval_Prototipo_060.zip` numa pasta própria (por exemplo `Documentos/Projeto_Medieval_Prototipo_060`); dentro dela deve aparecer `project.godot`.
2. No **Godot Engine para Android 4.3 ou mais novo**: **Importar** → escolha o `project.godot` → **Importar e Editar**. Na primeira abertura ele importa as imagens novas (alguns segundos).
3. Toque em **▶ Executar**. Se aparecer algum erro no painel Output, me mande o texto.
4. O nome interno continua "Medieval MMORPG - Prototipo 0.3" **de propósito** (mesma pasta de save): a 0.6 encontra o personagem e o mundo da 0.5.2. **Depois de abrir a 0.6, evite voltar para a 0.5.2 no mesmo aparelho:** o arquivo do mundo passa para a versão 2 e a 0.5.2 não o reconhece (ela recomeça o mundo; uma cópia da versão anterior fica guardada).

### Controles novos
| Ação | No celular | No computador |
|---|---|---|
| Criar no inventário | Tocar no item, tocar na célula da grade 2 × 2, tocar no resultado | idem, com o mouse |
| Retirar da grade | Tocar de novo na célula (ou desmarcar o item e tocar na célula); **LIMPAR** esvazia | idem |
| Colocar a bancada | Inventário → Bancada → **COLOCAR** → tocar/arrastar no chão → **CONFIRMAR** (ou **CANCELAR**) | idem; Esc cancela |
| Abrir a bancada | Tocar nela de perto | Clicar nela de perto |
| Fechar a janela da bancada | Botão X | Esc |

---

# Medieval MMORPG 2D — Protótipo 0.5.2 (continua valendo)
**Novo protagonista em Anime HD Pixel Art** (corpo, armadura, espada, machado e picareta em camadas; animação de ataque). Detalhes, testes e limitações em `CHANGELOG_052.md`. O restante deste arquivo descreve a 0.5.1, que continua valendo para o mundo, a coleta e o salvamento.

---

# Medieval MMORPG 2D — Protótipo 0.5.1
**Mundo coletável: todas as árvores do mapa viram recursos de verdade**

Esta versão evolui o Protótipo 0.5 **sem recriar o projeto**. Até a 0.5, só 4 árvores perto do ponto de partida eram coletáveis; as outras **85 árvores da floresta eram só desenho do mapa** (não dava para selecionar nem cortar). Agora **as 89 árvores do mapa são objetos de verdade**: você toca, vê a resistência, corta com o Machado, a árvore tomba, entrega **3 Madeira** e deixa um **toco**, e o mundo **lembra** de cada uma pelo seu ID fixo.

Tudo o mais continua como na 0.5: movimento, câmera, joystick, multitoque, seleção de inimigos, ataque, slimes, XP, níveis, Força, loot, inventário, equipamentos, espaço de ferramenta, pedras, janelas, mapa, salvamento do personagem e salvamento do mundo.

Feito para **Godot 4.3 ou mais novo**, em GDScript, renderizador **Compatibility**, tela **horizontal**, pixel art 2D, 640 × 360.

> **Aviso honesto sobre os testes:** não consegui abrir a Godot no ambiente em que preparei este pacote. **O projeto NÃO foi executado na engine por mim.** Nenhum dos 34 testes de aceitação foi feito dentro do jogo. O que foi feito: **conferências por programa fora da Godot** (mapa, geometria, imagens, arquivos, estrutura dos scripts), **réplicas da lógica em Python** e **leitura manual do código novo**. A seção "O que foi conferido e o que falta testar" diz exatamente o quê, e o roteiro dos **34 testes** está mais abaixo, para você marcar no seu aparelho. **A primeira abertura no Godot é o teste mais importante.**

---

## O que há de novo na 0.5.1

### 1. As 89 árvores do mapa são coletáveis

| Origem | Quantidade | IDs fixos |
|---|---|---|
| Carvalhos que já estavam na cena (0.5) | **4** | `oak_01` a `oak_04` (iguais à 0.5) |
| Árvores do mapa, **variante A** (folhagem verde-escura) | **33** | `oak_map_XX_YY` |
| Árvores do mapa, **variante B** (folhagem verde-clara com maçãs) | **52** | `oak_map_XX_YY` |
| **Total no mundo** | **89** | |

- Cada árvore convertida é uma **instância independente da mesma cena do carvalho** (`scenes/resource_nodes/oak_tree.tscn`) com o **mesmo script** (`resource_node.gd`). Não existe um segundo sistema de coleta.
- **Os valores de jogo são idênticos aos do carvalho da 0.5:** Resource ID `oak_tree`, resistência 3, Machado Simples (poder 1), **3 Madeira** (`data/loot/oak_loot.tres`), efeito de esgotamento **Tombar**, renascimento **desligado**. O balanceamento da coleta **não foi alterado**.
- Cada árvore: seleciona por toque, tem área de toque própria, colisão **só no tronco**, resistência própria, pisca e treme ao ser golpeada, muda de aparência quando danificada, **tomba**, entrega madeira, deixa o **toco** e **salva o estado**.
- **Não sobrou árvore de enfeite:** os desenhos de árvore do mapa foram removidos e substituídos pelas árvores coletáveis. Arbustos, pedras decorativas, cercas, placa e todos os outros tiles **continuam intactos**.

### 2. O visual é o mesmo da 0.5 (duas variantes × três estados)

O TileSet tem **duas árvores diferentes** e as duas foram preservadas, para a floresta não ficar repetitiva:

| | Variante A | Variante B |
|---|---|---|
| Visual | Folhagem verde-escura, sem frutas | Folhagem verde-clara com maçãs vermelhas |
| Quantidade | 33 | 52 |
| Imagens (64 × 64 px) | `oak_map_a_healthy / damaged / stump.png` | `oak_map_b_healthy / damaged / stump.png` |
| Dados | `data/resources/oak_tree_map_a.tres` | `data/resources/oak_tree_map_b.tres` |

- **Saudável:** é **exatamente a composição dos 4 tiles originais** (copa + tronco), sem redesenhar nada. Conferi por programa, **fora da Godot**: montei a cena estática da 0.5 (tiles, com as copas por cima) e a da 0.5.1 (árvores como imagens de 64 × 64 ordenadas por altura) com as mesmas imagens, e deu **0 pixels diferentes**. Isso mostra que a composição é a mesma da 0.5; **como a Godot desenha na tela, só o seu teste confirma**.
- **Danificada e Toco:** desenhados novos, **na mesma paleta e com o mesmo contorno** da árvore original (a danificada tem "mordidas" na folhagem, galhos quebrados e um corte no tronco; o toco tem a face cortada com anéis de crescimento e uma sombra menor). Pixel art de verdade: PNG com transparência, sem suavização, filtro **Nearest**, pixels alinhados.
- A árvore passa a "danificada" quando a resistência cai abaixo de 2/3 (a partir do primeiro golpe, de 3 para 2), como no carvalho da 0.5.

### 3. Como a conversão funciona (resumo)

Os desenhos das árvores continuam nas listas do mapa (`scripts/map_data.gd` **não foi alterado**). Quando o jogo monta o mapa, ele converte as árvores **nesta ordem**:

1. **Carrega o mapa** (chão, objetos, copas).
2. **Confere** cada árvore da lista fixa `TREE_PLACEMENTS` (arquivo novo `scripts/world/tree_placements.gd`): os 4 tiles dela têm de estar exatamente nas coordenadas de atlas da variante (A: tronco (2,2)+(3,2), copa (0,2)+(1,2) uma linha acima; B: tronco (6,2)+(7,2), copa (4,2)+(5,2)). **Nada é descoberto por pixel e nada é sorteado.**
3. **Remove só os 4 tiles de cada árvore que passou na conferência** (nunca a camada inteira).
4. **Cria as instâncias** da cena do carvalho, com os dados da variante certa.
5. **Dá a cada uma o seu `node_id` fixo** e a posição da **base do tronco**.
6. **Coloca na cena** (no grupo `Entities`, que ordena por altura / Y-Sort).
7. Só **depois**, o **estado do mundo** é iniciado, **todos os recursos são registrados**, o que estava salvo é **restaurado** e a **navegação dos inimigos** é atualizada.

Uma árvore que **não confere** com a lista (tile faltando ou diferente) **não é convertida** e fica como estava; o log diz a **coordenada, a camada, o atlas encontrado e o motivo**. Ao iniciar, o jogo escreve **uma linha-resumo** no log (painel **Output** do editor), por exemplo:

`[Árvores do mapa 0.5.1] 85/85 convertidas (A=33, B=52) | já existiam na cena: 7 recursos | tiles de árvore restantes: 0 | IDs duplicados: 0 | posições repetidas: 0 | sobreposições: 0 | posições erradas: 0  => OK`

Se aparecer **"=> ATENÇÃO"**, as linhas seguintes explicam o que não foi convertido. **Se isso acontecer, me envie o texto dessas linhas.**

### 4. IDs fixos e verificação de conflito
- O ID de cada árvore do mapa vem da **coordenada de origem** (célula do tronco esquerdo, 2 dígitos cada): `oak_map_00_01`, `oak_map_02_01`, `oak_map_04_01`... Ele está **escrito** na lista; **não** usa sorteio, UUID nem a posição durante o jogo. É o mesmo a cada abertura e **não muda em versões futuras do mesmo mapa**.
- Os 4 carvalhos antigos **mantêm** `oak_01` a `oak_04`; as pedras, `stone_01` a `stone_03`.
- **ID repetido:** se dois recursos tiverem o mesmo `node_id`, o jogo mostra **erro claro no log** ("node_id DUPLICADO ..."), **não deixa o segundo sobrescrever nem herdar o estado do primeiro** e o segundo simplesmente não é salvo. Na conversão do mapa, uma entrada com ID repetido (ou que repita um ID já existente na cena) **nem é convertida**.

### 5. O mundo lembra de cada árvore
- Usa o **mesmo** estado do mundo da 0.5 (`world_save.json`, `world_id` = `demo_world`, mesmo formato e mesma versão). **Nada foi apagado nem renomeado** e um arquivo de mundo da 0.5 **abre normalmente** (os registros antigos de `oak_01`... e `stone_01`... continuam valendo).
- Por árvore, só o que **mudou** é gravado: resistência atual, aparência, se está esgotada e a hora do esgotamento. O **ID é a chave** de cada registro.
- **Parcialmente danificada:** 3 → 2 de resistência continua 2 ao reabrir, com a aparência danificada. **Cortada continua toco** e **não entrega madeira de novo**. **Nada é restaurado sozinho** (o renascimento continua desligado).
- Registro **ausente, vazio ou inválido** de uma árvore (por exemplo, resistência com texto ou de outro tipo de recurso) usa um **estado seguro** (árvore inteira) **sem estragar os registros das outras**.

### 6. Colisão, Y-Sort e navegação dos inimigos
- **Colisão só no tronco:** um retângulo de **18 × 8 px** na base do tronco (um pouco mais largo que os 14 px dos 4 carvalhos antigos, para acompanhar o tronco desenhado). **A copa não bloqueia**: dá para andar na frente, passar atrás da copa, chegar perto para coletar e **dar a volta** quando há espaço.
- **Y-Sort:** a origem do nó é a **base do tronco**. A árvore é desenhada na frente de quem está atrás dela e atrás de quem está na frente. (Antes, as copas ficavam num plano fixo por cima de tudo.)
- **Navegação (A\*):** as células que a árvore bloqueia em pé são **exatamente as células do tronco original** (conferi as 85). Ao cortar, o **toco não bloqueia nada** e as células são liberadas pelo mesmo mecanismo da 0.5 (sinais `became_exhausted` / `restored` → `_refresh_resource_navigation()`), **só quando acontece o evento**, nunca a cada quadro.
- **Pedras e limites externos do mundo:** **não foram alterados** (as paredes continuam nos mesmos lugares e travam o jogador como antes).

### 7. Árvores da borda (leia: há três ajustes pequenos e justificados)
**64 das 85 árvores** ficam na **faixa de floresta da borda do mapa** (20 em cima, 20 embaixo, 24 nas laterais); só 21 ficam no interior. O jogador **não entra** nessa faixa (há paredes invisíveis, que **não mudei**), então as árvores dela ficam **atrás da parede**. Com as regras da 0.5 sem nenhum ajuste, **44 dessas árvores seriam bloqueadas pelo aviso "Caminho bloqueado"** (a parede ficava entre você e o tronco) e **20 (a fileira de baixo) ficariam longe demais** (o ponto mais próximo onde o personagem consegue ficar é a 57,5 px do tronco, ou 65 px nos dois cantos, e o alcance é 48). Isso deixaria 64 árvores "selecionáveis, mas impossíveis de cortar", o contrário do objetivo (simulei três situações: sem ajustes, 21 de 85 árvores são cortáveis; só com o ajuste 1, 65; com os ajustes 1 e 2, as 85; o ajuste 3 só muda onde a barra é desenhada). Os ajustes:

1. **O teste de caminho livre ignora as paredes invisíveis do limite do mundo** (`world_bounds`). As paredes continuam travando o **movimento** exatamente como antes; só deixam de impedir o **golpe** numa árvore encostada nelas. Pedra, tronco de outra árvore, cerca e qualquer outro obstáculo continuam impedindo ("Caminho bloqueado").
2. **Alcance extra só para as 20 árvores da fileira de baixo** (`reach` = 20 px; 28 px nos dois cantos, que ficam mais afastados): para cortar, encoste o personagem na parede de baixo, na altura da árvore. O alcance geral (48 px) **não mudou** para os outros recursos.
3. **A barra de resistência da fileira de baixo é desenhada sobre o tronco**, porque a posição normal dela (logo abaixo da base) fica **fora do mapa** e a câmera não mostra. O painel do recurso mostra a resistência de qualquer jeito.

Além disso, o marcador de seleção e a barra de resistência das árvores do mapa são desenhados **por cima das árvores vizinhas** (elas ficam coladas na borda e a copa da vizinha esconderia a barra). Efeito colateral pequeno: esse marcador também aparece por cima do **personagem** se ele estiver exatamente na frente do tronco de uma árvore selecionada ou danificada. A árvore em si continua atrás ou na frente do personagem conforme o Y-Sort.

**Conferi por simulação geométrica que, nas 85 árvores, existe pelo menos uma posição de onde dá para cortar** (a pior, um dos cantos de baixo, tem uma área pequena; o resto tem bastante folga). Se alguma árvore da borda não deixar você cortar, **me diga o ID** (selecione a árvore e leia o painel) e a posição aproximada.

### 8. Desempenho no Android
- **Sem `Timer` e sem `_process()` por árvore:** só a árvore **selecionada** processa (o pulsar do marcador). O estado do mundo usa **um** Timer para todas.
- **Atualização por eventos:** sinais para a navegação, o painel e o salvamento. Nenhuma varredura do mapa a cada quadro ou a cada toque (o toque percorre só a lista dos recursos).
- **Sem materiais à toa:** o material do "pisca" do golpe agora é criado **só no primeiro golpe** de cada recurso (antes era um por recurso, logo na abertura). Árvores paradas ficam sem material próprio e são desenhadas em lote.
- **Texturas compartilhadas:** as 85 árvores usam as mesmas **6 imagens** (2 variantes × 3 estados) e as mesmas 2 definições de dados.
- **Colisão simples:** um retângulo por árvore, criado uma vez. A conversão inteira (conferir, remover ~340 tiles e criar 85 instâncias) acontece **uma vez**, ao montar o mapa.
- Não consegui medir quadros por segundo aqui: o desempenho real **depende do seu teste** no aparelho.

### 9. O que NÃO mudou
Movimento e `CharacterBody2D` do jogador, câmera, joystick, multitoque, visual em camadas, equipamentos, espaço de ferramenta, inventário, itens, XP, níveis, Força, combate, seleção de alvo (prioridade: inimigo > recurso > limpar), IA e renascimento dos slimes, pedras e o loot delas, `WorldStateStore`, `world_id`, HUD, janela do personagem e save do personagem. Comparei o pacote com o da 0.5 arquivo por arquivo: **só 4 scripts existentes foram alterados** (`world.gd`, `resource_node.gd`, `harvester.gd`, `world_state.gd`, veja o CHANGELOG), mais o `project.godot` (versão e descrição) e os textos README e CHANGELOG; todo o resto é **idêntico** à 0.5 ou arquivo **novo** (6 imagens, 2 arquivos de dados, 2 scripts).

---

## Recursos do mapa (como na 0.5, com as árvores novas)

### Como coletar (o fluxo completo)
1. **Toque numa árvore ou numa pedra.** Aparecem quatro cantos dourados em volta dela e, no canto superior esquerdo, um painel com o **nome**, a **resistência** (barrinha e número), a **ferramenta exigida** e a **situação** ("Pronto para coletar", "Aproxime-se do objeto", "Sem ferramenta equipada"...).
2. **Chegue perto** (até 48 pixels do tronco ou da pedra, um pouco mais que um quadrado do mapa).
3. **Equipe a ferramenta certa:** Machado Simples para árvore, Picareta Simples para pedra (mochila → tocar na ferramenta → EQUIPAR).
4. **Toque no botão HARVEST** (embaixo, à direita, logo à esquerda do botão de ataque; só aparece quando há um objeto selecionado). No computador, a tecla **H** faz o mesmo.
5. O personagem **vira para o objeto**, faz a animação de corte ou de mineração e, **no momento do impacto**, o objeto perde **1 ponto de resistência**. Fragmentos e uma piscada branca mostram o golpe.
6. **Um toque no botão = no máximo um golpe.** Há um intervalo de 0,7 s entre golpes; toques durante o intervalo são ignorados em silêncio.
7. Quando a resistência chega a zero, o objeto **esgota** e os materiais vão **de uma vez** para o inventário, com o aviso "+3 Madeira" (ou "+3 Pedra").

O personagem fica parado durante o golpe e não ataca enquanto coleta (uma fração de segundo).

**Avisos curtos acima da cabeça do personagem** quando algo impede o golpe: "Selecione um objeto", "Aproxime-se do objeto", "Ferramenta necessária: Machado" (ou Picareta), "Ferramenta fraca demais", "Caminho bloqueado" (algo sólido entre você e o objeto) e "Inventário cheio".

### Os recursos
O mapa tem **89 árvores** (4 carvalhos perto do ponto de partida + 85 na floresta) e **3 depósitos de pedra**. Cada um é uma **cena independente** com vida própria, ligada a um arquivo de dados.

| | Árvore (Carvalho) | Depósito de Pedra |
|---|---|---|
| Quantidade no mapa | **89** (4 + 85) | 3 |
| Resistência | 3 | 4 |
| Ferramenta exigida | Machado Simples (poder 1) | Picareta Simples (poder 1) |
| Golpes para esgotar | **3** | **4** |
| Entrega | **3 Madeira** | **3 Pedra** |
| Aparência | Saudável → danificada (quando a resistência cai abaixo de 2/3) → **toco** | Saudável → rachada → **restos de pedra** |
| Ao esgotar | A árvore **tomba** para o lado oposto ao do personagem e o toco fica | A pedra se **desfaz** em fragmentos e os restos ficam |
| Colisão | Só o **tronco** (14 px nos 4 carvalhos antigos, 18 px nas 85 árvores do mapa): você passa ao lado e por trás da copa. Ao esgotar, o toco **não bloqueia** mais | A pedra inteira bloqueia; ao esgotar, só os restos pequenos bloqueiam |
| Renascimento | **Desligado** | **Desligado** |

- **Recurso esgotado** não pode mais ser selecionado nem golpeado, e continua visível (toco ou restos).
- **Renascimento** existe no código e **vem desligado**: com ele ligado, um recurso esgotado volta inteiro depois de um tempo (por padrão 300 segundos, contado também com o jogo fechado). Veja "Refazer os testes de mundo".

### Ferramentas e o espaço de ferramenta
- **Espaço de equipamento "Ferramenta"**, ao lado de Arma e Armadura, na janela do personagem e na mochila.
- **Machado Simples** e **Picareta Simples**: poder 1, **não somam dano nem vida**, **sem durabilidade**.
- **A espada não serve de machado nem de picareta.** Quem corta árvore é o Machado; quem quebra pedra é a Picareta.
- A ferramenta **pode ser trocada** quando quiser: a anterior volta para a mochila. **A ferramenta equipada aparece na mão durante a coleta.**

### Materiais e inventário cheio
- **Madeira** e **Pedra** empilham até **99** por espaço (a sobra vai para outra casa).
- **Inventário cheio:** antes do **golpe final**, o jogo confere se os materiais cabem. Se **não cabem**: aparece **"Inventário cheio"**, o golpe final **não acontece**, o recurso **continua em pé do jeito que estava** e **nada é perdido nem escondido**. Libere espaço e toque HARVEST de novo. Vale para **todas as 89 árvores**.

### O mundo lembra (salvamento do mundo)
- O estado dos recursos fica num **arquivo próprio** (`world_save.json`), **separado** do save do personagem (`save_game.json`), com **versão**, **identificador do mundo** (`demo_world`) e **hora da gravação**.
- Cada recurso tem um **ID fixo**: `oak_01`–`oak_04`, `stone_01`–`stone_03` e `oak_map_XX_YY` (as 85 árvores do mapa). IDs vazios ou repetidos geram **erro no log** e esse recurso não é salvo (não estraga os outros).
- Ao reabrir: **árvore cortada continua toco, pedra quebrada continua em restos, e o que estava pela metade volta pela metade.** Reabrir **não entrega recompensa de novo** e não restaura nada sozinho.
- Gravação: logo depois de cada golpe (agrupada em frações de segundo), **imediatamente quando um recurso esgota** (primeiro o personagem, depois o mundo) e ao **fechar ou minimizar o app**.
- **Arquivo do mundo ilegível ou de outro mundo:** o jogo **guarda uma cópia** com nome único, começa o mundo do zero e mostra o aviso laranja **"Save do mundo não pôde ser usado. Uma cópia foi guardada e o mundo começou do zero."** O personagem **não é afetado**.
- Registros de recursos que não existem mais no mapa **são preservados** no arquivo.

### Save do personagem (versão 2) e migração
- Igual à 0.5: o save do personagem é **versão 2**. Um **save da 0.3, 0.4 ou 0.5 abre normalmente**: nível, XP, vida, inventário, pendentes, equipamentos e **ferramenta equipada** ficam como estavam. A migração do save antigo (cópia de segurança, 1 Machado e 1 Picareta, uma única vez) **não foi alterada**.

> **Aviso importante: não volte para um projeto mais antigo com um save da 0.5/0.5.1.** A 0.4 não conhece o save versão 2: ela guarda uma cópia e começa um personagem novo. Importe cada versão como **projeto separado**.

---

## Valores de balanceamento e dados

**Nos arquivos de recursos (`data/resources/`):**

| Ajuste | Árvores do mapa A e B (novas) | Carvalho da cena | Pedra | O que faz |
|---|---|---|---|---|
| Resource Id | `oak_tree` | `oak_tree` | `stone_deposit` | Tipo do recurso |
| Max Hp | 3 | 3 | 4 | Resistência (golpes de poder 1) |
| Required Tool / Min Tool Power | Machado / 1 | Machado / 1 | Picareta / 1 | Ferramenta e poder mínimo |
| Reward Table | `data/loot/oak_loot.tres` | idem | `data/loot/stone_loot.tres` | O que entrega |
| Respawn Enabled / Seconds | desligado / 300 | desligado / 300 | desligado / 300 | Se o recurso renasce |
| Sprite Offset | (−32, −62) | (−32, −64) | (−24, −34) | Posição da imagem em relação à base do tronco (ou da pedra) |
| Footprint Rect | (−9, −8, 18, 8) | (−7, −7, 14, 8) | (−19, −13, 38, 17) | Área ocupada no chão: colisão, distância e navegação |
| Select Rect | (−28, −58, 56, 58) | (−26, −60, 52, 66) | (−26, −32, 52, 40) | Área de toque |

As árvores do mapa A e B têm **os mesmos valores de jogo** do carvalho; só a imagem e a geometria (que acompanha o desenho de 64 × 64) mudam. **Para mudar a vida ou a recompensa de TODAS as árvores do mapa de uma vez, edite os dois arquivos `oak_tree_map_a.tres` e `oak_tree_map_b.tres`** (e `oak_tree.tres` para os 4 carvalhos da cena).

O alcance (48 px), o intervalo entre golpes (0,7 s) e o atraso do impacto (0,2 s) ficam no nó "Harvester" do jogador (`scenes/player.tscn`).

### Como mexer nas árvores do mapa (opcional, sem programar)
- A lista fica em **`scripts/world/tree_placements.gd`** (uma linha por árvore: ID, coordenada de origem, variante, tipo).
- **A variante de cada árvore é a que está desenhada no mapa.** A conferência exige que os 4 tiles em `scripts/map_data.gd` sejam os da variante escrita na lista: se você trocar só `"A"` por `"B"` na lista, a árvore **não é convertida** e o log avisa o motivo. Para mudar de verdade o visual de uma árvore, mude os tiles dela em `map_data.gd` **e** a variante na lista.
- **Retirar uma árvore:** apague a linha da lista **e** os 4 tiles dela em `map_data.gd`. Se apagar só a linha, o desenho dela volta a ser decoração e o log avisa "sobra no mapa".
- **Nunca mude o ID** de uma árvore já lançada: é a chave do que está salvo.

### Como acrescentar um recurso novo (sem programar)
1. Copie `data/resources/oak_tree.tres` ou `stone_deposit.tres`, mude o **ID**, o **nome**, a resistência, a ferramenta, as imagens e a tabela de recompensa.
2. Copie a cena de `scenes/resource_nodes/` e aponte o campo **Data** para o seu arquivo novo.
3. Coloque a cena no mapa (`scenes/world.tscn`) com um **Node Id único** que nunca mude (por exemplo `oak_05`).

### Refazer os testes de mundo (sem apagar arquivos do aparelho)
Os recursos, depois de esgotados, **não voltam** (renascimento desligado). Para **repetir** os testes de mundo sem mexer em arquivos:
1. No editor, abra `data/resources/oak_tree_map_a.tres` **e** `oak_tree_map_b.tres` (e/ou `oak_tree.tres`, `stone_deposit.tres`) e **ligue** "Respawn Enabled".
2. Troque "Respawn Seconds" por **60**.
3. Execute o jogo: os recursos esgotados há mais de 60 segundos **voltam inteiros** (inclusive os esgotados antes, porque a hora do esgotamento fica salva).
4. Depois do teste, **desligue** de novo e salve os arquivos.

### Começar um personagem novo
Em `data/game_config.tres`, ligue **Ignore Save On Start**, execute **uma vez** e desligue de novo. Isso refaz **só o personagem**; o estado do mundo é independente.

---

## Como importar e executar no Godot Android

1. Baixe o arquivo `Projeto_Medieval_Prototipo_051.zip` e **extraia** em uma pasta do celular, por exemplo `Documentos/Projeto_Medieval_Prototipo_051`. Dentro dela deve aparecer o arquivo `project.godot`.
2. Abra o **Godot Engine para Android** (versão **4.3 ou mais nova**).
3. Na tela de projetos, toque em **Importar**, escolha o `project.godot` da pasta extraída e confirme em **Importar e Editar**.
4. Na primeira abertura o Godot importa as imagens novas (as 6 imagens das árvores incluídas); leva alguns segundos.
5. Toque em **▶ Executar**. A cena principal (`scenes/main.tscn`) e o Autoload `Game` já estão configurados.
6. **Abra o painel Output** do editor e procure a linha `[Árvores do mapa 0.5.1] 85/85 convertidas ... => OK`.

> **Importante (pasta de save):** o nome interno do projeto (`config/name`) **continua "Medieval MMORPG - Prototipo 0.3" de propósito**: é ele que define a pasta onde o Godot guarda o save. Com o mesmo nome, a 0.5.1 **encontra o save da 0.3, 0.4 e 0.5** no mesmo aparelho. Na lista de projetos do Godot ela aparece com esse nome, mas a versão real é a **0.5.1** (`config/version`). **Não mude esse nome**, senão a 0.5.1 passa a usar outra pasta e **não verá** o save antigo. Se abrir com personagem de nível 1 **sem aviso nenhum**, mesmo você tendo progresso, é sinal de que não achou a pasta de save: me avise.
>
> Importe a 0.5.1 como **projeto separado** (outra pasta), para poder comparar com a 0.5. Os dois usam o **mesmo** save, então **evite alternar entre eles** depois de coletar árvores novas: a 0.5 não conhece os IDs `oak_map_XX_YY` (ela **preserva** esses registros no arquivo do mundo, mas as árvores do mapa continuam decorativas nela).

No computador também funciona (importe o `project.godot` e aperte F5): o mouse faz o papel do toque.

## Como jogar

| Ação | No celular | No computador |
|---|---|---|
| Andar (4 direções) | Joystick à esquerda | WASD ou setas |
| Selecionar inimigo | Tocar no slime | Clicar no slime |
| Selecionar árvore ou pedra | Tocar nela | Clicar nela |
| Atacar | Botão vermelho com espada (segure para repetir) | Espaço |
| **Coletar (um golpe)** | **Botão HARVEST** (aparece com um objeto selecionado) | **Tecla H** |
| Abrir/fechar inventário | Botão da mochila (canto superior direito) | Tecla I |
| Abrir/fechar personagem | Botão do personagem (ao lado da mochila) | Tecla C |
| Fechar janelas | Botão X da janela | Esc |
| Equipar / desequipar | Tocar no item e no botão EQUIPAR / DESEQUIPAR | idem, com o mouse |

---

## Os 34 testes de aceitação: roteiro para marcar no aparelho

A coluna **"Conferido sem a engine"** diz o que consegui verificar por programa fora da Godot (mapa, geometria, imagens, arquivos, réplicas em Python). **Nenhum dos 34 foi executado na Godot.** O que é toque, visual, física e animação só fica garantido quando você olha na tela.

**Dicas para testar rápido:**
- **Equipe o Machado Simples** antes (mochila → Machado → EQUIPAR). Para a árvore tombar, **espere ~1 s** entre os toques em HARVEST.
- **Árvore do mapa mais próxima do ponto de partida:** `oak_map_09_24` (variante A), uns **6 quadrados para baixo e 2 a 3 para a esquerda** do ponto de partida. As demais ficam na floresta que rodeia o mapa.
- Para os testes de salvamento, espere cerca de **1 segundo** depois da última mudança antes de fechar; deixe o app em segundo plano e feche.
- Para testar as árvores da **borda**, ande até encostar nas paredes invisíveis e toque nas árvores que estão atrás delas.

### Conversão
| # | Teste | Como testar | O que deve acontecer | Conferido sem a engine |
|---|---|---|---|---|
| 1 | Os 85 conjuntos de árvores foram identificados | Execute e leia a linha `[Árvores do mapa 0.5.1]` no Output | `85/85 convertidas` | Contei os conjuntos pelas coordenadas de atlas nas listas do mapa: **85** (33 + 52), sem conjuntos incompletos e sem tile de árvore sobrando. A linha do log **depende do seu teste** |
| 2 | Variante A convertida | Mesma linha | `A=33` | Regra simulada: 33 aceitas |
| 3 | Variante B convertida | Mesma linha | `B=52` | Regra simulada: 52 aceitas |
| 4 | As 4 árvores originais foram preservadas | Olhe as 4 árvores perto do ponto de partida; toque nelas | Continuam iguais e coletáveis (`oak_01`–`oak_04`) | `world.tscn` e `oak_tree.tscn/.tres` **idênticos** à 0.5; nenhuma sobreposição das 85 com elas (geometria) |
| 5 | Sem árvores duplicadas visualmente | Olhe a floresta (copa dobrada, sombra dupla) | Cada árvore aparece uma vez | Mapa estático renderizado: **0 pixels diferentes** da 0.5. **Depende do seu olhar na tela** |
| 6 | Sem copas antigas no Canopy | Linha do log: `tiles de árvore restantes: 0` | Zero | Canopy: 170 tiles → **0** |
| 7 | Sem troncos antigos no Objects | Mesma linha | Zero | Objects: 325 → **155**; **0** tiles de tronco sobrando |
| 8 | Arbustos e outras decorações intactos | Compare com a 0.5: arbustos, pedras, cercas, placa | Tudo igual | Os 155 tiles que sobram são exatamente os que não são árvore (contagem por atlas confere); o visual é idêntico (0 pixels) |

### Interação
| # | Teste | Como testar | O que deve acontecer | Conferido sem a engine |
|---|---|---|---|---|
| 9 | Todas as árvores podem ser selecionadas | Toque em árvores do interior, do topo, das laterais e da fileira de baixo | Cantos dourados em volta do tronco | Áreas de toque **sem sobreposição** entre árvores (nem com os 4 carvalhos e as pedras); **depende do seu toque** |
| 10 | Todas exibem o painel | Olhe o painel | "Carvalho", resistência 3/3, "Ferramenta: Machado" | Dados iguais aos do carvalho da 0.5; **depende do teste** |
| 11 | Todas exigem o Machado Simples | Equipe a espada ou a picareta e toque HARVEST | "Ferramenta necessária: Machado" | Regra e dados idênticos (mesmo script, `required_tool` = 1) |
| 12 | Todas recebem dano | Com o machado, HARVEST uma vez | 3 → 2 e a árvore fica danificada | `max_hp` = 3 e fração 0,67 iguais à 0.5; réplica da regra |
| 13 | Todas entregam madeira | Esgote uma árvore (3 golpes) | "+3 Madeira" | Mesma tabela `oak_loot.tres` nas duas variantes |
| 14 | Todas tombam | No 3º golpe | A árvore tomba para o lado oposto ao seu | Mesmo script e mesmo efeito (Tombar); **depende do teste** |
| 15 | Todas deixam toco visível | Olhe o lugar da árvore | Toco, sem seleção, sem colisão | Imagem do toco revisada; `exhausted_collision_size` = 0; **depende do teste** |

### Persistência
| # | Teste | Como testar | O que deve acontecer | Conferido sem a engine |
|---|---|---|---|---|
| 16 | O estado de todas é registrado | Dê golpes em 2 ou 3 árvores diferentes, feche e reabra | Cada uma no estado em que ficou | Todas as 85 são registradas pelo mesmo código da 0.5; réplica da lógica (ida e volta do arquivo) |
| 17 | IDs estáveis | Reabra várias vezes | As mesmas árvores continuam cortadas | IDs escritos na lista; 10 reinicializações seguidas na réplica, sempre iguais |
| 18 | Nenhum ID se repete | Olhe o Output: nada de "DUPLICADO" | Sem erro | **92 IDs únicos** (85 + 4 + 3), sem colisão |
| 19 | Parcialmente danificadas continuam | Dê 1 golpe, feche e reabra | Continua com 2/3 e danificada | Réplica: 2 de resistência e aparência danificada |
| 20 | Cortadas continuam cortadas | Corte uma árvore, aguarde 1 s, feche e reabra | Toco no mesmo lugar | Réplica da lógica; **gravação no arquivo depende do teste** |
| 21 | Sem duplicar recompensa | Reabra e olhe a mochila | Mesma quantidade de Madeira | Réplica: carregar não entrega nada |

### Colisão
| # | Teste | Como testar | O que deve acontecer | Conferido sem a engine |
|---|---|---|---|---|
| 22 | O tronco bloqueia | Tente atravessar o tronco de uma árvore | Você é barrado na base do tronco | Retângulo de 18 × 8 px na base; **depende do teste** |
| 23 | A copa não bloqueia | Ande por baixo e ao lado da copa | Você passa | A colisão é só a do tronco; **depende do teste** |
| 24 | O Y-Sorting funciona | Passe na frente e atrás de uma árvore | Na frente você aparece sobre ela; atrás, ela cobre você | Origem na base do tronco, no grupo `Entities` (ordena por Y); **depende do seu olhar na tela** |
| 25 | Árvores cortadas liberam a navegação | Corte uma árvore perto de um slime e veja se ele passa pelo toco | O toco não bloqueia | Células da grade = células do tronco original (**85/85 iguais**); mesmo mecanismo por sinais da 0.5; **depende do teste** |
| 26 | Os limites do mundo continuam | Tente sair do mapa | As paredes travam como antes | Paredes **não alteradas** (mesmos retângulos); **depende do teste** |

### Retrocompatibilidade
| # | Teste | Como testar | O que deve acontecer | Conferido sem a engine |
|---|---|---|---|---|
| 27 | O save da 0.5 é carregado | No mesmo aparelho onde jogou a 0.5, abra a 0.5.1 | Mesmo personagem, e as árvores/pedras que você já tinha cortado continuam cortadas | Formatos dos dois saves **inalterados**; réplica abre um mundo da 0.5 sem aviso |
| 28 | XP preservado | Olhe o nível e a barra de XP | Iguais | Código de XP/nível **não alterado** (comparação com a 0.5) |
| 29 | Inventário preservado | Abra a mochila | Mesmos itens | Código do inventário **não alterado** |
| 30 | Equipamentos preservados | Abra a janela do personagem | Arma e armadura iguais | Código **não alterado** |
| 31 | Ferramentas continuam equipadas | Veja o espaço de Ferramenta | A ferramenta continua equipada | Save e equipamentos **não alterados** |
| 32 | Pedras coletáveis funcionam | Quebre uma pedra (picareta, 4 golpes, "+3 Pedra") | Igual à 0.5 | Dados e cena **inalterados**; o script compartilhado só ganhou campos com valor padrão neutro (alcance extra 0) |
| 33 | Slimes funcionam | Aproxime-se de um slime e ataque | Igual à 0.5 | Código dos slimes **não alterado**; **depende do teste** |
| 34 | Controles mobile funcionam | Joystick, ataque, HARVEST, seleção por toque | Igual à 0.5 | Código dos controles e da HUD **não alterado**; **depende do teste** |

**Também vale conferir (casos especiais):** árvore ao lado de um slime (tocar no ponto onde há os dois seleciona o **slime**, como na 0.5), árvore ao lado de uma pedra (o toque seleciona o objeto tocado), duas árvores coladas (cada uma é selecionada separadamente) e o golpe final com a mochila cheia ("Inventário cheio", a árvore continua em pé, nada é perdido).

---

## O que foi conferido e o que falta testar

**Conferido, sem usar a engine (executado aqui):**
- **Mapa:** as listas `OBJECTS` e `CANOPY` foram lidas e os conjuntos de árvore achados **pelas coordenadas de atlas**: **85 completos (33 A + 52 B)**, nenhum tile de árvore órfão, nenhum tile compartilhado entre árvores, nenhuma caixa de 2 × 2 sobreposta, nenhum objeto que não seja árvore sob as copas.
- **Simulação da conversão (mesma regra do código):** 85 de 85 aceitas, IDs únicos (inclusive contra os 7 recursos da cena), `Objects` 325 → 155, `Canopy` 170 → 0, nenhum tile de árvore sobrando, os 155 tiles restantes são os que não são árvore.
- **Composição visual:** montagem por programa do mapa estático (chão, objetos e árvores; sem jogador, inimigos e interface) da 0.5 e da 0.5.1, com as mesmas imagens: **0 pixels diferentes**. É a minha montagem, **não o desenho da Godot**.
- **Geometria:** nenhuma sobreposição de área de toque, de colisão nem de imagem entre as árvores, com os 4 carvalhos, as 3 pedras e os colisores dos tiles que sobraram; nenhuma árvore fora dos limites do mundo; **células da navegação iguais às do tronco original nas 85**; **85 de 85 árvores com pelo menos uma posição de coleta válida** (alcance, parede do mundo ignorada no raio, outros obstáculos mantidos).
- **Dados:** os valores de jogo das variantes A e B são **iguais** aos de `oak_tree.tres` (resistência, ferramenta, poder, recompensa, efeito, renascimento, fração do dano); IDs na convenção `oak_map_XX_YY`.
- **Imagens:** as 6 imagens novas (64 × 64, RGBA, só 3 níveis de alfa: transparente, sombra e opaco), contornos sem vazamento, revisadas visualmente em prévias (saudável, danificada e toco, em cada variante e dentro do mapa).
- **Arquivos:** **192 referências `res://`** conferidas (nenhuma quebrada), ids e `load_steps` dos `.tres`, propriedades dos `.tres` novos contra as do script de dados.
- **Estrutura dos scripts:** um verificador simples (indentação com tabs, colchetes balanceados, inferência de tipo sobre valores indefinidos, chamadas a funções e constantes de outros scripts) passou nos 34 scripts, e **ele foi testado de propósito com erros plantados**. **Isto não é a Godot** e não garante que o GDScript compila.
- **Lógica reproduzida em Python (41 verificações passaram):** IDs, parcialmente danificada, cortada, sem recompensa nova ao reabrir, save da 0.5 abrindo sem aviso, registros órfãos preservados, registros inválidos (texto, negativo, de outro tipo, não dicionário), arquivos inválidos (cópia + mundo do zero), ID duplicado (erro claro, sem herdar estado), inventário cheio no golpe final e 10 reinicializações seguidas sem duplicar. **Valida o desenho dos algoritmos, não o GDScript.**
- **Comparação com a 0.5:** só `world.gd`, `resource_node.gd`, `harvester.gd`, `world_state.gd` e `project.godot` mudaram; os demais arquivos existentes são idênticos.
- **Leitura manual** do código novo e alterado à procura dos erros de tipo do GDScript e de caminhos de nós. **Não houve uma segunda leitura por outro revisor.**

**Não foi possível fazer aqui, e depende do seu teste no Godot Android:**
- **Abrir e executar o projeto** (a primeira abertura mostra no console qualquer erro de script ou de cena) e conferir a linha `[Árvores do mapa 0.5.1] ... => OK`.
- **Tudo o que é físico e visual:** colisão real do tronco, andar na frente e atrás (Y-Sort), o tombar, as imagens danificada e toco **no jogo**, os cantos dourados e a barra de resistência (inclusive a da fileira de baixo), o encaixe do painel.
- **Toque:** se as árvores coladas na borda são fáceis de selecionar, se alguma fica **embaixo do joystick ou dos botões** (nesse caso, ande um pouco para o lado para deslocar a câmera) e se o alcance extra da fileira de baixo "parece certo".
- **Salvamento real no aparelho** (gravar, fechar o app, reabrir), inclusive com o save que você já tem da 0.5.
- **Desempenho no Android** (quadros por segundo, tempo de abertura) com as 89 árvores.

Se aparecer **qualquer erro** ao importar ou jogar, ou algo **visualmente torto** (envie um print e diga o ID da árvore, se souber), mande a mensagem ou a imagem; eu corrijo e reenvio o ZIP.

---

## Estrutura do projeto

```
project.godot             configurações (Compatibility, paisagem, pixel art, Autoload Game; nome igual ao da 0.3 = mesma pasta de save)
icon.png                  ícone do projeto
README.md                 este arquivo
CHANGELOG.md              lista de mudanças (0.1 → 0.6); detalhes da 0.6 em CHANGELOG_060.md
data/
  game_config.tres        balanceamento, itens iniciais e ferramentas da migração
  items/                  um .tres por item
  loot/                   tabelas de loot e de recompensa dos recursos
  resources/              um .tres por tipo de recurso: oak_tree, stone_deposit e NOVOS oak_tree_map_a, oak_tree_map_b
scenes/
  main.tscn  world.tscn  slime.tscn  player.tscn
  resource_nodes/         oak_tree.tscn, stone_deposit.tscn (a mesma cena do carvalho serve às 89 árvores)
  ui/  fx/
scripts/
  player.gd  player_visuals.gd  world.gd  main.gd  hud.gd  map_data.gd  ...
  harvesting/             resource_node, harvester, harvest_rules, chip_burst
  world/                  world_state, world_state_store, NOVOS tree_placements (a lista fixa das 85) e map_trees (conferir, converter, validar)
  data/  systems/  ui/
assets/
  resources/              imagens: oak_tree_*, stone_deposit_* e NOVAS oak_map_a_* e oak_map_b_* (saudável, danificada, toco)
  tilesets/  tools/  effects/  characters/  equipment/  items/  ui/  fx/ ...
```

## Detalhes técnicos de pixel art e tela

- Resolução base **640 × 360**, esticamento `canvas_items` com proporção `expand`; filtro de textura **Nearest** em todo o projeto.
- **Árvore do mapa: 64 × 64 px** (a composição original de 2 × 2 tiles de 32 px); carvalho antigo da cena: 64 × 72 px; depósito de pedra: 48 × 40 px; personagem e ferramenta: 32 × 32 px.
- A origem do nó da árvore do mapa é a **base do tronco**: no meio das duas células do tronco (x) e 30 px abaixo do topo delas (y). A imagem usa deslocamento (−32, −62), ou seja, cai **exatamente onde os tiles estavam**.
- Cada recurso tem o próprio desenho dos cantos de seleção e da barra de resistência, em pixels inteiros; o recurso **não conhece** o jogador, o inventário nem o save: só o coletor do jogador aplica o golpe, entrega as recompensas e pede a gravação.
- Física: camada 1 = mundo (inclui os recursos e as paredes), 2 = jogador, 3 = inimigos. O teste de "caminho bloqueado" usa um raio que ignora o próprio recurso e as paredes invisíveis do limite do mundo.
- Os scripts novos usam tipos explícitos e evitam inferência com valores indefinidos.

## Fora do escopo da 0.5.1 (a 0.6 acrescentou a criação de itens e a bancada)

Crafting, construção, plantação, pesca, caça, IA de animais, ecossistema, novos biomas, geração procedural, seed do mundo, multiplayer em rede local e carregador de mods, **durabilidade das ferramentas**, além do que já estava fora do escopo antes (contas, guildas, PvP, lojas, quests, classes, novos monstros, novas armas e armaduras).
