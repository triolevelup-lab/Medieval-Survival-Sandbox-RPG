# 0.9.0 — Complete World Redesign

Atualização feita em cima da 0.8.0, sem recriar o projeto. Continuam iguais:
- os sistemas da 0.8.0: chunks, biomas, terrenos, água, cavernas, copas transparentes e painel de depuração;
- os sistemas da 0.7.1: coleta, criação, bancadas, construção com martelo, portas e telhados;
- os saves `user://save_game.json` e `user://world_save.json`;
- o `world_id = "demo_world"`;
- o nome do projeto (mesma pasta de save);
- a escala do jogo e a pixel art.

O relatório completo (os 14 itens pedidos) está em **`docs/090_RELATORIO.md`**. Auditoria e plano, escritos antes das
mudanças: `docs/090_AUDITORIA_E_PLANO.md`. Assets integrados e pendentes: `docs/090_ASSETS_PENDENTES.md`.

> **Aviso honesto:** a versão foi executada na Godot 4.3, num computador Linux na nuvem: testes automáticos sem
> janela, ferramentas e capturas de tela com desenho por software. **Não foi testada num aparelho Android nem dentro
> do editor.** O roteiro para o celular está no relatório, item 14.

## O que mudou
- **O mapa de teste da 0.7.1 saiu do jogo.** Foram removidos:
  - as camadas de tiles `Ground`, `Objects` e `Canopy`;
  - os 7 recursos fixos da cena e as 85 árvores convertidas;
  - as cercas e obstáculos sólidos;
  - o bioma `starting_valley`, a região "Vale Inicial" e o `legacy_rect`;
  - o código que desenhava e consultava o mapa antigo.

  Os arquivos removidos continuam no histórico do Git: commit `108aca6` ("Baseline: Projeto Medieval Prototipo 0.7.1").
- **Mundo novo de 1024 × 1024 tiles**, com geografia nova:
  - norte gelado e montanhas;
  - pinheiral;
  - cordilheira do leste;
  - planalto rochoso;
  - floresta do oeste;
  - planícies centrais;
  - bosque colorido;
  - costa tropical;
  - terras secas;
  - vale do rio.

  Há também rio principal com afluentes, 6 lagos, 8 vaus, clareiras e lugares espalhados pelos 4 quartos do mapa.
  São 11 biomas: 10 na superfície e o das cavernas. Há 2 novos (Planalto Rochoso e Bosque Colorido), e o
  `starting_valley` saiu.
- **Local do Acidente:**
  - o jogador começa numa clareira da floresta do oeste, ao lado de um avião grande caído (22 × 12 tiles);
  - o avião é montado por partes, com colisão, ordem de desenho e transparência quando o jogador passa atrás;
  - não há estrada, pista nem construção;
  - a arte do avião é **provisória** e está marcada como provisória.
- **As suas árvores e pedras** (7 imagens):
  - 45 espécies de árvore, com 5 estados cada: inteira, com corte, sem folhas, caindo e toco;
  - 40 tipos de pedra, com até 5 desenhos, do maior às pedrinhas (a pedra e a colisão diminuem a cada golpe);
  - cada tipo de pedra nasce grande, média ou pequena.

  Foram acrescentadas aos biomas junto das árvores e rochas da 0.8.0, que continuam. Os recortes foram feitos sem
  redimensionar; só o carvalho ancestral foi reduzido a 1/4. As imagens originais estão guardadas sem mudança.
- **Novo efeito de queda** para as árvores que têm o desenho "caindo": a árvore inclina, deita e desaparece,
  deixando o seu toco.
- **Espaçamento:** árvores e pedras grandes só nascem onde cabem.
- **Cavernas:**
  - as 3 cavernas são as mesmas por dentro, e o progresso salvo nelas continua valendo;
  - as entradas mudaram de lugar: Gruta do Bosque perto da floresta inicial, Caverna da Montanha na cordilheira do
    leste e Cavernas Profundas nas montanhas do norte.
- **Save do mundo versão 4**, com migração única dos saves da 0.5 à 0.8.0. A migração:
  - faz uma cópia `world_save_v<n>_pre090_backup.json` antes de qualquer mudança;
  - arquiva os registros e as construções do mapa antigo em `user://world/demo_world/_pre090/`;
  - leva o jogador ao Local do Acidente uma vez.

  Inventário, XP, nível, atributos, vida, equipamentos e configurações não são tocados.
- **Ferramentas:**
  - `tools/world_authoring/user_sprites.py` recorta as suas folhas;
  - o recortador `tree_sheet_slicer.gd` agora também lê os recortes por região e gera as pedras;
  - gerador do mundo novo;
  - avião provisório;
  - medidor de desempenho com abertura e memória;
  - testes automáticos A–F (206 verificações, 0 falhas).

## Arte provisória e pendente
Os **terrenos** que você vai enviar ainda não chegaram: os terrenos continuam como na 0.8.0. O **avião** é provisório.
As 4 árvores provisórias da 0.8.0 continuam, a seu pedido. Lista exata em `docs/090_ASSETS_PENDENTES.md`.

## Não volte o save para a 0.8.0
A 0.8.0 não lê o save versão 4: ela guarda uma cópia e começa o mundo do zero. Para voltar, restaure
`world_save_v3_pre090_backup.json` (ou `v2`) como `world_save.json` e devolva a pasta
`user://world/demo_world/_pre090/overworld` para `user://world/demo_world/overworld`. Nesse caso, o que foi feito na
0.9.0 se perde.
