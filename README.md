# Maleta — Inventário de Bolsas Android

Aplicativo Flutter/Dart para organizar o que você leva em cada bolsa, com uma grade de quadrados no estilo "maleta de inventário": cada item ocupa um tamanho (1×1, 2×2, 1×3…) e você arrasta e gira os itens para encaixá-los. Funciona 100% offline, sem conta, servidor ou login, seguindo a mesma abordagem dos projetos biblioteca-jogos e biblioteca-livros.

## Instalar e usar

O arquivo Maleta.apk, na raiz deste projeto, é o instalador Android. Copie para o celular, abra e autorize a instalação por essa origem quando o Android pedir.

1. Na primeira abertura, toque em **Criar minha primeira bolsa** (ou **Ver uma mochila de exemplo** para conhecer o app).
2. Dê um nome à mochila (modelo Bagaggio preta) e, se quiser, ajuste o tamanho de cada bolso (colunas × linhas).
3. Dentro da bolsa, toque em **Guardar item**: nome, categoria, tamanho em quadrados e uma observação opcional. O item entra no primeiro espaço livre.
4. **Arraste** um item para mudar de lugar. O contorno fica verde onde cabe e vermelho onde não cabe.
5. Durante o arraste aparece o botão **Girar**: toque nele com outro dedo para virar o item antes de soltar.
6. Toque em um item para ver as opções: Girar, Editar, Tirar (vai para "Fora da bolsa"), Mover para outra bolsa e Excluir.
7. Solte um item na faixa **Fora da bolsa** para tirá-lo; arraste de lá de volta para a grade para guardar.
8. O botão de mosaico no topo **organiza automaticamente**: encaixa os maiores primeiro e avisa o que não coube.
9. Na tela inicial, a lupa procura em todas as bolsas: "onde está meu carregador?" mostra a bolsa e a posição (coluna e linha). Tocar no resultado abre a bolsa com o item destacado.

## Funcionalidades

- Várias mochilas Bagaggio, cada uma com nome e bolsos de 1 a 12 colunas e linhas.
- Itens de 1×1 até 8×8 quadrados, com 9 categorias coloridas (Eletrônicos, Documentos, Carteira, Higiene, Remédios, Comida, Roupas, Ferramentas, Outros).
- Arrastar e soltar com prévia de encaixe, giro durante o arraste e pelo menu do item.
- Faixa "Fora da bolsa" para itens que não couberam ou que você tirou.
- Organização automática, com aviso dos itens que ficaram de fora.
- Ao diminuir uma bolsa, os itens que não cabem mais vão para "Fora da bolsa" (nada é apagado).
- Mover itens entre bolsas.
- Busca sem diferenciar acentos e maiúsculas, pelo nome e pela observação.
- Barra de ocupação (espaços usados / total) em cada bolsa.
- Backup JSON (exportar e restaurar) pelo menu ⋮ da tela inicial.

## Estrutura

| Caminho | Responsabilidade |
| --- | --- |
| lib/main.dart | Inicialização, carregamento dos dados e tema |
| lib/models/inventory.dart | Modelos Bag e Item, limites e validação do JSON |
| lib/models/category.dart | Categorias: nome, cor e ícone |
| lib/models/grid_logic.dart | Regras de encaixe: espaço livre, giro, organização automática, redimensionamento |
| lib/services/inventory_store.dart | Persistência, edição, busca, exemplo e backup |
| lib/screens/home_screen.dart | Lista de bolsas, estado vazio, busca e backup |
| lib/screens/bag_screen.dart | A maleta: grade, arraste, "Fora da bolsa" e ações do item |
| lib/screens/item_editor.dart | Formulário do item (categoria, tamanho com prévia) |
| lib/screens/bag_editor.dart | Formulário da mochila (nome e tamanho dos bolsos) |
| lib/screens/search_screen.dart | Busca em todas as bolsas |
| lib/models/item_catalog.dart | Itens prontos: nome, categoria, tamanho e bolso preferido |
| lib/widgets/bag_layout.dart | Posição de cada bolso no desenho da mochila e o corpo (alça, costura, base) |
| lib/widgets/bag_view.dart | Bolsos com zíper/elástico, grade, itens arrastáveis e prévia verde/vermelha |
| lib/widgets/item_art.dart | Desenhos dos itens em Canvas (Steam Deck, tablet, penal…) |
| lib/widgets/item_tile.dart | Bloco do item com o desenho ou o ícone da categoria |
| lib/widgets/bag_preview.dart | Miniatura da mochila na lista (e com o bolso aberto destacado) |
| lib/widgets/pocket_pager.dart | Um bolso por vez: setas, abas, arrastar até a seta para trocar de bolso |
| test/visual_test.dart | Capturas opcionais em docs/ (--dart-define=CAPTURE=true) |
| lib/theme/maleta_theme.dart | Tema escuro com destaque âmbar e cores da mochila preta (contorno claro, zíper prateado) |
| test/grid_logic_test.dart | Encaixe, giro, organização e redimensionamento |
| test/store_test.dart | Gravação, arquivo corrompido, mover/girar/transferir, busca e backup |
| test/widget_test.dart | Fluxos da interface, incluindo arrastar um item na grade |

