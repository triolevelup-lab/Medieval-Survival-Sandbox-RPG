# Evidências de execução da 0.10.5

Saídas dos testes Linux em pastas isoladas. Os trechos de regressão mostram as contagens e todas as falhas. Os tempos e tamanhos brutos são das duas rodadas sequenciais de cada carga. Veja [metodologia](0105_TESTES.md).

<details>
<summary>Resistência, processos, falhas e três leituras</summary>

```text
schema schema demo_world exit 0 [TESTE] OK      abrir  [TESTE] OK      região consistente  [TESTE] OK      rejeitar ["key", "overworld/r_90_90"]  [TESTE] OK      rejeitar ["world_id", "B"]  [TESTE] OK      rejeitar ["version", 2]  [TESTE] OK      rejeitar ["nodes", []]  [TESTE] OK      rejeitar ["nodes", { "overworld:t_1_2": { "resource_id": "carvalho", "hp": 3, "exhausted": false } }]  [TESTE] OK      rejeitar ["nodes", { "cave_small:t_239_609": { "resource_id": "carvalho", "hp": 3, "exhausted": false } }]  [TESTE] OK      HP incoerente  [TESTE] OK      recusar personagem sem inventory  [TESTE] OK      recusar personagem sem equipment  [TESTE] OK      recusar personagem sem xp  [TESTE] OK      recusar personagem sem pending  [TESTE] OK      recusar personagem sem unknown_items  [TESTE] OK      recusar personagem sem version  [TESTE] OK      recusar personagem sem hp  [TESTE] OK      segunda sessão  [TESTE] OK      gravar na primeira  [TESTE] OK      escritor antigo bloqueado  [TESTE] FASE schema: 19 ok, 0 falhas
actions actions demo_world exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno normal { "ok": true, "reason": "", "sid": "bp_1797588089_5462", "position": (7840, 19328), "refund": "" } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1 } [TESTE] OK      demolição desfeita  [TESTE] OK      reembolso confirmado uma vez  [TESTE] OK      grade desfeita  [TESTE] OK      livro desfeito  [TESTE] OK      grade confirmada  [TESTE] OK      livro confirmado  [TESTE] OK      bancada desfeita  [TESTE] OK      bancada confirmada  [TESTE] OK      pedra disponível  [TESTE] OK      mineração desfeita  [TESTE] OK      mineração confirmada { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "stone": 3, "wood_plank": 9, "basic_pickaxe": 1 } [TESTE] FASE actions: 14 ok, 0 falhas
actions again demo_world exit 0 [TESTE] OK      pedra esgotada  [TESTE] OK      equipamento e inventário  [TESTE] OK      só a bancada, sem o piso  [TESTE] FASE again: 3 ok, 0 falhas
AB worlds seed exit 0 [TESTE] OK      selecionar A  [TESTE] OK      gravar A  [TESTE] OK      regravar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      gravar B  [TESTE] OK      regravar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] OK      selecionar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] FASE worlds: 16 ok, 0 falhas
AB worlds check exit 0 [TESTE] OK      selecionar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] OK      selecionar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] FASE worlds: 12 ok, 0 falhas
AB worlds check exit 0 [TESTE] OK      selecionar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] OK      selecionar A  [TESTE] OK      isolamento P/W/R A  [TESTE] OK      rejeita alteração A  [TESTE] OK      selecionar B  [TESTE] OK      isolamento P/W/R B  [TESTE] OK      rejeita alteração B  [TESTE] FASE worlds: 12 ok, 0 falhas
late late demo_world exit 0 [TESTE] OK      selecionar mundo  [TESTE] OK      gravar região distante  [TESTE] OK      região estrangeira recusada  [TESTE] OK      aviso tardio ["Região recuperada de uma cópia verificada."] [TESTE] FASE late: 4 ok, 0 falhas
build-kill-before build kill-before exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP before
build-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1714 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-before 1 build obtido (0, 2) esperado (0, 2)
build-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1809 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-before 2 build obtido (0, 2) esperado (0, 2)
build-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1180 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-before 3 build obtido (0, 2) esperado (0, 2)
build-kill-intent build kill-intent exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP intent
build-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1770 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-intent 1 build obtido (0, 2) esperado (0, 2)
build-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1612 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-intent 2 build obtido (0, 2) esperado (0, 2)
build-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1527 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-intent 3 build obtido (0, 2) esperado (0, 2)
build-kill-partial build kill-partial exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP partial
build-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1497 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-partial 1 build obtido (0, 2) esperado (0, 2)
build-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1127 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-partial 2 build obtido (0, 2) esperado (0, 2)
build-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1659 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-partial 3 build obtido (0, 2) esperado (0, 2)
build-kill-staged build kill-staged exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP staged
build-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1030 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-staged 1 build obtido (0, 2) esperado (0, 2)
build-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1110 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-staged 2 build obtido (0, 2) esperado (0, 2)
build-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1298 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-staged 3 build obtido (0, 2) esperado (0, 2)
build-kill-validate build kill-validate exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP validate
build-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1906 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-validate 1 build obtido (0, 2) esperado (0, 2)
build-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1699 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-validate 2 build obtido (0, 2) esperado (0, 2)
build-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2031 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-validate 3 build obtido (0, 2) esperado (0, 2)
build-kill-verified build kill-verified exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP verified
build-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1513 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-verified 1 build obtido (0, 2) esperado (0, 2)
build-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2362 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-verified 2 build obtido (0, 2) esperado (0, 2)
build-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1049 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-verified 3 build obtido (0, 2) esperado (0, 2)
build-kill-rename build kill-rename exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP rename
build-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2003 us { "save_game.json": "user://test_sandbox/save_game.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-rename 1 build obtido (0, 2) esperado (0, 2)
build-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1230 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-rename 2 build obtido (0, 2) esperado (0, 2)
build-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1727 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-rename 3 build obtido (0, 2) esperado (0, 2)
build-kill-published build kill-published exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP published
build-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2293 us { "save_game.json": "user://test_sandbox/save_game.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-published 1 build obtido (0, 2) esperado (0, 2)
build-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1835 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-published 2 build obtido (0, 2) esperado (0, 2)
build-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1930 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-published 3 build obtido (0, 2) esperado (0, 2)
build-kill-commit build kill-commit exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP commit
build-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2573 us { "save_game.json": "user://test_sandbox/save_game.bak", "world_save.json": "user://test_sandbox/world_save.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-commit 1 build obtido (0, 2) esperado (0, 2)
build-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1803 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-commit 2 build obtido (0, 2) esperado (0, 2)
build-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1024 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-commit 3 build obtido (0, 2) esperado (0, 2)
build-kill-committed build kill-committed exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP committed
build-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1170 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-committed 1 build obtido (1, 0) esperado (1, 0)
build-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1504 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-committed 2 build obtido (1, 0) esperado (1, 0)
build-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1259 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-committed 3 build obtido (1, 0) esperado (1, 0)
build-kill-cleanup build kill-cleanup exit -9 [TESTE] OK      antes 0 pisos e 2 tábuas  STOP cleanup
build-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1146 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-cleanup 1 build obtido (1, 0) esperado (1, 0)
build-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1324 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-cleanup 2 build obtido (1, 0) esperado (1, 0)
build-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1424 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-kill-cleanup 3 build obtido (1, 0) esperado (1, 0)
build-region build region exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      bloquear temporário  [TESTE] OK      retorno region { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 4 ok, 0 falhas
build-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1318 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-region 1 build obtido (0, 2) esperado (0, 2)
build-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1256 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-region 2 build obtido (0, 2) esperado (0, 2)
build-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1084 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-region 3 build obtido (0, 2) esperado (0, 2)
build-short build short exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno short { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 3 ok, 0 falhas
build-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1294 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-short 1 build obtido (0, 2) esperado (0, 2)
build-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1869 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-short 2 build obtido (0, 2) esperado (0, 2)
build-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1007 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-short 3 build obtido (0, 2) esperado (0, 2)
build-rename build rename exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno rename { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 3 ok, 0 falhas
build-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1212 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-rename 1 build obtido (0, 2) esperado (0, 2)
build-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1462 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-rename 2 build obtido (0, 2) esperado (0, 2)
build-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1130 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-rename 3 build obtido (0, 2) esperado (0, 2)
build-commit build commit exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno commit { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 3 ok, 0 falhas
build-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1177 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-commit 1 build obtido (0, 2) esperado (0, 2)
build-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1088 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-commit 2 build obtido (0, 2) esperado (0, 2)
build-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1602 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-commit 3 build obtido (0, 2) esperado (0, 2)
build-open build open exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno open { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 3 ok, 0 falhas
build-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2005 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-open 1 build obtido (0, 2) esperado (0, 2)
build-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1882 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-open 2 build obtido (0, 2) esperado (0, 2)
build-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1000 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-open 3 build obtido (0, 2) esperado (0, 2)
build-validate build validate exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno validate { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 3 ok, 0 falhas
build-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1178 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-validate 1 build obtido (0, 2) esperado (0, 2)
build-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1017 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-validate 2 build obtido (0, 2) esperado (0, 2)
build-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1689 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-validate 3 build obtido (0, 2) esperado (0, 2)
build-normal build normal exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      retorno normal { "ok": true, "reason": "", "sid": "bp_1797588201_3843", "position": (7840, 19328), "refund": "" } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1 } [TESTE] FASE build: 3 ok, 0 falhas
build-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1516 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-normal 1 build obtido (1, 0) esperado (1, 0)
build-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1246 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-normal 2 build obtido (1, 0) esperado (1, 0)
build-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1124 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-normal 3 build obtido (1, 0) esperado (1, 0)
build-player build player exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      bloquear temporário  [TESTE] OK      retorno player { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 4 ok, 0 falhas
build-player open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1261 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-player 1 build obtido (0, 2) esperado (0, 2)
build-player open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1325 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-player 2 build obtido (0, 2) esperado (0, 2)
build-player open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1105 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-player 3 build obtido (0, 2) esperado (0, 2)
build-bak_dir build bak_dir exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      guardar backup de teste  [TESTE] OK      impedir rename real  [TESTE] OK      retorno bak_dir { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 5 ok, 0 falhas
build-bak_dir open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1184 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-bak_dir 1 build obtido (0, 2) esperado (0, 2)
build-bak_dir open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1779 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-bak_dir 2 build obtido (0, 2) esperado (0, 2)
build-bak_dir open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1558 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-bak_dir 3 build obtido (0, 2) esperado (0, 2)
build-permission build permission exit 0 [TESTE] OK      antes 0 pisos e 2 tábuas  [TESTE] OK      temporário somente leitura  [TESTE] OK      retorno permission { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } [TESTE] OK      memória piso/tábuas { "simple_sword": 1, "padded_tunic": 1, "basic_axe": 1, "basic_pickaxe": 1, "wood_plank": 2 } [TESTE] FASE build: 4 ok, 0 falhas
build-permission open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1088 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-permission 1 build obtido (0, 2) esperado (0, 2)
build-permission open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1440 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-permission 2 build obtido (0, 2) esperado (0, 2)
build-permission open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1081 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS build-permission 3 build obtido (0, 2) esperado (0, 2)
tree-kill-before tree kill-before exit -9 [TESTE] OK      antes HP3 sem madeira  STOP before
tree-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1265 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-before 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1018 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-before 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-before open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1550 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-before 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-intent tree kill-intent exit -9 [TESTE] OK      antes HP3 sem madeira  STOP intent
tree-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1451 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-intent 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1359 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-intent 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-intent open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1434 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-intent 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-partial tree kill-partial exit -9 [TESTE] OK      antes HP3 sem madeira  STOP partial
tree-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1591 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-partial 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1059 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-partial 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-partial open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1092 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-partial 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-staged tree kill-staged exit -9 [TESTE] OK      antes HP3 sem madeira  STOP staged
tree-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1003 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-staged 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1002 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-staged 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-staged open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2794 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-staged 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-validate tree kill-validate exit -9 [TESTE] OK      antes HP3 sem madeira  STOP validate
tree-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1509 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-validate 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2378 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-validate 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1169 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-validate 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-verified tree kill-verified exit -9 [TESTE] OK      antes HP3 sem madeira  STOP verified
tree-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1401 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-verified 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1476 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-verified 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-verified open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1637 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-verified 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-rename tree kill-rename exit -9 [TESTE] OK      antes HP3 sem madeira  STOP rename
tree-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1557 us { "save_game.json": "user://test_sandbox/save_game.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-rename 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1076 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-rename 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1481 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-rename 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-published tree kill-published exit -9 [TESTE] OK      antes HP3 sem madeira  STOP published
tree-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2196 us { "save_game.json": "user://test_sandbox/save_game.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-published 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1231 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-published 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-published open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1406 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-published 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-commit tree kill-commit exit -9 [TESTE] OK      antes HP3 sem madeira  STOP commit
tree-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 3284 us { "save_game.json": "user://test_sandbox/save_game.bak", "overworld/r_7_19": "geração anterior" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-commit 1 tree obtido (3, 0) esperado (3, 0)
tree-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2554 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-commit 2 tree obtido (3, 0) esperado (3, 0)
tree-kill-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1445 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-commit 3 tree obtido (3, 0) esperado (3, 0)
tree-kill-committed tree kill-committed exit -9 [TESTE] OK      antes HP3 sem madeira  STOP committed
tree-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1490 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-committed 1 tree obtido (0, 3) esperado (0, 3)
tree-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1657 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-committed 2 tree obtido (0, 3) esperado (0, 3)
tree-kill-committed open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1502 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-committed 3 tree obtido (0, 3) esperado (0, 3)
tree-kill-cleanup tree kill-cleanup exit -9 [TESTE] OK      antes HP3 sem madeira  STOP cleanup
tree-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1707 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-cleanup 1 tree obtido (0, 3) esperado (0, 3)
tree-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2588 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-cleanup 2 tree obtido (0, 3) esperado (0, 3)
tree-kill-cleanup open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1994 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-kill-cleanup 3 tree obtido (0, 3) esperado (0, 3)
tree-region tree region exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      bloquear temporário  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 4 ok, 0 falhas
tree-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2455 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-region 1 tree obtido (3, 0) esperado (3, 0)
tree-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1287 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-region 2 tree obtido (3, 0) esperado (3, 0)
tree-region open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1276 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-region 3 tree obtido (3, 0) esperado (3, 0)
tree-short tree short exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1482 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-short 1 tree obtido (3, 0) esperado (3, 0)
tree-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1730 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-short 2 tree obtido (3, 0) esperado (3, 0)
tree-short open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1263 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-short 3 tree obtido (3, 0) esperado (3, 0)
tree-rename tree rename exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1432 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-rename 1 tree obtido (3, 0) esperado (3, 0)
tree-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 4542 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-rename 2 tree obtido (3, 0) esperado (3, 0)
tree-rename open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1297 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-rename 3 tree obtido (3, 0) esperado (3, 0)
tree-commit tree commit exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1596 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-commit 1 tree obtido (3, 0) esperado (3, 0)
tree-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1616 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-commit 2 tree obtido (3, 0) esperado (3, 0)
tree-commit open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1340 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-commit 3 tree obtido (3, 0) esperado (3, 0)
tree-open tree open exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1170 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-open 1 tree obtido (3, 0) esperado (3, 0)
tree-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1213 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-open 2 tree obtido (3, 0) esperado (3, 0)
tree-open open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1254 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-open 3 tree obtido (3, 0) esperado (3, 0)
tree-validate tree validate exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1418 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-validate 1 tree obtido (3, 0) esperado (3, 0)
tree-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1052 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-validate 2 tree obtido (3, 0) esperado (3, 0)
tree-validate open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1753 us {  } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-validate 3 tree obtido (3, 0) esperado (3, 0)
tree-normal tree normal exit 0 [TESTE] OK      antes HP3 sem madeira  [TESTE] OK      golpe aceito  [TESTE] OK      memória árvore/madeira { "simple_sword": 1, "padded_tunic": 1, "wood": 3, "basic_pickaxe": 1, "basic_axe": 1 } [TESTE] FASE tree: 3 ok, 0 falhas
tree-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1549 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-normal 1 tree obtido (0, 3) esperado (0, 3)
tree-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1411 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-normal 2 tree obtido (0, 3) esperado (0, 3)
tree-normal open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1454 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS tree-normal 3 tree obtido (0, 3) esperado (0, 3)
truncado open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1673 us { "world_save.json": "user://test_sandbox/generations/e9362ca4053ba4718e184ff56188dfd0fd91db8e05d14f1322cd9ff2af37f413.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS truncado 1 build obtido (1, 0) esperado (1, 0)
truncado open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1095 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS truncado 2 build obtido (1, 0) esperado (1, 0)
truncado open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1424 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS truncado 3 build obtido (1, 0) esperado (1, 0)
vazio open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1945 us { "world_save.json": "user://test_sandbox/generations/e9362ca4053ba4718e184ff56188dfd0fd91db8e05d14f1322cd9ff2af37f413.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS vazio 1 build obtido (1, 0) esperado (1, 0)
vazio open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1629 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS vazio 2 build obtido (1, 0) esperado (1, 0)
vazio open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1448 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS vazio 3 build obtido (1, 0) esperado (1, 0)
sem_estruturas open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1695 us { "world_save.json": "user://test_sandbox/generations/e9362ca4053ba4718e184ff56188dfd0fd91db8e05d14f1322cd9ff2af37f413.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS sem_estruturas 1 build obtido (1, 0) esperado (1, 0)
sem_estruturas open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1346 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS sem_estruturas 2 build obtido (1, 0) esperado (1, 0)
sem_estruturas open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1663 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS sem_estruturas 3 build obtido (1, 0) esperado (1, 0)
colecao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 4895 us { "world_save.json": "user://test_sandbox/generations/e9362ca4053ba4718e184ff56188dfd0fd91db8e05d14f1322cd9ff2af37f413.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS colecao 1 build obtido (1, 0) esperado (1, 0)
colecao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1293 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS colecao 2 build obtido (1, 0) esperado (1, 0)
colecao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1403 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS colecao 3 build obtido (1, 0) esperado (1, 0)
inventario open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2175 us { "save_game.json": "user://test_sandbox/generations/7a9414260e26945abea92c6bba5c32e722c328328ad8f530ed19697d15f674bb.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS inventario 1 build obtido (1, 0) esperado (1, 0)
inventario open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1500 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS inventario 2 build obtido (1, 0) esperado (1, 0)
inventario open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2005 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS inventario 3 build obtido (1, 0) esperado (1, 0)
outro_mundo open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 3734 us { "overworld/r_7_19": "user://test_sandbox/world/demo_world/overworld/r_7_19.bak" } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_mundo 1 tree obtido (0, 3) esperado (0, 3)
outro_mundo open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1701 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_mundo 2 tree obtido (0, 3) esperado (0, 3)
outro_mundo open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1394 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_mundo 3 tree obtido (0, 3) esperado (0, 3)
outra_chave open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2646 us { "overworld/r_7_19": "user://test_sandbox/world/demo_world/overworld/r_7_19.bak" } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outra_chave 1 tree obtido (0, 3) esperado (0, 3)
outra_chave open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1731 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outra_chave 2 tree obtido (0, 3) esperado (0, 3)
outra_chave open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1580 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outra_chave 3 tree obtido (0, 3) esperado (0, 3)
outro_id open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2232 us { "overworld/r_7_19": "user://test_sandbox/world/demo_world/overworld/r_7_19.bak" } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_id 1 tree obtido (0, 3) esperado (0, 3)
outro_id open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1388 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_id 2 tree obtido (0, 3) esperado (0, 3)
outro_id open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1621 us {  } seq=5 [TESTE] FASE open: 1 ok, 0 falhas
PASS outro_id 3 tree obtido (0, 3) esperado (0, 3)
futuro blocked demo_world exit 0 [TESTE] OK      abertura demo_world Save mais novo que esta versão. Atualize o jogo. OPEN 865 us {  } seq=4 [TESTE] FASE blocked: 1 ok, 0 falhas
futuro reject demo_world exit 0 [TESTE] OK      partida bloqueada e HUD notificado  [TESTE] FASE reject: 1 ok, 0 falhas
PASS preservação futuro
futuro_regiao blocked demo_world exit 0 [TESTE] OK      abertura demo_world Save mais novo que esta versão. Atualize o jogo. OPEN 2130 us {  } seq=5 [TESTE] FASE blocked: 1 ok, 0 falhas
futuro_regiao reject demo_world exit 0 [TESTE] OK      partida bloqueada e HUD notificado  [TESTE] FASE reject: 1 ok, 0 falhas
PASS preservação futuro_regiao
futuro_personagem blocked demo_world exit 0 [TESTE] OK      abertura demo_world Save mais novo que esta versão. Atualize o jogo. OPEN 1566 us {  } seq=4 [TESTE] FASE blocked: 1 ok, 0 falhas
futuro_personagem reject demo_world exit 0 [TESTE] OK      partida bloqueada e HUD notificado  [TESTE] FASE reject: 1 ok, 0 falhas
PASS preservação futuro_personagem
sem_candidato blocked demo_world exit 0 [TESTE] OK      abertura demo_world Nenhuma geração íntegra encontrada. Os arquivos foram preservados. OPEN 628 us {  } seq=-1 [TESTE] FASE blocked: 1 ok, 0 falhas
sem_candidato reject demo_world exit 0 [TESTE] OK      partida bloqueada e HUD notificado  [TESTE] FASE reject: 1 ok, 0 falhas
PASS preservação sem_candidato
anterior open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 3340 us { "index": "geração verificada 3", "save_game.json": "user://test_sandbox/save_game.bak", "world_save.json": "user://test_sandbox/world_save.bak" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS anterior 1 build obtido (0, 2) esperado (0, 2)
anterior open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 3915 us { "index": "geração verificada 3" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS anterior 2 build obtido (0, 2) esperado (0, 2)
anterior open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1434 us { "index": "geração verificada 3" } seq=3 [TESTE] FASE open: 1 ok, 0 falhas
PASS anterior 3 build obtido (0, 2) esperado (0, 2)
recuperacao recover demo_world exit -9 STOP recovery
recuperacao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 8621 us { "world_save.json": "user://test_sandbox/generations/e9362ca4053ba4718e184ff56188dfd0fd91db8e05d14f1322cd9ff2af37f413.data" } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS recuperacao 1 build obtido (1, 0) esperado (1, 0)
recuperacao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 2269 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS recuperacao 2 build obtido (1, 0) esperado (1, 0)
recuperacao open demo_world exit 0 [TESTE] OK      abertura demo_world  OPEN 1733 us {  } seq=4 [TESTE] FASE open: 1 ok, 0 falhas
PASS recuperacao 3 build obtido (1, 0) esperado (1, 0)
PASS integridade 0.10.5
```

