# Personagem principal: relatório da produção

O personagem principal (sem nome definido) foi gerado com o renderizador "Personagem final" (Anime HD Pixel Art) da **Oficina de personagens**: artefato `5d9ef1b0-4a15-4e8d-b77e-f6a5d0021190`, versão `1796973845-77f2`. Todas as imagens saem do próprio código da oficina: esqueleto, poses, formas, sombreamento, contorno, camadas, `SpriteSheetBuilder` e ordem de linhas do Godot. Nenhuma imagem externa foi usada e nenhuma parte foi desenhada à mão. O projeto Godot não foi alterado.

## 1. Modelo selecionado
**Modelo 01 — Adulto equilibrado**, ajustado.

## 2. Parâmetros anatômicos
| Parâmetro | Valor | | Parâmetro | Valor |
|---|---|---|---|---|
| Idade | 18 anos | | Volume do tronco | 103% |
| Corpo | Masculino | | Abdômen | 92% |
| Altura | 1,75 m | | Volume dos braços | 110% |
| Tamanho da cabeça | 100% | | Volume das pernas | 108% |
| Largura dos ombros | 108% | | Pescoço | 103% |
| Largura do peito | 108% | | Curvatura da coluna | 1° |
| Cintura | 95% | | Pescoço à frente | 2° |
| Quadril | 98% | | Queda dos ombros | 8% |
| Comprimento de braços e pernas | 100% | | Inclinação geral / joelhos | 1° / 1° |

A oficina reporta cerca de 7,2 cabeças de altura anatômica. O renderizador anime aumenta a cabeça em 22%, o que dá cerca de 6 cabeças: fica longe do chibi.

## 3. Paleta
Cada material tem 5 tons (realce, base, meio-tom, sombra, sombra profunda):
- **Cabelo castanho-escuro:** #8c6b52, #4b3527, #3f2c20, #2c1e16, #17100b
- **Olhos verdes:** paleta "Verdes" da oficina
- **Pele:** "Média" da oficina
- **Camiseta cinza-clara:** #f1f2f5, #cdd0d6, #b9bcc4, #91949e, #61646e
- **Calça jeans azul-escura:** #86a0cc, #46629a, #3a5588, #283f68, #172540
- **Jaqueta bege:** #f3ddb0, #d2b17d, #bf9d6a, #96764b, #604b31
- **Tênis:** branco, de #ffffff a #707684, com sola cinza-clara

Armadura (gambesão), espada e machado usam as paletas originais da oficina.

## 4. Animações exportadas
| Animação | Quadros | Observação |
|---|---|---|
| idle | 4 | |
| walk | 6 | |
| run | 6 | |
| attack | 5 | Desarmado no corpo base; com espada na configuração C |
| harvest_axe | 5 | Corpo e machado |
| harvest_pickaxe | 5 | **Só o corpo, sem picareta** |

## 5. Direções
- **Folhas de 8 direções:** linhas S, SE, E, NE, N, NW, W, SW.
- **Folhas de 4 direções (Godot):** linhas down, up, left, right, na ordem que a própria oficina exporta.
- NW, W e SW foram renderizadas em **ajuste manual** (direto, sem espelhar). Assim a espada e o machado ficam na mão direita e a luz continua vindo da esquerda.

## 6. Configurações de equipamento
| | Armadura | Espada | Machado | Picareta |
|---|---|---|---|---|
| A — básico | não | não | não | não |
| B — machado | não | não | sim, na mão em idle, walk, run e harvest_axe | não |
| C — armadura e espada | sim | sim, na mão em idle, walk, run e attack | não | não |
| D — só armadura | sim | não | não | não |

## 7. Camadas separadas (paper doll)
- **Corpo base:** `character/base/`. Sem armadura, espada ou ferramentas. É idêntico nas quatro configurações (conferido por soma de verificação dos pixels).
- **Armadura:** `character/armor/`. Idle, walk, run e attack.
- **Espada:** `character/sword/`. Idle, walk, run e attack.
- **Machado:** `character/axe/`. Idle, walk, run e a folha `character_axe_harvest`.
- **Sombra do chão:** `character/base/character_shadow_1frame_*.png`. Um quadro só, porque a sombra é igual em todos os quadros e direções.

Todas as camadas têm o mesmo tamanho de quadro, a mesma origem, as mesmas direções e as mesmas sequências. As camadas de equipamento já vêm recortadas onde o corpo fica na frente, então basta empilhar: sombra, corpo, armadura, machado, espada.

## 8. Arquivos prontos para a integração futura
- **Resolução principal:** 96 × 128, origem (48, 122).
- **Conferência:** 48 × 64, origem (24, 61).
- **Compatibilidade:** 32 × 32, origem (16, 30). Em 32 × 32 a roupa e as cores ainda se leem, mas o rosto vira 1 ou 2 pixels.
- **Composições de conferência:** em `character/composites/`, uma por configuração e resolução. Cada uma empilha idle, walk, run e attack (ou harvest_axe), com sombra.
- **Metadados:** `character/metadata/character_metadata.json`. Para cada arquivo: camada, quadro, origem, linhas, fps e nomes de animação `idle_down`, `walk_left`… prontos para montar SpriteFrames.

**Verificações feitas nos 123 PNGs:**
- Dimensões iguais a colunas × linhas × quadro.
- Transparência real: só alfa 0 ou 255 nas camadas, e a sombra com alfa 92.
- Nenhum arquivo vazio.
- Nenhum pixel de cabo de ferramenta nas camadas de corpo, armadura e espada nem nas composições sem machado.
- Armadura, espada e machado somem quando desligados.

## 9. Limitações
- **Traje da referência:** a roupa original da oficina é medieval (túnica, calças de lã, botas). Para reproduzir a referência, foi feito um **ajuste pontual numa cópia de trabalho da oficina**:
  - um traje "casual" (camiseta de manga curta com gola redonda, calça jeans com barra, jaqueta bege amarrada com faixa, painel traseiro, mangas, nó e pontas que balançam, tênis com sola);
  - um estilo de cabelo "curto desarrumado";
  - uma paleta de castanho-escuro.

  Nada disso muda a arquitetura nem os outros modelos. **O artefato publicado não foi alterado.**
- **Resolução do rosto:** em 96 × 128 a cabeça tem cerca de 17 pixels. Os olhos verdes aparecem, mas a franja e as mechas viram poucos agrupamentos. O cabelo fica mais "arredondado" que na ilustração.
- **Expressões:** a oficina tem neutra, feliz, séria, triste e irritada. **"Surpreso" e "Determinado" não existem**, por isso não foram inventadas.
- **Ataque desarmado:** usa a mesma animação de golpe com a mão vazia. Não há uma animação de soco própria.
- **Mão no cabo:** a mão envolve o cabo como um punho fechado; os dedos não são modelados um a um. Na pose "sempre na mão" da oficina, o machado fica apontado para a frente em idle, walk e run.
- **Armadura e jaqueta:** o gambesão cobre a cintura e o quadril. As pontas da jaqueta aparecem pouco por baixo dele.
- **Pé que toca a borda:** em walk e run o pé da frente encosta na linha de baixo do quadro 96 × 128. Isso já acontecia no enquadramento original da oficina, que não foi mudado.
