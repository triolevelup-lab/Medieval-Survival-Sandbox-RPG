# 0.10.7 — Saídas seguras para o save e porta mais leve

Feita a partir das pendências 1 a 4 de `equipe/PENDENCIAS.md`. Os formatos dos arquivos não mudaram (personagem v2,
mundo v4, região v1, índice 1). O `config/name`, o `world_id` e os caminhos dos saves também não mudaram.

- **Save antigo com arquivo estragado não trava mais de cara.** É a primeira abertura de um save da 0.10.4 ou
  anterior, sem índice de gerações. Se um arquivo estiver estragado ou faltando, o jogo tenta o `.tmp` e depois o
  `.bak` daquele arquivo, com a mesma validação. Só trava se nenhuma cópia servir.
  - Nada é tocado antes de tudo passar na conferência.
  - O arquivo estragado e as cópias estragadas são guardados de lado (`_invalido_`), nunca apagados.
  - Cópia de versão mais nova continua travando.
- **Limite:** a 0.10.4 gravava personagem e mundo separados. Por isso a cópia pode não ter a última ação, e o aviso
  na tela diz isso. A trava da 0.10.5 existia por esse motivo. A pessoa responsável aprovou a troca na pendência 1.
- **Saída na tela quando o save trava.** O painel "PARTIDA PROTEGIDA" mostra o motivo e dois botões:
  - TENTAR DE NOVO confere de novo e, se existir, abre pela última cópia verificada;
  - SAIR DO JOGO fecha o jogo.

  Nenhum dos dois apaga ou grava arquivo. O painel funciona com o jogo pausado e responde ao toque.
- **Porta, portão e janela não gravam mais o mundo inteiro no toque.** A gravação volta para o intervalo de 0,6 s,
  como até a 0.10.4. Também gravam: outra ação, o autosave, a pausa, a perda de foco, o Voltar e fechar o jogo.
  - Medido num contêiner Linux na nuvem, com 6.001 peças: o toque caiu, em média, de 54–67 ms para cerca de 12 ms.
  - A gravação, de cerca de 45 a 60 ms, não sumiu: agora acontece 0,6 s depois do toque.
  - Vários toques seguidos viram uma gravação só.
  - Não medido no celular.
- **Teste `cache` sem corrida de tempo.** O save do personagem do começo do jogo caía na janela do teste. Agora o
  teste faz esse save antes da janela. O limite e as expectativas antigas não mudaram.
- **Não feito nesta versão:** regionalizar as peças construídas (o diagnóstico do Codex em `docs/0106_RELATORIO.md`,
  item 39). Continua para depois.

**Testado no Linux** (contêiner na nuvem, Godot 4.3, clone novo importado duas vezes, pastas isoladas):

- suíte oficial: 1.170 conferências e 0 falhas, 115 delas nas 13 fases novas;
- integridade da 0.10.5: PASS;
- streaming da 0.10.6: 206 conferências e 0 falhas;
- um save gravado pela própria 0.10.4 abriu pelo `.bak` com o mundo, o personagem ou uma região cortados ao meio.

**Não testado no Android nem num celular.**

[Relatório](docs/0107_RELATORIO.md) · [Contrato do armazenamento (nota da 0.10.7)](docs/0105_ARMAZENAMENTO.md) · [Captura do painel](docs/0107_capturas/painel_partida_protegida.png)
