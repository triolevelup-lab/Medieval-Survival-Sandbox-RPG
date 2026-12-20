# Vida selvagem, monstros e ecossistema • prévia da 0.11.0

**Já é possível jogar com a fauna.** Há animais soltos, filhotes, caça, coleta de fibra, captura com corda, cercado e cavalo que aceita montaria. A equipe ainda precisa conferir a Oficina humana, o acabamento das poses e o comportamento no celular. O projeto mantém o número de lançamento 0.10.8 enquanto esses pontos estiverem abertos. Use uma partida de teste separada.

[Espécies e presas](0110_ESPECIES.md) · [Oficina e arte](0110_OFICINA.md) · [Medições e dados brutos](0110_MEDICOES.md) · [Testes e roteiro para celular](0110_TESTES.md)

## O que entrou no mundo

| Conteúdo | Quantidade e alcance |
|---|---|
| Fichas de fauna | 36 animais e 18 monstros, incluindo o Slime verde existente. Há 36 modelos juvenis, total de 90 modelos. |
| Animações | 785 combinações de modelo e movimento. Oito direções por combinação, 6.280 sequências direcionais. Há famílias que compartilham gestos. |
| Quadros | 44.544 posições na linha do tempo, com 38.812 imagens distintas contadas dentro de cada modelo. |
| Páginas | 430 PNG, 20.863.708 bytes no repositório. As 430 páginas juntas em RGBA8 ocupariam 774,94 MB, antes de qualquer custo do motor. O jogo carrega as páginas da pose usada. |
| Itens | 54 itens de carne ou material equivalente específicos de cada espécie, couro cru, fibra vegetal, corda, sela, rédeas e dois porretes. Seis imagens de capim, em três tamanhos, inteiro ou cortado. |

O [catálogo](0110_ESPECIES.md) lista cada nome, ID, habitat principal e alternativos, presas, carne, drops, vida, dano, XP e escala. Na área das cavernas são elegíveis o Morcego, a Salamandra-Cega, o Slime Abissal, o Aracnídeo das Profundezas e o Devorador das Cavernas. A área precisa oferecer espaço livre. A lista não garante que todos apareçam em cada visita.

## Onde procurar e como jogar

Aproxime-se do capim com pontas claras nas planícies, florestas temperadas, densas ou tropicais e nos bosques colorido e de cerejeiras. Toque nele e use **COLETAR** a até 57 pixels por caminho livre. Os tufos fornecem de 1 a 2, 2 a 4 ou 4 a 6 fibras conforme o tamanho. O corte é registrado. As cinco novas receitas estão na bancada de trabalho 3 × 3, pela grade ou pelo livro. As receitas antigas mantêm o custo por célula existente.

| Produto | Desenho na grade | Total |
|---|---|---|
| Corda | FFF | 12 fibras, quatro em cada posição |
| Porrete de madeira | W / W / W | 12 madeiras, quatro por posição na vertical |
| Porrete de pedra | SS / SS | 20 pedras, cinco por posição |
| Sela | HHH / RWR | 6 couros crus, 2 cordas, 4 madeiras |
| Rédeas | HRH | 2 couros crus, 1 corda |

A barra separa linhas. F representa fibra, W madeira, S pedra, H couro cru e R corda. Cada produção rende uma unidade.

