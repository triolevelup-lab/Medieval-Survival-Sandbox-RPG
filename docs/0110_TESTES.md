# Testes da 0.11.0 — Vida Selvagem, Monstros e Montarias

## Clone do GitHub

Clone de superfície da branch em bd67c39, avanço direto para `c8210093ca4a413eac5f78d11824f67e5795b635` antes da primeira importação. Godot 4.3.stable.official.77dcf97d8, Linux x86_64, diretórios XDG exclusivos, sem saves do proprietário. O primeiro import exibiu sete erros relativos a pixel_font.fnt e pixel_theme.tres, já registrados antes da fauna. O segundo import terminou sem erro e a abertura de 160 quadros passou. A importação modificou localmente pixel_font.png.import, que não foi incluído na entrega.

| Bateria no clone | Aprovadas | Falhas |
|---|---:|---:|
| Oficial, 60 fases com verificações, incluindo atlas e natação | 1.173 | 0 |
| Fauna, receitas, danos, captura, montaria e reabertura | 208 | 0 |
| Toques simulados em 1280 × 720, 1920 × 1080 e 2400 × 1080 | 341 | 0 |
| Recuperação, guias, cache, bancadas e curral | 317 | 0 |
| Casa ampliada, cercado e viagens em cinco processos | 272 | 0 |
| Confirmações após 18 encerramentos forçados da fauna | 44 | 0 |
| Cenas da galeria | 50 | 0 |
| Regras de ecologia e persistência das vagas | 39 | 0 |
| Nove cenários de uma hora simulada | 202 | 0 |
| **Subtotal dessas baterias** | **2.646** | **0** |

Não somamos novamente as repetições. A integridade da 0.10.5 também terminou com PASS no clone. Na execução registrada em a732614 a mesma bateria usou 202 processos e 23 encerramentos intencionais. Cache regional, construções e mapas passaram em a732614 com 206, 341 e 157 verificações, respectivamente. A revisão A2 do vídeo passou em 96 verificações, as capturas adicionais do curral e do tronco em 79 e o fluxo da equipe de arte em 7. A execução de segurança com interrupções da fauna cobre criatura única, âncora, captura, soltura, morte, confiança, arreios, montagem e deslocamento. Não simulamos qualquer tipo de defeito físico de armazenamento.

## Falhas encontradas durante o desenvolvimento

- A primeira prova de migração da fauna tentou usar uma célula bloqueada pelo avião. A fase agora exige a rejeição da célula, depois usa uma posição válida no mesmo chunk e confere a posição na reabertura. As verificações históricas não tiveram tolerâncias ampliadas.
- A física na borda de um portão bloqueou uma passagem válida. A margem foi corrigida e a prova repete a colisão fechada, a passagem aberta e a recusa de fechamento sobre um animal.
- Uma prova da guia pedia movimento tangencial enquanto esperava parada radial. O ensaio passou a testar as duas direções separadamente. No clone, o máximo registrado foi 128,000564575195 e o erro 0,0005645751953125 px, com zero violações.
- A primeira gravação da sequência completa teve três falhas. O roteiro criava o Ancestral sob identificador genérico e o validador recusava as transações. A correção usou o ID reservado, sem enfraquecer a validação. A versão A1 passou em 95 verificações, mas a revisão visual devolveu a elevação da presa. A2 tem uma verificação adicional.
- O atlas do lago azul tem divergência gráfica intermitente documentada na pendência 8. O ensaio final de comparação passou em 34 verificações e o shader informou TUDO CERTO. A natação não foi alterada.

## Evidências e reprodução

A [galeria dos 90 modelos](0110_PRANCHAS.md) foi empacotada a partir da Oficina. A cópia local das capturas da Godot, do vídeo e dos relatórios brutos desta rodada ficou fora do GitHub após a desconexão da máquina. Os testes abaixo produzem novas capturas e arquivos de medição. Os dados históricos no diretório `0110_dados` pertencem à primeira etapa.

## Repetir em uma pasta nova

Usar Linux, Python 3, Godot 4.3 e Xvfb. Os executores recusam um diretório de resultados já usado. Para comparar desempenho, rodar isoladamente, com o mesmo roteiro nas duas revisões. A bateria de uma hora acelerada usa 10 Hz. O ensaio de sessão integrada dispensa o passo fixo.

