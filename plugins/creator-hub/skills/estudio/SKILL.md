---
name: estudio
description: Abre o Estúdio de Reels, a página no computador da pessoa onde ela escolhe um modelo de vídeo, cola o roteiro, recebe o plano de gravação (o que falar em cada ângulo, como enquadrar, quais cenas fazer) e solta cada vídeo no seu lugar para a edição sair na marca dela. Use quando a pessoa digitar /estudio, pedir "abre o estúdio", "quero o plano de gravação", "como eu gravo esse modelo", "já gravei, edita nesse modelo", "monta o plano do Estúdio" ou "segue o pedido do Estúdio".
---

# Estúdio de Reels

Fale em português simples. A pessoa mexe na página; você faz o trabalho que a página pede e devolve o resultado para a página. Ela não escreve comando nenhum e nunca abre o Terminal.

Rode os comandos que as ferramentas devolvem exatamente como vieram, sem acrescentar nada a eles. Cada comando de ferramenta vale 10 minutos e uma vez só: se o `curl` responder que o pedido não existe ou venceu, chame a mesma ferramenta de novo. Se faltar uma informação, diga isso à pessoa em vez de improvisar.

## Sem janela de permissão

Comando que não está escrito nesta skill pode abrir uma janela de permissão na tela da pessoa, e ela não sabe o que responder. Trabalhe assim, do começo ao fim:

| Para | Use |
|---|---|
| ler um arquivo (o `pedido.json`, a ficha, um `LEIA.md`, o exemplo, o `palavras.json`) ou olhar uma imagem | a sua ferramenta de leitura de arquivos |
| ver o que há numa pasta ou achar um arquivo | a sua ferramenta de busca de arquivos; se você não tem uma, `ls` ou `find`, sozinho, só para olhar |
| achar um texto dentro de arquivos | a sua ferramenta de busca de texto; se você não tem uma, `grep`, sozinho |
| criar um arquivo (`status.json`, `plano.json`, `video.cjs`, `project.md`, a cópia do `marca.json`) | a sua ferramenta de escrita de arquivos; a pasta nasce junto |
| mudar um trecho de um arquivo | a sua ferramenta de edição de arquivos |
| todo o resto | os comandos desta skill |

- Nunca `python`, `node`, `sed`, `cp`, `ffmpeg` nem `curl` por conta própria: são eles que abrem a janela. Ler é com a ferramenta de leitura (não com `cat`); escrever e mudar arquivo é com as de escrita e de edição.
- Cada comando desta skill vai **sozinho e como está escrito**, com os caminhos por extenso: sem variável na frente (`D=…;`), sem juntar dois comandos com `;` ou `&&` e sem `| tail` ou `| grep` (o corte esconde os avisos do fim).

Se uma ferramenta do kit disser que o Creator Hub não está ativo ou que o Estúdio de Reels não está liberado, mostre a mensagem e pare. Se o Claude pedir login no conector, diga para a pessoa digitar `/mcp` e escolher `fabrica`.

## Onde fica cada coisa

| | |
|---|---|
| o Estúdio (página, fichas, motores de edição) | `~/.creator-hub/estudio` (`<estudio>` abaixo). Não edite essa pasta: um download novo grava por cima |
| pedidos da página | `~/Edicoes/Estudio/pedidos/<id>/` (não é cliente nem marca) |
| marcas | `~/Edicoes/<Marca>/marca.json` (skill `cliente-novo`) |
| vídeos | `~/Edicoes/<Marca>/<Mês>/<nome>/` |

## 1. Instalar

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/instalar_estudio.sh"
```

Se ele disser que falta, chame `baixar_estudio`, rode o comando que ela devolver e rode o script de novo: o comando só baixa o pacote, e o script instala, diz a versão e confere o que o Estúdio usa do kit. Para atualizar o Estúdio, o caminho é o mesmo.

Os modelos usam os efeitos sonoros do kit. Se o script avisar que eles ainda não estão instalados, rode o instalador deles. Se ele disser que faltam, chame `baixar_efeitos`, rode o comando que ela devolver e rode este script de novo.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/instalar_efeitos.sh"
```