</details>

<details>
<summary>Suíte original sem janela</summary>

```text
[TESTE] FASE fresh: 115 ok, 0 falhas
[TESTE] FASE restart: 16 ok, 0 falhas
[TESTE] FASE migrate071: 20 ok, 0 falhas
[TESTE] FASE migrate071b: 8 ok, 0 falhas
[TESTE] FASE migrate080: 24 ok, 0 falhas
[TESTE] FASE migrate080b: 12 ok, 0 falhas
[TESTE] FASE rooms_setup: 3 ok, 0 falhas
[TESTE] FASE rooms_check: 8 ok, 0 falhas
[TESTE] FASE map010: 84 ok, 0 falhas
[TESTE] FASE habitat: 20 ok, 0 falhas
[TESTE] FASE durability: 48 ok, 0 falhas
[TESTE] FASE durability_b: 6 ok, 0 falhas
[TESTE] FASE plane010: 18 ok, 0 falhas
[TESTE] FASE caves010: 58 ok, 0 falhas
[TESTE] FASE caves010_b: 4 ok, 0 falhas
[TESTE] FASE records: 8 ok, 0 falhas
[TESTE] FASE records_b: 7 ok, 0 falhas
[TESTE] FASE persist010: 21 ok, 0 falhas
[TESTE] FASE persist010_b: 13 ok, 0 falhas
[TESTE] FASE play010: 22 ok, 0 falhas
[TESTE] FASE restart: 16 ok, 0 falhas
[TESTE] FASE compat090: 6 ok, 0 falhas
[TESTE] FASE states0101: 46 ok, 0 falhas
[TESTE] FASE states0101_b: 7 ok, 0 falhas
[TESTE] FASE water0101: 44 ok, 0 falhas
[TESTE] FASE shore0101: 14 ok, 0 falhas
[TESTE] FASE swim0101: 80 ok, 0 falhas
[TESTE] FASE swim0101_b: 3 ok, 0 falhas
[TESTE] FASE compat0100: 15 ok, 0 falhas
[TESTE] FASE persist010_b: 13 ok, 0 falhas
[TESTE] FASE swimanim: 85 ok, 0 falhas
[TESTE] FASE compat0101: 7 ok, 0 falhas
[TESTE] FASE swim0101_b: 3 ok, 0 falhas
[TESTE] FASE atlas_optimization: 36 ok, 0 falhas
[TESTE] FASE atlas_optimization_g: 10 ok, 0 falhas
[TESTE] FASE persist010_b: 13 ok, 0 falhas
[TESTE] FASE persist0104: 27 ok, 0 falhas
[TESTE] FASE persist0104_b: 9 ok, 0 falhas
[TESTE] FASE recover0104_break: 2 ok, 0 falhas
[TESTE] FASE recover0104: 13 ok, 0 falhas
[TESTE] FASE recover0104_tmp_break: 1 ok, 0 falhas
[TESTE] FALHOU  troca interrompida: o mundo abriu pelo temporário completo (o mais novo)
[TESTE] FALHOU  troca interrompida: o personagem abriu pelo temporário completo
[TESTE] FASE recover0104_tmp: 7 ok, 2 falhas
[TESTE] FASE goback0104: 5 ok, 0 falhas
[TESTE] FASE savefail0104: 5 ok, 0 falhas
ERROR: Registro de estrutura inválido: bp_formato_999
[TESTE] FALHOU  formato: depois de trocar, remover e acrescentar, o texto acompanha (sem nada velho)
ERROR: Registro de estrutura inválido: bp_formato_998
[TESTE] FALHOU  formato: a cada gravação o arquivo anterior vira o .bak
[TESTE] FALHOU  inválidos: o registro bom da região abre e o inválido fica fora
[TESTE] FALHOU  inválidos: depois de gravar, as 2 estruturas inválidas continuam no arquivo, guardadas em ignored_structures
[TESTE] FALHOU  inválidos: o registro inválido da região continua no arquivo, guardado em ignored_nodes
[TESTE] FASE format0104: 8 ok, 5 falhas
ERROR: Registro de estrutura inválido: bp_mundo_a
[TESTE] FALHOU  10 mundos: o mundo B não recebe nada do A (0 estruturas; o arquivo do A é recusado com aviso)
ERROR: Registro de estrutura inválido: bp_mundo_b
[TESTE] FALHOU  10 mundos: os registros do B ficam na pasta do B
[TESTE] FALHOU  10 mundos: o A reabre com as estruturas dele (da cópia da gravação anterior), sem as do B
[TESTE] FASE worlds0104: 4 ok, 3 falhas
TOTAL DE FALHAS: 10
```