```bash
export GODOT=/caminho/para/Godot_v4.3-stable_linux.x86_64
out=$(mktemp -d)
export XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" XDG_CACHE_HOME="$out/cache"
"$GODOT" --headless --import -- --test-saves
"$GODOT" --headless --import -- --test-saves
"$GODOT" --headless --quit-after 160 -- --test-saves
bash tests/run_world_tests.sh
python3 tests/run_integrity_0105.py
python3 tests/run_streaming_0106.py "$out/regioes" --suite
python3 tests/run_building_stream.py "$out/construcoes"
python3 tests/run_maps_0108.py "$out/mapas"
python3 tests/run_wildlife.py "$out/fauna"
python3 tests/run_wildlife.py "$out/casa" --journey
python3 tests/run_wildlife.py "$out/falhas" --shutdown
python3 tests/run_wildlife.py "$out/curral" --extended
python3 tests/run_ecology.py "$out/regras" --contracts
python3 tests/run_ecology.py "$out/eco" --minutes 60 --hz 10
python3 tests/run_wildlife.py "$out/medicoes" --perf 3
xvfb-run -a -s "-screen 0 2400x1080x24" python3 tests/run_wildlife.py "$out/toque" --mobile
xvfb-run -a -s "-screen 0 1280x720x24" python3 tests/run_wildlife.py "$out/galeria" --gallery
xvfb-run -a -s "-screen 0 1280x720x24" python3 tests/run_wildlife.py "$out/cinema" --stage
ffmpeg -framerate 24 -i "$out/cinema/f%04d.png" -an -c:v libx264 -crf 14 -pix_fmt yuv420p -preset veryfast -threads 1 -movflags +faststart "$out/Fauna-na-Godot.mp4"
export FAUNA_OUT="$out/vistas"
mkdir "$FAUNA_OUT"
XDG_DATA_HOME="$out/visitas" xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/wildlife_views.gd -- --test-saves --phase=views
XDG_DATA_HOME="$out/sessao" "$GODOT" --headless --path . --script res://tests/wildlife_session.gd -- --test-saves --phase=session --fixture=10
python3 -B tests/test_revisao_fauna.py
python3 tools/oficina_export/fauna/auditar_ciclos.py --json "$out/ciclos.json" --folhas "$out/provas"
```

## Teste manual Android

Não foi gerado APK. Não havia conjunto de exportação Android utilizável, template de depuração, adb e aparelho conectado nesta sessão. Não alteramos o identificador ou a assinatura. Não desinstale o jogo para testar. Guarde a pasta inteira da partida em lugar seguro antes de qualquer troca e use uma partida separada.

1. Colete fibras, fabrique uma corda e um porrete pelo livro de receitas. Construa um cercado com portão e deixe uma árvore dentro.
2. Capture um cavalo adulto. Observe a corda na mão, caminhe até o limite e contorne um tronco. Toque no poste do mesmo lado e use PRENDER AQUI. Repita numa árvore. Confira a contagem na bolsa.
3. Depois que ele acordar, use ACALMAR três vezes. Desamarre, selecione o cavalo, toque MONTAR, teste diagonais e galope contra cercas. Desmonte em local livre. Repita com sela e rédeas. Confira a recuperação ao fechar e abrir montado.
4. Conduza uma ovelha pelo portão e tente fechá-lo sobre ela. Deixe a passagem livre, feche o portão e solte-a. Amarre o cavalo novamente. Danifique uma árvore e uma pedra e verifique o inventário.
5. Viaje às três cavernas, volte e confira animais, cordas, portão e bancadas. Feche e abra outra vez. Se surgir o aviso de partida protegida, preserve a pasta e interrompa o teste. Registre modelo do aparelho, versão do Android e qualquer travamento ou toque perdido.

---

## Histórico da primeira entrega

## Ambiente e revisões

Base `87aaee113e02562bf2ff704a4c7809c7dcb55299`, branch completa `claude/exciting-gates-7vdupq`, jogo 0.10.8. Trabalho separado em `codex/wildlife-ecosystem-0.11.0`. Linux x86_64, AMD EPYC 9V45, 2 núcleos disponíveis, 8 GiB, Godot 4.3.stable.official.77dcf97d8. Renderização GL Compatibility, Xvfb e Mesa por software nas capturas. Todos os testes usam pastas isoladas. O diretório normal do proprietário não participa.

O clone baixado do GitHub em `3432b0015d576e77c47373628192b992aa2b2175` recebeu os avanços diretos das revisões de testes abaixo. O código executado pelo jogo não mudou entre esses pontos. Primeira importação com sete mensagens de erro da dependência conhecida pixel_font.fnt → pixel_theme.tres. Segunda sem erro. O ZIP enxuto do jogo, extraído sem cache a partir de `08b04ed`, reproduziu esse comportamento e rodou 150 quadros sem erro depois da segunda importação. Não versionamos a reescrita de pixel_font.png.import feita pelo editor.

