# Véspera — Reinos da Bruma

Esta é a linha de desenvolvimento de mundos por semente sobre a 0.11.0. A primeira tela oferece dois caminhos, com partidas independentes. Para continuar sua partida antiga, escolha **Mundo original · 0.11.0** e depois **Entrar no mundo original**. Para experimentar as sementes, escolha **Criar mundo**. Faça uma cópia completa da pasta da partida antes de experimentar uma versão de desenvolvimento. Guarde a instalação anterior e evite abrir uma mesma partida em versões diferentes.

[Menu](bruma/titulo.png) · [Acidente no mundo novo](bruma/acidente.png) · [Gruta na encosta](bruma/entrada.png) · [Partida original](bruma/classico.png)

## O que voltou

A tentativa de eliminar imagens prontas no cenário também tinha afastado do jogo o personagem e os controles que o proprietário queria manter. O pedido foi esclarecido. Árvores, pedras, flores, vegetação, água e a entrada da gruta nos mundos novos são desenhadas por código. A cena clássica continua com a arte original.

- O menu usa por padrão o player01 do jogo. **Personalizar → Original → Salvar aparência** restaura esse visual mesmo após experimentar as outras abas. O modelo alternativo oferece 20 peças de cima, 20 de baixo, cabelo, óculos, cores, altura e peso. Os controles desse modelo alternativo não alteram o corpo original nem concedem equipamento.
- A [Oficina 2](REFERENCIA_OFICINA_DE_PERSONAGENS.md) é a referência de produção. O artista pode modelar e animar em código e depois exportar os quadros para a Godot. É assim que o jogo guarda as animações que foram recuperadas. A natação histórica foi exportada com a Oficina 1. Os atlas, o shader e o personagem clássico ficaram intactos. A jornada usa os mesmos quadros de repouso, caminhada, corrida, ataque, coleta, construção e água e as peças de montaria do cavaleiro original.
- A [ferramenta de fauna](../tools/oficina_export/fauna/) e o [instalador de integração](../tools/oficina_export/fauna/Integrar-Oficina-2.html) estão no projeto. O HTML humano oficial externo de 1.259.627 bytes não estava disponível nesta sessão. O menu de aparência não substitui a Oficina 2. As 90 representações clássicas e o pipeline de produção permanecem acessíveis. Veja [como integrar](0110_OFICINA.md).
- Joystick, espada, picareta, martelo, mochila e molduras usam os recursos originais. A mão e a estrela foram desenhadas por código para as ações de usar e lançar magia. Os controles de movimento e de ação têm áreas separadas. Os avisos podem quebrar em duas linhas.
- As 68 partes vêm de `crashed_plane.tres`. No mundo novo, o deslocamento entre os pés e o marcador reproduz o acidente original. A escala é de dois pixels da tela nova por pixel da cena antiga de 640 × 360. O terreno evita plantas sobre os destroços e a colisão é adaptada à grade nova. A cena clássica continua com seus retângulos físicos originais.

## Como experimentar

1. Escolha um nome e uma semente. A mesma semente e a mesma versão do gerador reproduzem o terreno. Deixar o campo vazio sorteia o código. Os lados medem 256, 512, 1.024 ou 2.048 blocos. O sandbox libera os materiais pela bolsa e o catálogo. Sobrevivência usa custos, vida, combate e XP.
2. Abra **Guia** para encontrar as coordenadas da gruta. A semente escolhe entre 108 pontos da superfície a partir das pedras, do relevo, da água e do acesso. A trilha termina na face sul da rocha. Ao se aproximar, o botão da mão muda para **Descer**. A escavação manual em chão livre cria uma abertura menor. O arco subterrâneo em (0, 0) retorna ao ponto da descida.
3. Toque no tronco, na rocha ou em um veio de minério. Em **Criar** combine 12 formas, 19 componentes principais, 9 madeiras e 16 runas. **Comparar** mostra como a troca afetará seus seis atributos. Em **Talentos → Atlas arcano**, gaste os pontos obtidos ao passar de nível. Veja o [guia das 32.832 variantes de equipamento, da defesa e das 32 magias](BRUMA_MATERIAIS.md).
4. Explore Mangue de Âmbar, Campos de Vidro e Mata Lunar. Há um povoado com mercador, curandeira e guarda a oeste, e ruínas com uma relíquia a leste. O arco em (42, 3) leva a cinco reinos ou aceita uma palavra na pedra dimensional. A palavra altera terreno, cores e características dos dois modelos daquele tipo de dimensão. A variedade usa famílias predefinidas.
5. Para jogar em grupo, todos precisam da mesma versão (VSP2). O anfitrião abre a partida para amigos e os demais entram por **Rede local**. Use apenas uma rede privada confiável. Há descoberta UDP pela porta 39438 e sessão ENet na 39437, até quatro pessoas incluindo o anfitrião. Todos compartilham bolsa, vida, XP e viagens. A gravação, a montaria e algumas interações são do anfitrião. Não há servidor público, contas ou garantias contra participantes maliciosos.

## Compatibilidade e limites

O nome de aplicação e o identificador `demo_world` permanecem os mesmos. O menu adia os catálogos do mundo original até a abertura. A lista de sementes consulta somente fichas. Os mundos novos usam `user://vespera/`, com um arquivo por mundo, verificação de integridade e cópia anterior. Uma viagem grava a posição e o destino antes de trocar de mapa. Não há conversão entre os formatos. Os arquivos por semente ainda não passaram pela bateria de interrupções da arquitetura transacional clássica.

Os sistemas de construção modular, cercados, cordas, domesticação e ecologia completos da 0.11.0 continuam no **Mundo original**. No modo por semente há pisos, paredes, cercas, coleta, animais de proximidade, criação de itens, combate e montaria simplificados. Há 30 modelos procedurais nas famílias de superfície, subsolo e outras dimensões. As criaturas comuns usam a região de origem como identidade. Mortes e cavalos adquiridos têm registros próprios. Este estágio ainda requer testes de exploração longa e de rede entre celulares reais.

## Testes e medições

Ver [protocolo, resultados e limitações](BRUMA_TESTES.md).