</details>

<details>
<summary>Repetição das fases da 0.10.4</summary>

```text
[TESTE] FASE persist0104: 27 ok, 0 falhas
[TESTE] FASE persist0104_b: 9 ok, 0 falhas
[TESTE] FASE recover0104: 13 ok, 0 falhas
[TESTE] FASE recover0104_break: 2 ok, 0 falhas
[TESTE] FALHOU  troca interrompida: o mundo abriu pelo temporário completo (o mais novo)
[TESTE] FALHOU  troca interrompida: o personagem abriu pelo temporário completo
[TESTE] FASE recover0104_tmp: 7 ok, 2 falhas
[TESTE] FASE recover0104_tmp_break: 1 ok, 0 falhas
[TESTE] FALHOU  formato: depois de trocar, remover e acrescentar, o texto acompanha (sem nada velho)
[TESTE] FALHOU  formato: a cada gravação o arquivo anterior vira o .bak
[TESTE] FALHOU  inválidos: o registro bom da região abre e o inválido fica fora
[TESTE] FALHOU  inválidos: depois de gravar, as 2 estruturas inválidas continuam no arquivo, guardadas em ignored_structures
[TESTE] FALHOU  inválidos: o registro inválido da região continua no arquivo, guardado em ignored_nodes
[TESTE] FASE format0104: 8 ok, 5 falhas
[TESTE] FASE goback0104: 5 ok, 0 falhas
[TESTE] FASE savefail0104: 5 ok, 0 falhas
[TESTE] FALHOU  10 mundos: o mundo B não recebe nada do A (0 estruturas; o arquivo do A é recusado com aviso)
[TESTE] FALHOU  10 mundos: os registros do B ficam na pasta do B
[TESTE] FALHOU  10 mundos: o A reabre com as estruturas dele (da cópia da gravação anterior), sem as do B
[TESTE] FASE worlds0104: 4 ok, 3 falhas
```