| Bateria | Revisão | Resultado |
|---|---|---|
| Mundo, atlas e natação | ba6ffaf9e5c897816b2322b55fd4dc63890f7cd1 | 1.173 verificações em 60 fases, zero falha. Inclui swimanim 85, compat0101 7, atlas 39, G 10 e F 34. Shader aprovado. |
| Integridade da 0.10.5 | ba6ffaf | PASS, 202 processos, 23 interrupções forçadas |
| Regiões | ba6ffaf | 206/206 |
| Construções | ba6ffaf | 341/341, 7 interrupções forçadas |
| Mapas e viagens | ba6ffaf | 157/157 pela bateria normal, sem repetir o comparativo entre versões com --base |
| Fauna | 70e51268ed6299a56d977f397e985bf78d3a3596 | 205/205. Catálogo, consumo manual e pelo livro, caça, captura, confiança, montaria, equipamento, migração espacial, árvores, cavernas, gigante, família e reabertura de curral. |
| Casa e cercado juntos | 70e5126 | 272/272 em cinco processos. São 27 + 10 + 21 + 119 + 95. |
| Interrupção e reabertura da fauna | 70e5126 | 18 processos interrompidos por SIGKILL e 18 reaberturas, 44 verificações aprovadas após reabrir |
| Cenas de teste renderizadas | 567c797 | 50 verificações funcionais em três fases. 14 PNG de 1280 × 720. Sem avaliação automatizada da qualidade artística. |
| Painel isolado da Oficina | 70e5126 | Chromium, 390 × 790. Seleção de 54 espécies, movimento e direção, marcadores, quatro downloads, importação e volta à página de teste. O HTML humano não estava disponível. |
| Lote de produção | 70e5126 | Nova geração de 90 recursos e 430 páginas, itens, camadas, manifesto e bestiário. Arquivos gerados comparados byte a byte com os da entrega. |

A suíte antiga inclui casos intencionais de corrupção, esquema inválido, arquivos futuros e bloqueio da partida. As mensagens de erro desses caminhos continuam nos logs. Não somar processos, sinais, comparações e verificações entre baterias. Os arquivos de evidência são fornecidos à parte, sem saves.

## Cobertura integrada

- **Casa e curral.** A partida de persist0104 ganha a segunda bancada e cercas reais. São 48 estruturas no total. As posições e os moradores são preparados pela ferramenta de teste. Uma ovelha é amarrada à cerca, outra fica solta, há uma vaca e um cavalo com confiança previamente preenchida. O teste monta e desmonta, verifica o descarregamento por referência fraca, usa os 15 destinos da 0.10.6 e os 13 pontos da 0.10.8 e viaja pelas três passagens. O percurso usa deslocamentos programados, sem exigir milhares de passos manuais. O retorno e outro processo conferem identidades, posição dentro da cerca, estados, porta e janela abertas e fechadas, marteladas, itens, recursos e colisões. A ovelha recebe uma direção controlada para testar o portão fechado e depois aberto. Conquistar confiança passo a passo e abrir o jogo montado são cenários separados.
- **Transações.** Para cada uma de nove operações, parar após publicar um arquivo antes da confirmação e depois do índice confirmado. Testar vínculo e custo de corda, soltura, morte do coelho e do gigante com carne e XP, demolição do poste com devolução posterior, confiança, sela, montaria e mudança de chunk. O ensaio confirma estado anterior ou posterior em novo processo. Não mede perda de energia no armazenamento físico.
- **Compatibilidade.** No clone em ba6ffaf, cópias dos saves de teste anteriores de 0.10.3 a 0.10.7 e um save criado nessa rodada com 754ddd2. Na 0.10.3, rooms_check 8/8. Na 0.10.4 até a 0.10.8, persist0104_b 9/9 em cada uma. A 0.10.8 passou por persist0104 27/27 antes da reabertura. As cópias anteriores são fixtures locais das validações passadas. Não se afirma que todo save possível foi testado.
- **Arte.** As capturas usam a Godot e posições preparadas para repetição, incluindo potro, coelho, cavalo, ovelha, cercado, predador, neve, caverna, corda, equipamento, inventário e Ancestral. O teste do gigante coloca a presa ao alcance e ativa o movimento para conferir contato, cancelamento e consumo. Essas verificações não medem a probabilidade de todos os encontros espontâneos. As poses de cada espécie em cada situação não foram avaliadas por uma pessoa.

## Falhas e mudanças de contrato

