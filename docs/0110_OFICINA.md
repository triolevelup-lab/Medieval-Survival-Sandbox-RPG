# Oficina de Personagens 2 e produção de sprites

[Baixar o instalador e painel da fauna](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/raw/325990e63398f7d7d78a32a196b316818d1c100c/tools/oficina_export/fauna/Integrar-Oficina-2.html) · [Ver o arquivo na branch](../tools/oficina_export/fauna/Integrar-Oficina-2.html) · [Pranchas dos 90 modelos](0110_PRANCHAS.md)

O instalador funciona localmente no navegador. No GitHub, use o botão de baixar o arquivo e abra o HTML salvo. O painel tem opções para animais, filhotes, monstros e montarias. É possível ajustar tronco, largura, quadril, cabeça, focinho, pescoço, orelhas e cauda nos modelos compatíveis.

## O que existe

A equipe escolheu a [Oficina 2](REFERENCIA_OFICINA_DE_PERSONAGENS.md). O histórico Git e o anexo de planejamento não contêm o HTML de 1.259.627 bytes. O endereço privado forneceu a página de acesso sem o código do gerador. A autorização de usar a 2 ficou registrada. A Oficina 1 e os estudos paralelos continuam fora. O artefato hospedado no Claude permanece inalterado.

A extensão em `tools/oficina_export/fauna` usa o mesmo gerador do lote da Godot. O instalador verifica o SHA-256 `0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14` do arquivo original antes de permitir uma cópia. Injeta um botão e painel isolado por Shadow DOM, sem sobrescrever o arquivo de entrada. O painel foi testado isoladamente. A convivência com os comandos e exportações humanas só poderá ser validada com o arquivo original.

## Validação da ferramenta

O botão de fauna mudou de posição para liberar controles humanos. O exportador reconhece a cópia com a extensão por meio de marcações no código e valida o original. O teste isolado em Chromium 156.0.8078.79 usou cinco dimensões de tela. Conferimos os 54 modelos adultos ou monstros e os 36 jovens nas oito direções, o tratamento de entradas inválidas e os oito quadros de uma exportação de galope contra o gerador de lote. Claude testou a instalação anterior com o original em outra sessão. A cópia atual ainda requer a comparação final humana abaixo. Não use o artefato da Oficina 1 como substituto.

## Usar no celular

É possível abrir **Explorar a fauna** no próprio instalador e usar o painel sem o HTML humano. Para ter os dois geradores no mesmo arquivo, faça o seguinte.


1. Guarde o arquivo original sem editar. Abra **Integrar-Oficina-2.html** no Chrome. Selecione o HTML oficial pelo seletor de arquivos. O instalador trabalha localmente. Se o navegador não oferecer a verificação ou a assinatura não conferir, o instalador não cria uma cópia.
2. Baixe a cópia oferecida e abra em outra aba. Use **Fauna e monstros**. **Voltar aos humanos** fecha o painel.
3. Escolha família, espécie e idade quando houver filhote. Mude variante, cores da base e do detalhe, escala e ampliação. Compare com o personagem ou outro animal. As variações não cadastram automaticamente uma espécie nova na Godot.
4. Selecione movimento, direção e velocidade. Pause e use as setas. Marque **Ossos**, **Encaixes**, **Colisão** e **Apoio** para revisar o gesto.
5. **Quadro PNG** exporta a pose. **Folha da direção** reúne os quadros do movimento escolhido. **Metadados JSON** descreve a exportação. Use **Salvar modelo** e depois **Importar modelo** para retomar uma configuração.
6. Antes de distribuir a cópia, comparar criação, camadas, animações, receita e ZIP de um humano idêntico no original e na cópia. Testar também em tela estreita e com os dedos. Essa última etapa está pendente.

O **Bestiário** é uma galeria offline de consulta. As 12 folhas conceituais A a K (E1 e E2 separadas) são referências de direção artística. Os 54 painéis do bestiário usam as projeções do gerador. As cenas de jogo estão no pacote de evidências. A figura de um conceito pode ter detalhes diferentes da criatura jogável. O campo `art_approved` continua falso.

## Regenerar em uma cópia de trabalho

Usamos Node 24.22.3, pngjs 7 e Playwright 1.62.1 com Chromium de sistema. O equipamento original é lido nos arquivos versionados do player01. Na raiz de uma cópia limpa, em Linux, execute os comandos abaixo. Use um diretório novo de saída. O gerador de lote escreve no projeto da cópia.

```bash
dest=$(mktemp -d)
npm install --prefix "$dest" pngjs@7 playwright@1.62.1
export NODE_PATH="$dest/node_modules"
P=tools/oficina_export/fauna
node "$P/export.js"
node "$P/items.js"
node "$P/layers.js"
node "$P/proofs.js" "$dest/galeria"
node "$P/install.js" --instalador "$dest/Integrar-Oficina-2.html"
CHROMIUM=/usr/bin/chromium node "$P/test_panel.js"
git status --short
```

A cópia pronta no GitHub foi empacotada de novo após a interrupção da máquina. A conferência comparou o módulo e o HTML com os de `install.js`, usando os mesmos pixels das duas imagens internas com outra compressão PNG sem perda. Checamos a sintaxe do script, a inserção em documento de teste e a leitura completa do arquivo publicado. Os ensaios com Chromium usaram o instalador do lote anterior à desconexão. O teste sem o HTML oficial simula controles humanos. Para repetir com o original, use `OFICINA2=/caminho/Oficina_de_personagens_2.html CHROMIUM=/usr/bin/chromium node "$P/test_panel.js"`.

Com o HTML oficial, também é possível chamar `node "$P/install.js" /caminho/Oficina_de_personagens_2.html "$dest/Oficina-2-com-fauna.html"`. Reimportar na Godot após regenerar. Os scripts JavaScript só rodam nas ferramentas externas.

## Decisões visuais

O primeiro quadro frontal do player01 mede 176 × 152 com caixa alfa de 34 × 98, cerca de 17 × 49 no cenário. A escala de cada espécie no [catálogo](0110_ESPECIES.md) é uma referência para modelagem. A altura visível depende da pose. O traço usa volumes articulados, projeção em oito direções, profundidade, contornos e tons discretos em `rig.js`. As proporções dos jovens mudam. Várias espécies compartilham a mesma família de movimentos. As [revisões de anatomia e de animação](0110_REVISAO_AGENTES.md) cobriram os 90 modelos. Ainda há alertas de continuidade para examinar em movimentos específicos.

O exportador recorta o alfa, conserva pivôs e pontos de encaixe por quadro e reaproveita pixels idênticos dentro de cada modelo. `atlas.json` registra páginas e clipes, `WILDLIFE_ASSET_MANIFEST.json` relaciona referências, espécie e modelos. As páginas compactadas chegam a 915 px por eixo contando bordas. A camada dos porretes parte da orientação da mão na espada de madeira. O manifesto de comparação fica em `tools/texture_sources/wildlife/layers.json`. As camadas originais não foram reamostradas.

O cavalo atende oito direções. O cavaleiro combina tronco e armadura existentes com sprites de pernas sentadas. A orientação do tronco usa as quatro vistas humanas. Há uma transição de 0,44 segundo ao montar e desmontar. A sela e as rédeas são visuais e persistentes. O Slime histórico usa as novas poses na sua cena com as regras antigas e uma vista frontal. O original foi reposto no acervo em 59cc22b. O catálogo tem outras orientações que essa cena não seleciona.