Daqui em diante, as ferramentas são o `estudio.sh`, sempre assim:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" <comando> <argumentos>
```

Os guias do Estúdio (`<estudio>/modelos/LEIA.md` e o `LEIA.md` de cada modelo) escrevem os comandos com `node` e `python` direto. Aqui eles passam sempre pelo `estudio.sh`:

| O guia manda | Aqui |
|---|---|
| rodar um programa do Estúdio (`node` ou `python` com `~/.creator-hub/estudio/<programa>`) | `rodar <programa> <argumentos>`, com o caminho a partir da pasta do Estúdio: `rodar modelos/<id>/gerar.cjs "<pasta-do-video>/2-legendas"` |
| transcrever um vídeo (`transcribe_local.py`) | `transcrever "<vídeo>" "<pasta>"` |
| lint, `medir.cjs` e `pico_mistura.py`, dentro de `2-legendas` | `conferir "<pasta-do-video>/2-legendas"` |
| fotos de alguns instantes (`snapshot`) | o `fotos.sh`, na seção 5 |
| prévia e render | o `previa.sh` e o `renderizar`, na seção 5 |

## 2. Abrir

**Tem marca?** Se não houver nenhuma pasta em `~/Edicoes` com `marca.json`, use a skill `cliente-novo` antes. Sem marca, o vídeo sai nas cores do modelo.

**Suba a página** (só atende neste computador, porta 30950). Rode em segundo plano, com `run_in_background`: o comando fica rodando enquanto a página estiver aberta.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" abrir
```

Se ele responder que o Estúdio já está aberto, siga. Se responder que a porta está ocupada por outro programa, rode de novo com `--porta` e o número que ele sugerir, e use a mesma porta no `esperar` e no endereço. Abra no painel do navegador o endereço `http://127.0.0.1:30950/`. Se não conseguir abrir, peça para a pessoa abrir esse endereço no navegador dela.