## Dados e permissões

Os dados ficam no arquivo privado maleta.json, na pasta de suporte do app. A gravação é atômica (arquivo temporário e troca), em fila, a cada alteração. Se o arquivo não puder ser lido, ele é preservado como maleta.ilegivel-<data>.json e o app avisa, sem sobrescrever nada.

O backup é um único arquivo JSON escolhido no seletor do Android (sem permissões amplas de armazenamento). Restaurar valida o arquivo antes, mostra quantas bolsas ele contém e só substitui os dados após confirmação. Desinstalar o app apaga os dados privados; o backup exportado permite recuperá-los.

## Compilar e testar

Ferramentas utilizadas: Flutter 3.50.1 / Dart 3.14.0 e JDK 17 (Eclipse Temurin 17.0.21) em C:\Walkman-tools, e Android SDK. As versões exatas dos pacotes ficam em pubspec.lock.

Na pasta do projeto, execute .\build-apk.ps1. O script resolve dependências, executa análise e testes e gera Maleta.apk. O SDK Android é procurado em C:\Walkman-tools\android-sdk e, se não existir, em %LOCALAPPDATA%\Android\Sdk.

Comandos individuais com C:\Walkman-tools\flutter\bin\flutter.bat:

- analyze
- test
- build apk --release

O Flutter 3.50 substituiu `package:flutter/material.dart` pelo pacote `material_ui`; o projeto já usa o pacote novo.

O APK desta versão usa assinatura de desenvolvimento, como os outros projetos. Para distribuição pública, configure uma chave permanente em android/app/build.gradle.kts.

## Ícone novo — versão 0.5.1

O ícone do app agora é a mochila desenhada sobre fundo laranja (original em `docs/icone-original.webp`). Os PNGs de cada densidade ficam em `android/app/src/main/res/mipmap-*` e são gerados por `tools/make_icons.ps1` (usa o WPF do Windows, sem dependências). No Android 8+ é um ícone adaptável: fundo `#FF7A15` com a mochila na zona segura, então ele se ajusta ao formato de ícone do celular (círculo, quadrado, gota). Prévias: `docs/icone.png` e `docs/icone-adaptavel.png`.

Para regerar depois de trocar a imagem:

```powershell
pwsh -File tools/make_icons.ps1 -Src docs/icone-original.webp -Res android/app/src/main/res -Docs docs
```

## Um bolso por vez, com setas — versão 0.5.0

A Mochila Bagaggio abre mostrando **um bolso por vez**, em tamanho grande, na ordem:

1. **Principal** — o compartimento principal (o maior);
2. **Superior** — o bolso superior frontal (o médio);
3. **Frente** — os dois bolsos frontais lado a lado;
4. **Laterais** — os dois bolsos laterais lado a lado.

Para trocar de bolso: as **setas** dos lados (com o nome do próximo bolso embaixo), as **abas** no topo, deslizar o dedo para os lados ou os pontinhos de posição. A miniatura da mochila no canto marca em âmbar o bolso aberto; tocar nela (ou no ícone de mochila no topo) mostra a **mochila inteira**, como antes.

Para levar um item a outro bolso, **arraste-o até a seta e segure meio segundo**: o bolso troca e você solta o item no lugar certo. Ao guardar, buscar ou tirar um item de "Fora da bolsa", o app abre o bolso onde ele ficou.

Novos itens prontos, com desenho: **Caderno de desenho grande** (2 × 4, em pé, com elástico e esboço de planta) e **Livro de leitura** (3 × 2, capa dura verde com título dourado e marcador). Ambos vão primeiro para o compartimento principal; a mochila de exemplo já vem com eles.

## Visual novo e Maleta de inventário — versão 0.4.0

Dois modelos à escolha ao criar uma bolsa (cartões com miniatura no formulário):

- **Mochila Bagaggio** — o modelo descrito abaixo, com 6 bolsos e a ficha técnica.
- **Maleta de inventário** — maleta de couro marrom com alça, cantoneiras e fechos de metal, costura e forro escuro, com um único interior quadriculado de 10 × 6 (ajustável em Editar bolsa). Desenho original no estilo das maletas de jogos de sobrevivência; não usa arte, nome ou elementos de nenhum jogo específico.

Melhorias de interface:

