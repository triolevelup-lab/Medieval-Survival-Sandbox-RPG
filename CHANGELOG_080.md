# 0.8.0 — World & Environment System

Atualização feita em cima da 0.7.1, sem recriar o projeto. Continuam iguais:
- os sistemas da 0.7.1: coleta, criação, bancadas, construção com martelo, telhados e portas;
- os saves `user://save_game.json` e `user://world_save.json`;
- o `world_id = "demo_world"`;
- o nome do projeto (mesma pasta de save);
- a escala do jogo e a pixel art.

O relatório completo (diagnóstico, sistemas, arquivos, compatibilidade, testes, pendências e próximos passos) está em
**`docs/080_RELATORIO.md`**.

> **Aviso honesto:** desta vez a versão **foi executada na Godot 4.3**, num computador Linux na nuvem: testes
> automáticos sem janela, ferramentas e capturas de tela com desenho por software. **Não foi testada num aparelho
> Android nem dentro do editor.** O roteiro para o celular está em `docs/080_RELATORIO.md`, seção E5.

## O que há de novo
- **Mundo grande planejado:** as "Terras de Valdora", 384 × 384 tiles. O mapa da 0.7.1 fica no mesmo lugar, como
  "Vale Inicial". Também há:
  - 10 biomas e 13 terrenos;
  - 3 lagos e 2 rios com 3 vaus;
  - estradas e 4 lugares marcados;
  - 3 cavernas.
- **Chunks** de 16 × 16 tiles que carregam e descarregam sozinhos, montados aos poucos (até 3 ms por quadro).
  Descarregar nunca apaga nada.
- **Árvores e rochas** por espécie:
  - vida e madeira proporcionais ao tamanho;
  - corte com machado e mineração com picareta;
  - estado salvo por região;
  - recompensa uma vez só.
- **Água funda** bloqueia, **água rasa** dá para atravessar. A animação é compartilhada, e a água está preparada para
  nadar, pescar e barcos (nada disso implementado).
- **Cavernas** em mapas separados: entrar e sair pela passagem, voltar para onde entrou, estado salvo por caverna,
  sem inimigos e sem construção.
- **Copas transparentes** quando o jogador passa por trás. Os **telhados** continuam transparentes em qualquer lugar
  do mapa (detector de cômodos por grupos de paredes).
- **Save do mundo versão 3** no mesmo arquivo:
  - migração automática da 0.7.1;
  - cópia de segurança `world_save_v2_pre080_backup.json`;
  - posição do jogador e mapa atual salvos;
  - registros novos em arquivos por região (`user://world/demo_world/...`).
- **Painel de depuração** (F3 ou toque com 3 dedos): chunks, coordenadas, bioma, terreno, IDs, passagens, desempenho
  e minimapa.
- **Ferramentas:**
  - gerador do mundo;
  - recortador da folha de árvores 512 × 640 (acha a base do tronco e não redimensiona);
  - validador do mundo;
  - medidor de desempenho;
  - testes automáticos.

## Novas ações
| Ação | No celular | No computador |
|---|---|---|
| Entrar ou sair de uma caverna | Chegar perto da entrada e tocar nela | Clicar |
| Ligar ou desligar o painel de depuração | Tocar com 3 dedos ao mesmo tempo | F3 |

## Arte provisória
Alguns terrenos, 4 espécies de árvore (pinheiro, pinheiro nevado, tropical, seca) e as imagens da entrada e da saída
das cavernas são **provisórios**: servem para testar, não são a arte final. A lista exata, com formato e tamanho, está
em `docs/080_ASSETS_PENDENTES.md`. Os carvalhos, as rochas, a estrada e os tiles cheios de grama, terra e areia usam
a arte original.

## Não volte o save para a 0.7.1
A 0.7.1 não lê o save versão 3: ela guarda uma cópia e começa o mundo do zero. Para voltar, restaure
`world_save_v2_pre080_backup.json` como `world_save.json`. O que foi feito na 0.8.0 se perde nesse caso.