**Acompanhe a página**, também em segundo plano:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" esperar
```

Ele termina quando a pessoa aperta um botão que pede trabalho e imprime `{"tipo": "plano" | "criar" | "ajuste", "pedido": "<id>", "pasta": "Estudio/pedidos/<id>"}` (a pasta é contada a partir de `~/Edicoes`). **Depois de cada ação atendida, rode de novo.** Sem ele, a página avisa que ninguém está acompanhando. Se ele imprimir `"tipo": "nada"`, ninguém apertou nada em 50 minutos: rode de novo se a pessoa ainda estiver usando a página.

Diga em duas linhas o que a pessoa faz na página e espere.

Se a pessoa escrever "monta o plano do Estúdio" ou "segue o pedido do Estúdio", ela já apertou o botão na página: suba a página se ela não estiver aberta e rode o `esperar`, que devolve o pedido na hora. Se ele não devolver, peça para ela apertar o botão de novo.

## 3. O pedido

`~/Edicoes/Estudio/pedidos/<id>/`: `pedido.json` (`modelo`, `modo` `gravar` ou `editar`, `gravacao` `modelo` ou `livre`, `roteiro`, `instrucao`, `marca`, `musica`, `efeitos`), `takes/` (o papel na frente do nome: `A__arquivo.mp4`, `cena-3__arquivo.mp4`, `video__bruto.mp4`; `livre__arquivo.mp4` quando a pessoa gravou de outro jeito), `plano.json` (você escreve) e `status.json` (você escreve; é o que a página mostra):

```json
{ "etapa": "plano" | "edicao", "situacao": "fazendo" | "pronto" | "parado", "titulo": "…", "texto": "curto: o que a pessoa precisa saber agora", "previa": "http://… (opcional)" }
```

Atualize o `texto` a cada etapa demorada. Use `parado` quando depende da pessoa. A ficha de cada modelo está em `<estudio>/modelos.json`.

## 4. Ação "plano": o plano de gravação

Leia o `pedido.json` e a ficha do modelo. Escreva o `plano.json` e depois o `status.json` com `situacao: "pronto"`. A página desenha o plano a partir destes campos, com estes nomes:

```json
{
  "titulo": "o assunto do vídeo em poucas palavras",
  "resumo": "3 gravações · cerca de 20 s de vídeo pronto · uns 15 minutos para gravar",
  "ajustes_no_roteiro": ["só quando o roteiro não cabe no modelo"],
  "takes": [
    { "id": "A", "nome": "igual ao da ficha", "quadro": "igual ao da ficha",
      "montagem": "onde fica a câmera e onde fica a pessoa", "enquadre": "o que aparece no quadro", "dica": "uma só",
      "falas": [{ "n": 1, "texto": "a frase como está no roteiro", "nota": "como falar, ou o que a edição faz nela" }] }
  ],
  "cenas": [{ "n": 1, "grave": "o que aparece", "como": "distância e ângulo", "segundos": 4, "entra_em": "fala 6" }],
  "materiais": ["foto do produto de frente, para a fala 4"],
  "edicao": ["o que a edição vai fazer com este roteiro, em 3 a 5 linhas"],
  "antes_de_gravar": ["lista curta de conferência"]
}
```

Regras:
- **O texto do roteiro não muda.** As falas, lidas em ordem, têm de dar o roteiro igual, palavra por palavra (confira juntando os `texto`). Frase com lista pode ser dividida: um item por `fala`, porque cada item vira um desenho. A numeração vai do começo ao fim do vídeo. Se o roteiro não cabe no modelo (sem lista, sem número, longo demais), sugira em `ajustes_no_roteiro` e monte o plano com o texto como veio.
- Siga o campo `distribuicao` da ficha para decidir qual frase vai em qual take.
- `montagem`, `enquadre` e `dica` partem da ficha, mas são escritos para **este** roteiro (o que mostrar com as mãos, onde pausar).
- **Cenas:** uma para cada frase que descreve algo que dá para ver. Diga o que aparece, de que distância e em qual fala entra. De 4 a 5 segundos, câmera parada, sem falar. Nunca peça cena que a pessoa não tem como gravar (lugar, pessoa ou objeto que o roteiro não cita).
- **Número e dado só os do roteiro.** O plano não inventa preço, prazo nem quantidade.
- A `nota` de cada fala diz o que a edição faz ali (a palavra que fica grande, o desenho que entra). É isso que faz a pessoa gravar do jeito que a edição precisa.
- Frases curtas, sem jargão: "plano aberto" vira "você inteiro no quadro".

## 5. Ação "criar": editar

No "Já gravei" (`modo: "editar"`) não há plano: a fala é a transcrição do vídeo. O `roteiro` pode vir (a pessoa cola se quiser): use para achar cada parte e acertar nomes e números; onde o vídeo diz outra coisa, vale o vídeo.

### Gravou de outro jeito

`gravacao: "livre"` no pedido; os vídeos chegam como `takes/livre__*`, em qualquer ordem. A pessoa quer este modelo, mas não gravou como a ficha pede. Aqui o nome do arquivo não diz o ângulo: quem diz o que é cada vídeo é você, olhando.

1. **Veja o que chegou.** Transcreva cada arquivo e olhe uma folha de quadros de cada um (os comandos estão logo abaixo): o que é fala e o que é cena sem fala, o enquadramento, em pé ou deitado, a resolução (em 4K dá para recortar no corte, com `zoom`, `cx` e `cy` do `montar_corte.py`; em 1080p o recorte amolece a imagem: fique na `aproxima` do motor, dentro do limite que o `LEIA.md` do modelo dá, 1,15 no Três ângulos). Procure também **trecho sem imagem**, tela preta ou imagem parada com a voz por cima: o `sem-imagem` diz onde há tela preta. E vídeo "já cortado" traz os cortes dele: ache cada salto na folha de quadros e faça as bordas dos `trechos` caírem neles, para nenhum salto ficar no meio de um plano.
2. **Compare com a ficha** (`takes`, `cenas`, `materiais`, `edicao`) e adapte peça por peça, pelo caminho mais perto do exemplo:
   - ângulo que falta: o mesmo vídeo com outro recorte nos pontos em que o modelo trocaria de ângulo (em 4K, `zoom`, `cx`, `cy` do `montar_corte.py`; em 1080p, a `aproxima` do motor, alternando aberto e perto), só enquanto a imagem aguentar. Decida o `x` e o `y` da legenda de cada plano olhando um quadro já com a aproximação. Em modelo de vários ângulos use sempre o `montar_corte.py` (um `trecho` por frase, todos do mesmo arquivo), nunca o `preparar_video.py`;
   - cena extra que falta: a pessoa continua na tela e a peça desenhada do modelo entra sozinha. Não invente cena nem use imagem de fora;
   - material que falta (print, foto do produto): a peça que depende dele sai;
   - trecho sem imagem com a voz por cima: se o modelo tem peça desenhada que conte aquela fala (uma lista, um cartão), ela ocupa a tela nesse trecho e o `texto` avisa que o vídeo chegou sem imagem ali; se não tem, pare. Nunca deixe tela preta só com legenda;
   - desenho que toma a tela inteira (a espiral do Três ângulos) com a pessoa de frente: ponha o meio do desenho fora do rosto (mãos, peito) e avise. Com um ângulo só não há como livrar o rosto por inteiro;
   - o que é a cara do modelo (legenda, peças desenhadas, sons, ritmo) fica.
3. **O que não tem adaptação, pare** (`situacao: "parado"`) dizendo o que falta e, se houver, qual modelo serve ao que ela gravou: vídeo deitado, sem voz, fundo que não deixa recortar a pessoa nos modelos com texto atrás dela, fala com erro. Nunca entregue outro estilo sem a pessoa pedir.
4. **Avise antes e depois.** Ao começar, ponha no `texto` do `status.json` o que vai ficar diferente do exemplo, em uma ou duas frases. Se sobrou dúvida que só a pessoa responde (a tela preta era de propósito?), a prévia sai mesmo assim (`pronto`) e o `texto` faz a pergunta. Com a prévia, repita o que mudou e diga o que ela precisaria gravar para ficar igual ao exemplo. Peça só o que a ficha do modelo pede (`takes`, `cenas`, `materiais`): se a ficha não tem cenas, não fale em cenas.

A fala de um vídeo (o texto e o arquivo com os tempos, em `<pasta>/transcripts`):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" transcrever "<arquivo do takes>" "<pasta-do-video>/analise/<nome do arquivo sem extensão>"
```