1. Equipe um porrete como arma. Use o ataque normal contra **Coelho-do-Campo, Ovelha, Cavalo, Vaca, Cervo, Cabra-Montês ou Carneiro-Selvagem**. Ao atingir o limiar de metade da vida, o porrete deixa a criatura inconsciente por 30 segundos ativos. Outras armas podem matá-la.
2. Aproxime-se e toque em **AMARRAR** com uma corda disponível. Um animal acompanha o personagem de cada vez. A linha curva mostra a folga e o movimento da criatura tem limite de 128 pixels. Se o vínculo com o jogador se esticar além da tolerância, o sistema tenta soltar e devolver a corda. Ela não se enrola nos obstáculos.
3. Com o animal preso, toque numa árvore válida ou numa cerca de madeira comum ou reforçada concluída. Use **PRENDER AQUI**. A âncora fica registrada pelo ID. Cortar a árvore ou demolir o poste permite reconciliar o vínculo e devolver uma corda quando a área for carregada. A demolição e a liberação podem ocupar duas confirmações separadas. A conciliação pode ser repetida sem pagar outra vez.
4. Para o cercado, use as cercas e o portão da construção modular. Feche a passagem antes de soltar. O bloqueio vem da geometria da construção. Ao abrir, a passagem volta a ficar livre. Não há comando de pastoreio nem uma simulação distante de cercados.
5. Só o **cavalo adulto** aceita a domesticação. Espere acordar, deixe amarrado e use **ACALMAR** três vezes com cinco segundos entre elas. Solte ou desamarre. Selecione para equipar ou retirar sela e rédeas, opcionais nesta prévia.
6. Use **MONTAR**. A intensidade do controle escolhe passo, trote ou galope. O corpo do cavalo passa a conduzir o deslocamento. A ação bloqueia combate, coleta, trabalho, natação e viagem. **DESMONTAR** procura entre 16 posições com solo livre, alcance, colisão e visão válidos. Se não houver espaço ou a gravação falhar, o vínculo de montaria continua.

## Decisões e ciclo de vida

| Componente | Função e referências |
|---|---|
| `scripts/world.gd` | Liga a fauna aos chunks, passagem, captura do estado antes do save e troca de mapa. Os mapas, água, natação, avião e geografia continuam iguais. |
| `data/wildlife/species.json`, `catalog.gd` | Fichas leves, habitats e validação de registros. Identidade por mapa e ID, sem depender de número temporário de nó. |
| `wildlife.gd` | Gerencia a fila de chunks, população, índice de posições, vínculos e transações. Carrega os registros daquele mapa antes da distribuição natural. |
| `animal.gd`, `atlas.gd` | O corpo próximo recebe a colisão, a pose e os encaixes, com páginas sob demanda. Ao mudar de movimento, libera referências às páginas do anterior. |
| `behavior.gd`, `family.gd` | Percepção, intenção, alimentação, vínculos de grupo, nascimentos e crescimento quando ativos. |
| `actions.gd` e `scripts/main.gd` | Seleção no cenário, alcance e botões contextuais. O diagnóstico opcional exibe alvo, vida, ID, chunk, confiança, mapa, cordas, montaria, páginas, decisões e navegação. |
| `WorldState`, `SaveSchema` e `SaveGeneration` | Registros no mundo, validação e publicação pelos índices e réplicas usados pelo jogo. |

Cada chunk carregado entra na fila. Por passo de física, o sistema considera um chunk, até duas oportunidades de população, candidatos juvenis e seis de capim. A semente inclui mapa, seed do mapa e ID da oportunidade. A segunda tentativa de população pode ser omitida. A escolha comum dá 18% de probabilidade ao grupo dos monstros, sujeita a habitat, tamanho, colisão e distância do início. O Slime verde dos marcadores e o Ancestral têm caminhos próprios. Não há garantia matemática de proporção em toda tela.

No afastamento, a criatura modificada ou deslocada guarda o estado e sai da árvore de cenas. A seleção e a captura transitória pelo gigante são liberadas. Corpos e texturas deixam de ser necessários. Permanecem fichas, registros, índices e recursos ainda referenciados por outras cenas. Fora da área ativa, os registros ficam congelados. Não há relógio global que simule cada animal distante. Reabrir carrega o mesmo cavalo, arreios, progresso de confiança, vínculo, montaria e posição confirmada. Os registros de morte impedem nova geração daquela identidade. O Slime histórico conserva as regras próprias de reaparecimento.

A vizinhança usa células de 240 pixels. A percepção combina distância, movimento, visão, orientação, ameaças, fome e grupo. O orçamento flexível de decisões é de 1.400 microssegundos por passo, com rodízio. Física e desenho têm custo separado. Quando a linha reta está bloqueada, a direção pode usar `world.find_path`. O movimento consulta a área carregada, terreno, água e bloqueadores lógicos das construções e usa o corpo físico. Uma presa foge e predadores escolhem pela lista de presas, fome, distância e vida. Há limite de perseguição, recuperação e teste de contato no quadro de impacto.