</details>

<details>
<summary>Cenários externos de auditoria e compatibilidade</summary>

```text
auditoria104backup/backup.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": true, "reason": "", "sid": "bp_1797586805_5456", "position": (7840, 19328), "refund": "" } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1 live=1 disk=1
[TESTE] FASE backup: 0 ok, 0 falhas
auditoria104backup/reopen.log
REOPEN 0 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1 fallback=user://test_sandbox/world_save.bak
[TESTE] FASE reopen: 0 ok, 0 falhas
auditoria104first/again.log
REOPEN id=overworld:t_239_609 hp=3 exhausted=false inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood x3
[TESTE] FASE again: 0 ok, 0 falhas
auditoria104first/first.log
BEFORE id=overworld:t_239_609 hp=3 inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1
AFTER hp=0 exhausted=true inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood x3
[TESTE] FASE first: 0 ok, 0 falhas
auditoria104player/player.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": true, "reason": "", "sid": "bp_1797586795_0298", "position": (7840, 19328), "refund": "" } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1 live=1 disk=1
[TESTE] FASE player: 0 ok, 0 falhas
auditoria104player/reopen.log
REOPEN 1 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 fallback=
[TESTE] FASE reopen: 0 ok, 0 falhas
auditoria104region/region.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 live=0 disk=1
[TESTE] FASE region: 0 ok, 0 falhas
auditoria104region/reopen.log
REOPEN 1 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 fallback=
[TESTE] FASE reopen: 0 ok, 0 falhas
auditoria104regions/regions.log
WRONG REGION { "id": { "hp": 99 } }
MISSING FIELD backup_has_probe=true recovered=false notice=
[TESTE] FASE regions: 0 ok, 0 falhas
rpg105backup/backup.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": true, "reason": "", "sid": "bp_1797587177_4752", "position": (7840, 19328), "refund": "" } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1 live=1 disk=1
[TESTE] FASE backup: 0 ok, 0 falhas
rpg105backup/reopen.log
REOPEN 1 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1 fallback=user://test_sandbox/generations/f3ec326d92ceab24a63bae0dd47fb0b4bb121bc9375920b8f689b88fea499dcd.data
[TESTE] FASE reopen: 0 ok, 0 falhas
rpg105player/player.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 live=0 disk=0
[TESTE] FASE player: 0 ok, 0 falhas
rpg105player/reopen.log
REOPEN 0 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 fallback=
[TESTE] FASE reopen: 0 ok, 0 falhas
rpg105region/region.log
BEFORE basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 cost={ "wood_plank": 2 }
AFTER { "ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto." } inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 live=0 disk=0
[TESTE] FASE region: 0 ok, 0 falhas
rpg105region/reopen.log
REOPEN 0 basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1, wood_plank x2 fallback=
[TESTE] FASE reopen: 0 ok, 0 falhas
rpg105regions/regions.log
WRONG REGION {  }
collect/again.log
REOPEN id=overworld:t_239_609 hp=3 exhausted=false inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1
[TESTE] FASE again: 0 ok, 0 falhas
collect/first.log
BEFORE id=overworld:t_239_609 hp=3 inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1
AFTER hp=1 exhausted=false inventory=basic_axe x1, basic_pickaxe x1, padded_tunic x1, simple_sword x1
[TESTE] FASE first: 0 ok, 0 falhas
houseFixed/house.log
ROUND 1 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 1
ROUND 2 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 2
ROUND 3 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 3
ROUND 4 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 4
ROUND 5 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 5
ROUND 6 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 6
ROUND 7 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 7
ROUND 8 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 8
ROUND 9 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 9
ROUND 10 unloaded/loaded=[true, true] matches=30 same_instances=30 total=600
[TESTE] OK      ciclo 10
[TESTE] FASE house: 10 ok, 0 falhas
history103/again.log
[TESTE] OK      entrada cave_small
[TESTE] OK      mesma pedra cave_small [{ "hp": 1, "id": "cave_small:r_816_28", "x": 26128, "y": 924 }, ["cave_small/r_25_0.json"]]
[TESTE] OK      saida cave_small
[TESTE] OK      entrada cave_medium
[TESTE] OK      mesma pedra cave_medium [{ "hp": 2, "id": "cave_medium:r_928_38", "x": 29712, "y": 1244 }, ["cave_medium/r_29_1.json"]]
[TESTE] OK      saida cave_medium
[TESTE] OK      entrada cave_large
[TESTE] OK      mesma pedra cave_large [{ "hp": 1, "id": "cave_large:r_1038_58", "x": 33232, "y": 1884 }, ["cave_large/r_32_1.json"]]
[TESTE] OK      saida cave_large
[TESTE] FASE again: 9 ok, 0 falhas
history103/first.log
[TESTE] OK      entrada cave_small
[TESTE] OK      dano cave_small { "id": "cave_small:r_816_28", "hp": 1, "x": 26128, "y": 924 }
[TESTE] OK      saida cave_small
[TESTE] OK      entrada cave_medium
[TESTE] OK      dano cave_medium { "id": "cave_medium:r_928_38", "hp": 2, "x": 29712, "y": 1244 }
[TESTE] OK      saida cave_medium
[TESTE] OK      entrada cave_large
[TESTE] OK      dano cave_large { "id": "cave_large:r_1038_58", "hp": 1, "x": 33232, "y": 1884 }
[TESTE] OK      saida cave_large
[TESTE] FASE first: 9 ok, 0 falhas
history104/again.log
[TESTE] OK      entrada cave_small
[TESTE] OK      mesma pedra cave_small [{ "hp": 1, "id": "cave_small:r_816_28", "x": 26128, "y": 924 }, ["cave_small/r_25_0.json"]]
[TESTE] OK      saida cave_small
[TESTE] OK      entrada cave_medium
[TESTE] OK      mesma pedra cave_medium [{ "hp": 2, "id": "cave_medium:r_928_38", "x": 29712, "y": 1244 }, ["cave_medium/r_29_1.json"]]
[TESTE] OK      saida cave_medium
[TESTE] OK      entrada cave_large
[TESTE] OK      mesma pedra cave_large [{ "hp": 1, "id": "cave_large:r_1038_58", "x": 33232, "y": 1884 }, ["cave_large/r_32_1.json"]]
[TESTE] OK      saida cave_large
[TESTE] FASE again: 9 ok, 0 falhas
history104/first.log
[TESTE] OK      entrada cave_small
[TESTE] OK      dano cave_small { "id": "cave_small:r_816_28", "hp": 1, "x": 26128, "y": 924 }
[TESTE] OK      saida cave_small
[TESTE] OK      entrada cave_medium
[TESTE] OK      dano cave_medium { "id": "cave_medium:r_928_38", "hp": 2, "x": 29712, "y": 1244 }
[TESTE] OK      saida cave_medium
[TESTE] OK      entrada cave_large
[TESTE] OK      dano cave_large { "id": "cave_large:r_1038_58", "hp": 1, "x": 33232, "y": 1884 }
[TESTE] OK      saida cave_large
[TESTE] FASE first: 9 ok, 0 falhas
old103/105.log
[TESTE] OK      600 IDs, tipo, estado, celula e rotacao em 105 600
[TESTE] OK      gravar em 105
[TESTE] FASE 105: 2 ok, 0 falhas
old104/103.log
[TESTE] OK      600 IDs, tipo, estado, celula e rotacao em 103 600
[TESTE] OK      marcador 104 apareceu em 103
[TESTE] FASE 103: 2 ok, 0 falhas
old104/104.log
[TESTE] OK      600 IDs, tipo, estado, celula e rotacao em 104 600
[TESTE] OK      gravar em 104
[TESTE] FASE 104: 2 ok, 0 falhas
old104/105.log
[TESTE] OK      600 IDs, tipo, estado, celula e rotacao em 105 600
[TESTE] OK      marcador 104 apareceu em 103
[TESTE] FASE 105: 2 ok, 0 falhas
```