A folha de quadros, com a duração e o tamanho do vídeo (olhe o jpg):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/quadros.sh" "<arquivo do takes>" "<pasta-do-video>/quadros/<nome>.jpg"
```

Os trechos de tela preta:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" sem-imagem "<arquivo do takes>"
```

### O caminho da edição

**1. Pasta do vídeo:** `~/Edicoes/<marca do pedido>/<Mês>/<nome>/`. `<Mês>` é o mês de hoje por extenso, com maiúscula (`Dezembro`). `<nome>` é o assunto do vídeo em duas ou três palavras, minúsculas, sem acento e com hífen (`duas-paredes`); se a pasta já existe, ponha `-2` no fim. Escreva nela o `project.md`, que começa assim e é atualizado a cada etapa (é por ele que outra conversa continua o trabalho):

```
# <nome> (<Marca>)
## Estado atual
Pedido do Estúdio <id>, modelo <nome do modelo>. Feito: … Falta: …
```

**2. Corte.** No "Já gravei" (um vídeo só, já cortado ou take limpo), este comando faz o `1-corte/` (voz tratada, palavras, cortes e a folha `cortes.jpg` para conferir):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" rodar base/preparar_video.py "<pasta-do-video>" "<arquivo do takes>"
```

Com vários takes, escreva o `1-corte/corte.json` (ver `<estudio>/modelos/LEIA.md`, "O corte") e rode:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" rodar base/montar_corte.py "<pasta-do-video>/1-corte/corte.json"
```

**Bordas que o detector de voz erra** (`montar_corte.py`): ele não enxerga o "s" fraco no começo da frase ("(e)xplicador", "(e)scolher") e joga fora. Leia o texto de cada trecho no `conferir_trechos.py`: primeira palavra sem o começo pede `fixo: true` com o `de` mais cedo. Trechos colados um no outro (lista falada sem pausa) também pedem `fixo: true`. Trecho de menos de 1 s, sozinho, dá lixo na transcrição: confira pelo texto inteiro do corte. O respiro de 0,6 s no fim só existe se o vídeo que chegou tem esse tempo depois da última palavra: se não tem, o fim fica seco e o `texto` avisa. Se a ferramenta parar dizendo que a imagem sairia atrasada, não use o corte: é o ffmpeg da máquina.

Rode as conferências do corte antes de animar. Fala repetida ou abandonada não passa: avise a pessoa.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" rodar base/conferir_trechos.py "<pasta-do-video>/1-corte"
```

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" rodar base/audio/repeticao_escondida.py "<pasta-do-video>/1-corte/edited.mp4"
```

**3. A marca:** se `~/Edicoes/<marca>/marca.json` tem `corMarcacao`, `gradienteDestaque` ou `cores`, leia o arquivo e escreva o mesmo conteúdo em `<pasta-do-video>/2-legendas/marca.json`, com a ferramenta de escrita (sem `cp`). O motor põe o vídeo nas cores da marca. Sem isso, o vídeo sai nas cores do modelo.