1. Em 30c9098, 1.169 aprovações e uma falha em atlas_optimization_f na saída do lago azul com túnica. Foram 52 pixels em quatro posições, padrão intermitente da pendência 8. O resultado posterior 34/34 não encerra a pendência.
2. Em 3432b00, 1.168 aprovações e duas falhas. O teste antigo exigia exatamente os oito arquivos de animação anteriores e o de natação só reconhecia as 32 folhas terrestres originais. O jogo agora tem mais duas armas. Após comunicar ao responsável, o commit isolado ba6ffaf passou a exigir os oito arquivos e os dois novos, conferindo fontes, hashes e mapeamento de 84 quadros por arma. A inspeção de marcas de água passou a abranger as 34 folhas terrestres. As 41 fontes históricas e os 1.012 quadros anteriores continuam cobertos. Nenhum limite de tempo, pixel, natação ou shader mudou.
3. Na escrita da viagem integrada, a primeira execução parou na inferência de tipo de weakref. Foi corrigida para WeakRef explícito antes da execução completa. Ela não entrou na contagem de aprovações.
4. Abertura e RAM pioraram frente à 0.10.8. Ver [medições](0110_MEDICOES.md). Faltam sessões longas em tempo real, fronteiras de alta densidade com muitos predadores e avaliação de bateria e memória no Android. O teste de família adianta os relógios para verificar nascimento e maturidade.

## Repetir em Linux

Em um clone recém-baixado, faça uma pasta por rodada. Não use root para o teste de permissões. Use um usuário comum, sem outra Godot no mesmo XDG. A seção 8 de [AGENTS.md](../AGENTS.md) detalha os requisitos e o caso setpriv. Os scripts recebem diretórios novos e interrompem em erro.

```bash
export GODOT=/caminho/para/Godot_v4.3-stable_linux.x86_64
T=$(mktemp -d)
export XDG_DATA_HOME="$T/data" XDG_CACHE_HOME="$T/cache" XDG_CONFIG_HOME="$T/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
"$GODOT" --headless --import -- --test-saves
"$GODOT" --headless --import -- --test-saves
xvfb-run -a -s "-screen 0 1280x720x24" bash tests/run_world_tests.sh
python3 tests/run_integrity_0105.py
python3 tests/run_streaming_0106.py "$T/regioes" --suite
python3 tests/run_building_stream.py "$T/construcoes"
python3 tests/run_maps_0108.py "$T/mapas"
python3 tests/run_wildlife.py "$T/fauna"
python3 tests/run_wildlife.py "$T/fazenda" --journey
python3 tests/run_wildlife.py "$T/falhas" --shutdown
xvfb-run -a -s "-screen 0 1280x720x24" python3 tests/run_wildlife.py "$T/fotos" --gallery
python3 tests/run_wildlife.py "$T/medidas" --perf 3
```

Para cada partida inicial do comparativo, em um novo XDG isolado e na raiz de cada revisão já importada, usar `"$GODOT" --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_measure --out="$T/par.json"`. Trocar o nome do arquivo a cada execução. Para compatibilidade, em uma pasta temporária por versão, produzir persist0104 com a revisão original do script tests/world_tests_0104.gd e usar persist0104_b no novo processo com o mesmo XDG. A 0.10.3 usa o ensaio de cômodos.

## Roteiro para quem joga no celular

1. Baixe o **Bestiário** para revisar as espécies sem abrir nenhuma partida. São imagens de consulta. No pacote de evidências há cenas reais da Godot.
2. O ZIP de teste é um projeto da Godot 4.3. Não há APK desta rodada. O ambiente não oferecia aparelho físico, SDK e modelos de exportação prontos. Use um perfil de teste separado com o editor Godot 4.3 compatível ou espere a distribuição de teste. Não substitua a instalação principal.
3. Feche o jogo e guarde cópia da pasta inteira da partida, incluindo generations, índices e backups. Se não conseguir separar as pastas de usuário, não use sua partida real. Para quem já pode abrir projetos, extraia o ZIP em pasta nova, importe project.godot e abra de novo após a importação inicial da fonte. Use Executar no perfil de teste.
4. Em uma partida descartável, caminhe perto do avião, selecione os animais e procure filhotes. Observe a fluidez. Use o [guia de receitas e comandos](0110_RELATORIO.md) para colher, fabricar, capturar e prender uma ovelha.
5. Feche o portão. Acalme um cavalo adulto amarrado três vezes. Solte, equipe, monte e desmonte. Feche e reabra também montado. Confira quantidade de cordas, arreios e posição.
6. Deixe a casa com uma porta aberta, parede incompleta e as duas bancadas. Danifique uma árvore e uma pedra. Faça as três viagens às cavernas sem estar montado nem conduzindo animal. Ao voltar, confira o curral, a casa, as plantas, pedras e o inventário. Reabra o jogo e confira outra vez.
7. Registre modelo do celular, versão do Android, duração e local de qualquer travamento, toque perdido ou desaparecimento. Pare o teste se a tela indicar partida protegida. Guarde a cópia completa e não a abra numa versão anterior.
