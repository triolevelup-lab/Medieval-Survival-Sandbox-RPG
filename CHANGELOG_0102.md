# 0.10.2: natação com animações próprias (Oficina de personagens)

Atualização **incremental** sobre a 0.10.1. Continuam iguais:

- o mapa, os terrenos, os biomas, os chunks, os rios, os lagos, o avião, as cavernas, as árvores e as pedras;
- o inventário, o crafting, a construção, o combate, os slimes e o XP;
- o save na **versão 4**, sem migração;
- o nome do projeto, a pasta do save, as coordenadas e os IDs;
- a máquina de estados da natação, a profundidade pelos pés, as velocidades (nadando = 75 % da caminhada) e a colisão.

Só `config/version` mudou, para `"0.10.2"`.

## O que mudou

A natação da 0.10.1 usava a caminhada com um shader. Agora o player01 tem **animações de natação próprias**,
renderizadas pela **Oficina de personagens** com os parâmetros dele:

- **Nadando:** braçada `swim_crawl` da oficina (`swim_<direção>`), 10 quadros a 10 FPS.
- **Parado na água funda:** pernada de sustentação `swim_tread` (`swim_idle_<direção>`), 10 quadros a 7 FPS, sem
  deriva.
- **Entrando e saindo:** `swim_wade_deep` (`swim_wade_<direção>`), andando com a água subindo até o peito, 8 quadros
  a 5 FPS, sem mergulho.
- **4 direções**, com a esquerda desenhada (sem espelho).
- **Armaduras na água:** a Túnica Acolchoada e o Peitoral de Madeira têm as mesmas 3 animações e acompanham o corpo
  quadro a quadro. Arma e ferramenta somem na água, deixando as mãos livres.
- **A água continua no shader:** a parte submersa fica azul no lago e dourada no rio. A oficina diz, no alfa de cada
  pixel, o que está embaixo d'água. Há uma linha d'água só.
- **Trocar de direção nadando** troca só a animação: a braçada continua do mesmo quadro.

Nada foi acrescentado à jogabilidade: nada de ataque na água, mergulho, oxigênio, afogamento, estamina, dano ou
itens de natação.

## Documentos

- **`docs/NATACAO_OFICINA_RELATORIO.md`**: relatório com os 20 itens.
- `docs/natacao_oficina_capturas/`: as 15 cenas pedidas, mais a comparação com a 0.10.1.
- `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`: o que é a oficina e o que fica para o futuro.
- `tools/oficina_export/LEIA-ME.md`: como as folhas foram exportadas e como repetir.

> **Aviso honesto:** executado na Godot 4.3 num computador Linux: 33 fases e 854 verificações sem janela, com 0
> falhas, mais capturas, medições e checagem do shader com renderização por software. **Não foi exportado nem
> testado num aparelho Android e não foi aberto no editor.** A memória de vídeo subiu 45,7 MB com as 9 folhas novas.