- Itens desenhados mostram o nome numa etiqueta embaixo do desenho (quando o bloco tem espaço).
- Cada bolso mostra quantos quadrados estão ocupados (ex.: 6/9); nomes longos encolhem em vez de serem cortados, e ficam acima do zíper.
- Resumo no topo da bolsa: % ocupada, espaços livres, número de itens e quantos estão fora.
- Dica fixa "Toque num item para ver opções · arraste para mover".
- "Fora da bolsa" vira uma linha compacta quando está vazia, liberando espaço para a mochila.
- A barra do item selecionado mostra o desenho do item, o local (bolso, coluna e linha) e o tamanho.
- Tela inicial com título "Suas bolsas", total de itens, etiqueta do modelo em cada cartão e a mochila de exemplo desenhada no estado vazio.
- Capturas com fonte real em docs/: inicio-vazio, bolsas, mochila, item-selecionado, guardar-item, maleta e nova-bolsa.

## Mochila Bagaggio preta — versão 0.3.0

Os modelos antigos (Mochila completa e Bolsa simples) e a escolha de material foram retirados. O modelo principal é a **Mochila Bagaggio preta – Grease Collection** (modelo não identificado), desenhada de frente: duas alças acolchoadas das costas, alça de mão em cima, zíper principal prateado contornando o topo e etiqueta emborrachada com o logotipo na parte de baixo.

Ficha técnica: altura 44,5 cm, largura 32 cm, profundidade 16 cm, capacidade 22,7 litros, peso 600 g, material poliéster. Ela aparece no formulário da mochila.

**Escala (versão 0.3.1):** a largura de 32 cm corresponde às 6 colunas do compartimento principal, então **1 quadrado ≈ 5,3 cm**. Pela altura de 44,5 cm, o principal tem 8 linhas.

| Bolso | Como é na mochila | Tamanho padrão | Aproximadamente |
| --- | --- | --- | --- |
| Compartimento principal | com zíper | 6 × 8 | 32 × 43 cm |
| Bolso superior | bolso frontal horizontal com zíper | 6 × 2 | 32 × 11 cm |
| Frontal esq. e Frontal dir. | com zíper e contorno claro | 3 × 3 cada | 16 × 16 cm |
| Lateral esq. e Lateral dir. | abertos, para garrafa (elástico) | 2 × 4 cada | 11 × 21 cm |

Só o principal vem das medidas; os bolsos menores são estimativas e podem ser ajustados, junto com os nomes, em Editar bolsa. Mochilas criadas na 0.3.0 com o principal em 6 × 5 crescem para 6 × 8 ao abrir, sem tirar nenhum item do lugar. Arraste um item de um bolso para outro diretamente no desenho.

Bolsas criadas nas versões anteriores são convertidas para a Bagaggio ao abrir: itens da base, dos frontais e das laterais continuam no mesmo bolso; itens dos zíperes 1 a 3 vão para o Bolso superior; o que não couber procura outro bolso livre e, só sem espaço, vai para "Fora da bolsa".

## Bolsos e itens desenhados — versão 0.2.0

Itens prontos, com desenho próprio e tamanho padrão:

| Item | Tamanho | Bolso preferido |
| --- | --- | --- |
| Estojo de caneta | 1 × 2 | Frontal |
| Penal organizador (com slots) | 2 × 3 | Base |
| Steam Deck | 2 × 4 | Base |
| Tablet | 3 × 2 | Bolso superior |
| Carregador do Steam Deck | 2 × 2 | Frontal |
| Carregador de celular (com cabo enrolado) | 2 × 2 | Frontal |
| Caderno de desenho (espiral, esboço e lápis) | 3 × 2 | Compartimento principal |
| Caderno de desenho grande | 2 × 4 | Compartimento principal |
| Livro de leitura | 3 × 2 | Compartimento principal |
| Guarda-chuva | 1 × 3 | Lateral |
| Celular | 2 × 3 | Base |
| Notebook, Garrafa, Carteira, Chaves, Fone de ouvido | variados | — |

Ao guardar, o item vai primeiro para o bolso preferido; se não couber, para o próximo bolso livre. O desenho gira junto quando o item é girado. Itens personalizados continuam usando o ícone da categoria. A nova categoria Papelaria foi adicionada.

A mochila de exemplo ("Mochila Bagaggio") já vem com os itens acima, incluindo o caderno de desenho, e uma garrafa na lateral direita.

Na versão 0.3.2 o carregador de celular passou de 1 × 1 para 2 × 2. Carregadores já salvos com 1 × 1 crescem ao abrir o app: ficam no mesmo lugar se couber e, se não, vão para outro bolso livre, sem tirar nenhum outro item do lugar. Capturas: docs/mochila.png e docs/bolsas.png.

## Limites desta versão

- Os desenhos são ilustrações genéricas feitas em código, não fotos dos seus objetos.
- O giro durante o arraste usa um segundo toque no botão Girar; com um dedo só, gire pelo menu do item.
- Itens de 1 quadrado mostram só o ícone; o nome aparece ao tocar.
- Os testes rodaram no computador; o arraste e o seletor de backup ainda precisam ser conferidos em um aparelho físico.