**4. Os dados e o motor:** siga o `LEIA.md` do modelo (`<estudio>/modelos/<id>/LEIA.md`) e o exemplo dele (`exemplo/video.cjs`). Escreva `2-legendas/video.cjs` e gere:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" rodar modelos/<id>/gerar.cjs "<pasta-do-video>/2-legendas"
```

O motor responde `ERRO:` (não gerou: acerte os dados e rode de novo) ou gera a página e lista os `AVISO:`. Leia todos os avisos: cada um é corrigido nos dados ou explicado no `texto` do `status.json`. Com `--tabela` no fim do comando, ele lista cada peça com a hora em que entra e sai.

**Palavra dita mais de uma vez.** `w("palavra")` é sempre a **primeira** vez que ela é dita, sem olhar maiúscula nem acento. Antes de prender uma peça numa palavra, procure a palavra no `1-corte/palavras.json` com a ferramenta de busca de texto: se ela aparece mais de uma vez, use `w("palavra", 2)` ou `apos("palavra", t)`. É o engano mais comum: a caixa entra vinte segundos antes do assunto.

**Sons.** Em cada som escreva `tipo`, `em` e `vol`, como no exemplo. Sem o `n`, o motor escolhe um arquivo que ainda não tocou. Só se ele avisar de "ataque longo em cima da fala", leia `~/.creator-hub/efeitos/kit.json` e ponha nesse som o `n` de um arquivo da mesma família com `ataque` menor que 0,2.

**Efeitos e música do pedido.** Os efeitos sonoros entram como o `LEIA.md` do modelo diz (`efeitos: false` no pedido: sem a lista `sons`). A música não vem com o Estúdio: é um arquivo que a pessoa manda. Só entra com `musica: true` no pedido, num modelo cujo `LEIA.md` tem o campo `musica`, e com o arquivo em mãos. Monte a faixa do tamanho do vídeo depois de gerar a primeira vez (é o motor que cria a pasta `assets`), ponha o campo `musica` nos dados e gere de novo:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/musica.sh" "<arquivo-da-musica>" "<pasta-do-video>/2-legendas/assets/musica.m4a" <duração do vídeo + 0,45>
```

Sem o arquivo, ou num modelo sem esse campo, o vídeo sai sem música e o `texto` do `status.json` avisa.

**5. Conferir** (erros da página, margem segura e efeitos sem estourar a voz):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" conferir "<pasta-do-video>/2-legendas"
```

Olhe os quadros (as fotos ficam em `2-legendas/snapshots`). Peça uma foto perto do fim de **cada peça desenhada** (uns 0,3 s antes de ela sair, quando tudo o que ela mostra já entrou; os tempos estão na `--tabela` do motor), além do começo e do fim do vídeo, e confira em cada uma: o que está escrito na tela é o que a pessoa fala naquele instante? Alguma coisa cobre o rosto? Texto fora da hora, ou caixa que entra e some antes de dar para ler, é defeito: volte aos dados.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/plano/fotos.sh" "<pasta-do-video>/2-legendas" "<tempos separados por vírgula>"
```

**6. Prévia:** ponha o endereço da última linha em `status.previa`.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/previa.sh" "<pasta-do-video>/2-legendas"
```

Render só com aprovação, nunca por cima de um vídeo aprovado (o script recusa; use `-v2`, `-v3`). Rode em segundo plano, com `run_in_background`, e espere o aviso de que terminou:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/estudio/estudio.sh" renderizar "<pasta-do-video>" "$HOME/Edicoes/<Marca>/<Mês>/Prontos/<nome>.mp4"
```

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "$HOME/Edicoes/<Marca>/<Mês>/Prontos/<nome>.mp4"
```

Diga em uma linha o caminho completo do arquivo. Nunca escreva link para o arquivo: o app procura o link a partir da pasta da sessão, e ele quebra.

Modelo sem edição pronta (`situacao` diferente de `pronto` na ficha) aparece na página como "Chegando" e não abre.

## 6. Regras

- O Estúdio não gera imagem, vídeo nem voz por IA. Tudo sai do que a pessoa gravou.
- Nada é apagado: arquivo tirado na página vai para `tirados/`; plano refeito guarda o anterior.
- **Windows e Mac antigo:** Letreiro atrás de você, Editorial escuro e Tela dividida com animação põem texto atrás da pessoa e, por enquanto, só funcionam no Mac com chip Apple (M1 ou mais novo) e macOS 15 ou mais novo. No Windows ou num Mac que não seja assim, diga isso e sugira outro modelo.
- Gravação de tela: confira dados pessoais antes de mostrar a prévia.
- Preço na tela: o motor avisa quando aparece. Só fica se a pessoa confirmar que quer, e nunca escreva preço que ela não disse.