Herbívoros entram no gesto de comer e reduzem a fome. Isso não consome o capim colhível do jogador. Uma caça bem-sucedida aciona alimentação do predador sem premiar o jogador. A fome e a perseguição são temporárias. O jogador recebe os itens pela morte provocada por ele, com XP de adultos e sem XP de filhotes. Não foi criado sistema de fome humana, preparo de comida ou nova moeda.

A família verifica períodos ativos de 30 segundos. Pares elegíveis da mesma espécie podem gerar um jovem após 900 segundos elegíveis, com espaço, saúde, proximidade e limites locais. O crescimento é testado aos 1.800 segundos ativos e aguarda espaço para o corpo maior. A reprodução é conservadora, limitada à primeira geração. A vida em grupos, os nascimentos e a reposição depois de muita caça precisam de avaliação longa.

## Encontros especiais

O Devorador Ancestral tem um único identificador na superfície. A busca determinística escolhe um chunk de floresta densa e procura ali uma área livre. Ele pode agarrar uma presa pequena da sua lista. No quadro de contato, a apresentação acompanha o encaixe da mão e se aproxima da boca. O ponto físico permanece na origem. Interrupção antes do consumo solta a presa. O consumo confirmado a mata sem carne ou XP para o personagem. A morte do Ancestral pelo jogador vale 350 XP. Se o local estiver todo ocupado, o surgimento pode ser adiado.

O Slime mantém marcadores, combate, gel, cristal e experiência do sistema anterior. Sua cena ganhou novas poses e o drop de carne. Somente `assets/enemies/slime_sheet.png` e sua ficha `.import` saíram do projeto após conferir referências e testar a cena. Ambos continuam no histórico Git.

## Partida e riscos

Os números de versão permanecem personagem 2, mundo 4, região 1 e índice 1. **O conteúdo do mundo foi ampliado.** Cada mapa pode possuir `wildlife_v1`. Uma partida anterior sem esse campo começa com a fauna natural sem apagar as alterações antigas. Registros incompatíveis passam pela validação da geração. Itens e XP acompanham a confirmação das ações. Falhas de escrita revertem a mudança submetida. Progresso confirmado é diferente do movimento ainda não salvo. O cache de regiões de recursos naturais e o índice das construções continuam independentes.

A quantidade de registros alterados no mundo e o tempo para regravar o arquivo principal podem crescer durante exploração longa. Não há garantia de leitura segura por versões anteriores, nem de resistência a qualquer falha física de armazenamento. **Use cópia de segurança da pasta inteira, incluindo generations, e uma instalação de teste isolada.**

## Balanço

O resultado mais importante para a jogabilidade foi recuperar uma casa com 48 estruturas ao todo, incluindo cercado e duas bancadas, duas ovelhas, uma vaca e um cavalo domesticado depois de viagens e reabertura. A mediana de abertura subiu de 783,16 para 1.179,46 ms e a RAM residente de 207,77 para 251,24 MB frente à 0.10.8 no mesmo roteiro Linux. A reorganização dos atlas poupou 39,40 MB entre prévias da fauna. Com 3.000 registros distantes e sem corpos, o ensaio separado mediu 240,51 MB. Os [resultados completos](0110_MEDICOES.md) incluem picos, IA, navegação, vínculos, galope, 6.000 peças, gravação e quadros.

A prévia está na [branch da fauna](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/wildlife-ecosystem-0.11.0) e no [ZIP da branch](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/archive/refs/heads/codex/wildlife-ecosystem-0.11.0.zip). A Oficina 2 ainda precisa do HTML do proprietário para gerar e verificar a cópia combinada. O botão de montagem, o acabamento de modelos, a fauna em sessões longas e os custos em Android precisam de revisão antes do lançamento. Não há APK desta rodada.