</details>

<details>
<summary>Verificações gráficas</summary>

```text
[INFO] empates numéricos em andando direita tunica + espada: 6 posições, 0 com diferença (0 pixels)
[INFO] empates numéricos em nadando lago azul tunica: 10 posições, 1 com diferença (804 pixels)
[INFO] empates numéricos em saindo lago azul tunica: 6 posições, 1 com diferença (1329 pixels)
[INFO] empates numéricos (registro, não é critério; ver docs/0103_RELATORIO_OTIMIZACAO.md): 22 posições forçadas no empate, 2 com diferença (2133 pixels)
[TESTE] FASE atlas_optimization_f: 34 ok, 0 falhas
[Shader] character_base_swim_4dir_176x152.png           quadro (0, 0) agua               atlas player01_body_water_atlas_0.png [P: (100.0125, 1247.99), S: (48, 68)] 255: 736 254: 569 253:105  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (3, 2) agua               atlas player01_body_water_atlas_0.png [P: (0.012451, 1481.99), S: (112, 42)] 255:1044 254: 950 253:196  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (7, 3) agua               atlas player01_body_water_atlas_0.png [P: (0.012451, 1429.99), S: (112, 48)] 255: 954 254:1101 253:205  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (0, 0) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (100.0125, 1247.99), S: (48, 68)] 255: 736 254: 569 253:105  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (3, 2) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (0.012451, 1481.99), S: (112, 42)] 255:1044 254: 950 253:196  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (7, 3) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (0.012451, 1429.99), S: (112, 48)] 255: 954 254:1101 253:205  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (0, 0) terra              atlas player01_body_water_atlas_0.png [P: (100.0125, 1247.99), S: (48, 68)] 255: 736 254: 569 253:105  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (3, 2) terra              atlas player01_body_water_atlas_0.png [P: (0.012451, 1481.99), S: (112, 42)] 255:1044 254: 950 253:196  diferenças 0
[Shader] character_base_swim_4dir_176x152.png           quadro (7, 3) terra              atlas player01_body_water_atlas_0.png [P: (0.012451, 1429.99), S: (112, 48)] 255: 954 254:1101 253:205  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (0, 0) agua               atlas player01_body_water_atlas_0.png [P: (84.01245, 341.9905), S: (80, 102)] 255: 707 254:1657 253: 91  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (3, 2) agua               atlas player01_body_water_atlas_0.png [P: (394.0125, 453.9905), S: (46, 102)] 255: 536 254:1321 253: 55  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (7, 3) agua               atlas player01_body_water_atlas_0.png [P: (350.0125, 341.9905), S: (44, 104)] 255: 587 254:1281 253: 45  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (0, 0) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (84.01245, 341.9905), S: (80, 102)] 255: 707 254:1657 253: 91  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (3, 2) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (394.0125, 453.9905), S: (46, 102)] 255: 536 254:1321 253: 55  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (7, 3) agua_modulate_0.5  atlas player01_body_water_atlas_0.png [P: (350.0125, 341.9905), S: (44, 104)] 255: 587 254:1281 253: 45  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (0, 0) terra              atlas player01_body_water_atlas_0.png [P: (84.01245, 341.9905), S: (80, 102)] 255: 707 254:1657 253: 91  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (3, 2) terra              atlas player01_body_water_atlas_0.png [P: (394.0125, 453.9905), S: (46, 102)] 255: 536 254:1321 253: 55  diferenças 0
[Shader] character_base_swim_idle_4dir_176x152.png      quadro (7, 3) terra              atlas player01_body_water_atlas_0.png [P: (350.0125, 341.9905), S: (44, 104)] 255: 587 254:1281 253: 45  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (0, 0) agua               atlas player01_armor_atlas_0.png [P: (656.0073, 963.9949), S: (40, 38)] 255: 514 254: 180 253: 64  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (3, 2) agua               atlas player01_armor_atlas_0.png [P: (52.00732, 1093.995), S: (50, 30)] 255: 560 254: 232 253: 71  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (7, 3) agua               atlas player01_armor_atlas_0.png [P: (354.0073, 1087.995), S: (52, 30)] 255: 561 254: 252 253: 55  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (0, 0) agua_modulate_0.5  atlas player01_armor_atlas_0.png [P: (656.0073, 963.9949), S: (40, 38)] 255: 514 254: 180 253: 64  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (3, 2) agua_modulate_0.5  atlas player01_armor_atlas_0.png [P: (52.00732, 1093.995), S: (50, 30)] 255: 560 254: 232 253: 71  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (7, 3) agua_modulate_0.5  atlas player01_armor_atlas_0.png [P: (354.0073, 1087.995), S: (52, 30)] 255: 561 254: 252 253: 55  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (0, 0) terra              atlas player01_armor_atlas_0.png [P: (656.0073, 963.9949), S: (40, 38)] 255: 514 254: 180 253: 64  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (3, 2) terra              atlas player01_armor_atlas_0.png [P: (52.00732, 1093.995), S: (50, 30)] 255: 560 254: 232 253: 71  diferenças 0
[Shader] character_armor_swim_4dir_176x152.png          quadro (7, 3) terra              atlas player01_armor_atlas_0.png [P: (354.0073, 1087.995), S: (52, 30)] 255: 561 254: 252 253: 55  diferenças 0
[Shader] TUDO CERTO
```

