# Oficina de Personagens 2 e produção de sprites

## O que existe

A equipe escolheu a [Oficina 2](REFERENCIA_OFICINA_DE_PERSONAGENS.md). O histórico Git e o anexo de planejamento não contêm o HTML de 1.259.627 bytes. O endereço privado forneceu a página de acesso sem o código do gerador. A autorização de usar a 2 ficou registrada. A Oficina 1 e os estudos paralelos continuam fora. O artefato hospedado no Claude permanece inalterado.

A extensão em `tools/oficina_export/fauna` usa o mesmo gerador do lote da Godot. O instalador verifica o SHA-256 `0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14` do arquivo original antes de permitir uma cópia. Injeta um botão e painel isolado por Shadow DOM, sem sobrescrever o arquivo de entrada. O painel foi testado isoladamente. A convivência com os comandos e exportações humanas só poderá ser validada com o arquivo original.

## Usar no celular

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

Com o HTML oficial, também é possível chamar `node "$P/install.js" /caminho/Oficina_de_personagens_2.html "$dest/Oficina-2-com-fauna.html"`. Reimportar na Godot após regenerar. Os scripts JavaScript só rodam nas ferramentas externas.

## Decisões visuais

O primeiro quadro frontal do player01 mede 176 × 152 com caixa alfa de 34 × 98, cerca de 17 × 49 no cenário. A escala de cada espécie no [catálogo](0110_ESPECIES.md) é uma referência para modelagem. A altura visível depende da pose. O traço usa volumes articulados, projeção em oito direções, profundidade, contornos e tons discretos em `rig.js`. As proporções dos jovens mudam. Várias espécies compartilham a mesma família de movimentos. Faltam revisão individual de anatomia, transições e aprovação no cenário.

O exportador recorta o alfa, conserva pivôs e pontos de encaixe por quadro e reaproveita pixels idênticos dentro de cada modelo. `atlas.json` registra páginas e clipes, `WILDLIFE_ASSET_MANIFEST.json` relaciona referências, espécie e modelos. As páginas compactadas chegam a 770 px por eixo contando bordas. A camada dos porretes parte da orientação da mão na espada de madeira. O manifesto de comparação fica em `tools/texture_sources/wildlife/layers.json`. As camadas originais não foram reamostradas.

O cavalo atende oito direções. O cavaleiro compõe o tronco e a armadura existentes com pernas desenhadas na pose sentada. A orientação do corpo ainda usa as quatro vistas humanas. Montar e desmontar mudam o estado diretamente, sem uma sequência humana completa de subida e descida. A sela e as rédeas são visuais e persistentes. O Slime histórico usa as novas poses na sua cena com as regras antigas e uma vista frontal. O catálogo tem outras orientações que essa cena não seleciona.