</details>

<details>
<summary>Medições individuais</summary>

```json
{
  "bench104-200A": {
    "active_globals": 0,
    "chunks_loaded": 9,
    "drop_under_buildings_ms": 2.82504,
    "globals": 6004,
    "master_bytes": 1977898,
    "master_bytes_open": 1977898,
    "master_save_cold_ms": 184.929,
    "master_save_first_ms": 262.35,
    "master_save_max_ms": 262.35,
    "master_save_ms": 45.1456,
    "master_save_rest_ms": 21.0117777777778,
    "nodes": 20139,
    "objects": 28940,
    "open_ms": 2696.876,
    "piece_at_ms": 10.09486,
    "pieces": 6000,
    "player_save_ms": 0.8295,
    "refresh_globals_ms": 12.1005333333333,
    "rss_before_mb": 125.89056,
    "rss_mb": 332.988416,
    "save_bak_bytes": 1978421,
    "save_json_bytes": 1978421,
    "static_after_saves_mb": 263.625484,
    "static_cache_freed_mb": 258.87008,
    "static_mb": 249.891012,
    "structure_text_mb": 4.755404,
    "generation_bytes": 0
  },
  "bench104-200B": {
    "active_globals": 0,
    "chunks_loaded": 9,
    "drop_under_buildings_ms": 2.44784,
    "globals": 6004,
    "master_bytes": 1977898,
    "master_bytes_open": 1977898,
    "master_save_cold_ms": 192.611,
    "master_save_first_ms": 243.021,
    "master_save_max_ms": 243.021,
    "master_save_ms": 40.0901,
    "master_save_rest_ms": 17.5422222222222,
    "nodes": 20139,
    "objects": 28940,
    "open_ms": 2930.32,
    "piece_at_ms": 9.82014500000001,
    "pieces": 6000,
    "player_save_ms": 0.6064,
    "refresh_globals_ms": 12.6837,
    "rss_before_mb": 125.812736,
    "rss_mb": 332.967936,
    "save_bak_bytes": 1978421,
    "save_json_bytes": 1978421,
    "static_after_saves_mb": 263.625484,
    "static_cache_freed_mb": 258.87008,
    "static_mb": 249.891012,
    "structure_text_mb": 4.755404,
    "generation_bytes": 0
  },
  "bench104-20A": {
    "active_globals": 0,
    "chunks_loaded": 9,
    "drop_under_buildings_ms": 0.58416,
    "globals": 604,
    "master_bytes": 196648,
    "master_bytes_open": 196648,
    "master_save_cold_ms": 18.151,
    "master_save_first_ms": 37.322,
    "master_save_max_ms": 37.322,
    "master_save_ms": 5.899,
    "master_save_rest_ms": 2.40755555555556,
    "nodes": 3579,
    "objects": 10220,
    "open_ms": 2113.486,
    "piece_at_ms": 1.396435,
    "pieces": 600,
    "player_save_ms": 1.1355,
    "refresh_globals_ms": 1.2136,
    "rss_before_mb": 125.616128,
    "rss_mb": 219.000832,
    "save_bak_bytes": 197171,
    "save_json_bytes": 197171,
    "static_after_saves_mb": 161.04762,
    "static_cache_freed_mb": 160.568368,
    "static_mb": 159.675212,
    "structure_text_mb": 0.479252000000002,
    "generation_bytes": 0
  },
  "bench104-20B": {
    "active_globals": 0,
    "chunks_loaded": 9,
    "drop_under_buildings_ms": 0.19696,
    "globals": 604,
    "master_bytes": 196648,
    "master_bytes_open": 196648,
    "master_save_cold_ms": 17.012,
    "master_save_first_ms": 17.992,
    "master_save_max_ms": 17.992,
    "master_save_ms": 3.2137,
    "master_save_rest_ms": 1.57166666666667,
    "nodes": 3579,
    "objects": 10220,
    "open_ms": 1375.493,
    "piece_at_ms": 0.84203,
    "pieces": 600,
    "player_save_ms": 0.4883,
    "refresh_globals_ms": 1.1118,
    "rss_before_mb": 125.812736,
    "rss_mb": 219.922432,
    "save_bak_bytes": 197171,
    "save_json_bytes": 197171,
    "static_after_saves_mb": 161.04762,
    "static_cache_freed_mb": 160.568368,
    "static_mb": 159.675212,
    "structure_text_mb": 0.479252000000002,
    "generation_bytes": 0
  },
  "bench105-200A": {
    "active_globals": 0,
    "adopt_ms": 388.451,
    "chunks_loaded": 9,
    "commit_ms": [
      55.599,
      52.93,
      39.917,
      32.36,
      32.6,
      34.207,
      32.95,
      32.539,
      30.843,
      32.537
    ],
    "drop_under_buildings_ms": 2.8166,
    "globals": 6004,
    "master_bytes": 1977898,
    "master_bytes_open": 1977898,
    "master_save_cold_ms": 333.409,
    "master_save_first_ms": 385.009,
    "master_save_max_ms": 385.009,
    "master_save_ms": 82.6137,
    "master_save_rest_ms": 49.0142222222222,
    "nodes": 20139,
    "objects": 28943,
    "open_ms": 2733.753,
    "piece_at_ms": 10.423675,
    "pieces": 6000,
    "player_save_ms": 1.8016,
    "refresh_globals_ms": 12.5805666666667,
    "rss_before_mb": 125.980672,
    "rss_mb": 332.926976,
    "save_bak_bytes": 1978421,
    "save_json_bytes": 1978421,
    "static_after_saves_mb": 263.791588,
    "static_cache_freed_mb": 259.036472,
    "static_mb": 250.05638,
    "structure_text_mb": 4.75511599999999,
    "generation_bytes": 1979233,
    "repair_ms": 266.816,
    "verify_ms": 266.85
  },
  "bench105-200B": {
    "active_globals": 0,
    "adopt_ms": 371.139,
    "chunks_loaded": 9,
    "commit_ms": [
      50.725,
      42.687,
      28.826,
      43.325,
      37.913,
      31.58,
      55.383,
      41.715,
      34.155,
      32.753
    ],
    "drop_under_buildings_ms": 2.47964,
    "globals": 6004,
    "master_bytes": 1977898,
    "master_bytes_open": 1977898,
    "master_save_cold_ms": 299.599,
    "master_save_first_ms": 352.653,
    "master_save_max_ms": 352.653,
    "master_save_ms": 81.213,
    "master_save_rest_ms": 51.053,
    "nodes": 20139,
    "objects": 28943,
    "open_ms": 3085.01,
    "piece_at_ms": 9.68569,
    "pieces": 6000,
    "player_save_ms": 1.3263,
    "refresh_globals_ms": 11.9511,
    "rss_before_mb": 125.902848,
    "rss_mb": 332.824576,
    "save_bak_bytes": 1978421,
    "save_json_bytes": 1978421,
    "static_after_saves_mb": 263.791588,
    "static_cache_freed_mb": 259.036472,
    "static_mb": 250.05638,
    "structure_text_mb": 4.75511599999999,
    "generation_bytes": 1979233,
    "repair_ms": 314.275,
    "verify_ms": 277.313
  },
  "bench105-20A": {
    "active_globals": 0,
    "adopt_ms": 37.725,
    "chunks_loaded": 9,
    "commit_ms": [
      7.754,
      6.197,
      4.744,
      6.241,
      4.856,
      5.927,
      4.612,
      4.14,
      3.97,
      4.897
    ],
    "drop_under_buildings_ms": 0.22636,
    "globals": 604,
    "master_bytes": 196648,
    "master_bytes_open": 196648,
    "master_save_cold_ms": 33.505,
    "master_save_first_ms": 39.933,
    "master_save_max_ms": 39.933,
    "master_save_ms": 9.8036,
    "master_save_rest_ms": 6.45588888888889,
    "nodes": 3579,
    "objects": 10223,
    "open_ms": 1457.454,
    "piece_at_ms": 0.89648,
    "pieces": 600,
    "player_save_ms": 2.0208,
    "refresh_globals_ms": 1.1192,
    "rss_before_mb": 125.960192,
    "rss_mb": 219.89376,
    "save_bak_bytes": 197171,
    "save_json_bytes": 197171,
    "static_after_saves_mb": 161.213724,
    "static_cache_freed_mb": 160.73476,
    "static_mb": 159.84058,
    "structure_text_mb": 0.478964000000019,
    "generation_bytes": 197983,
    "repair_ms": 27.354,
    "verify_ms": 28.141
  },
  "bench105-20B": {
    "active_globals": 0,
    "adopt_ms": 37.381,
    "chunks_loaded": 9,
    "commit_ms": [
      5.357,
      5.861,
      5.46,
      6.648,
      5.872,
      4.212,
      4.143,
      4.937,
      4.562,
      4.335
    ],
    "drop_under_buildings_ms": 0.22416,
    "globals": 604,
    "master_bytes": 196648,
    "master_bytes_open": 196648,
    "master_save_cold_ms": 30.513,
    "master_save_first_ms": 41.31,
    "master_save_max_ms": 41.31,
    "master_save_ms": 9.9742,
    "master_save_rest_ms": 6.49244444444444,
    "nodes": 3579,
    "objects": 10223,
    "open_ms": 1379.38,
    "piece_at_ms": 0.88148,
    "pieces": 600,
    "player_save_ms": 1.838,
    "refresh_globals_ms": 1.23976666666667,
    "rss_before_mb": 126.107648,
    "rss_mb": 219.901952,
    "save_bak_bytes": 197171,
    "save_json_bytes": 197171,
    "static_after_saves_mb": 161.213724,
    "static_cache_freed_mb": 160.73476,
    "static_mb": 159.84058,
    "structure_text_mb": 0.478964000000019,
    "generation_bytes": 197983,
    "repair_ms": 23.93,
    "verify_ms": 29.749
  }
}
```

</details>
