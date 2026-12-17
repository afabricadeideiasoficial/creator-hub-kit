---
name: carrossel
description: Faz um carrossel animado de Instagram, em que cada lâmina é um vídeo curto com o texto entrando animado e efeito sonoro, na marca da pessoa, em três visuais (escuro, limpo, papel). A pessoa diz o assunto numa frase e recebe os vídeos das lâminas, as imagens e a legenda do post. Use quando a pessoa digitar /carrossel ou pedir "carrossel animado", "carrossel que mexe", "carrossel em vídeo", "faz um carrossel sobre..." ou "transforma esse roteiro em carrossel". Vendido à parte do Creator Hub.
---

# Carrossel animado

Cada lâmina do carrossel é um vídeo curto, em 4:5, com o texto entrando animado. Tudo é feito neste computador: nenhum texto ou foto sai dele, e nada aqui gasta crédito de outro serviço.

Quem usa isto nem sempre é técnico. Fale em português simples e mostre as escolhas em cartões. Nunca peça para a pessoa escrever um prompt nem abrir o Terminal.

Rode os comandos que as ferramentas devolvem exatamente como vieram, sem acrescentar nada a eles. Cada comando de ferramenta vale 10 minutos e uma vez só: se o `curl` responder que o pedido não existe ou venceu, chame a mesma ferramenta de novo. Para conferir, use só os scripts do kit, e não comandos próprios.

Se uma ferramenta do kit disser que o Creator Hub não está ativo ou que o Carrossel Animado não está liberado, mostre a mensagem e pare. Se o Claude pedir login no conector, diga para a pessoa digitar `/mcp` e escolher `fabrica`.

## 1. Instalar

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/carrossel/instalar_carrossel.sh"
```

Se ele disser que falta, chame `baixar_carrossel`, rode o comando que ela devolver e rode o script de novo.

Se a ferramenta `baixar_carrossel` não existir neste Claude, peça para a pessoa fechar e abrir o app e tentar de novo. Não faça o carrossel de outro jeito.

Os sons vêm dos efeitos sonoros do kit:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/instalar_efeitos.sh"
```

Se ele disser que faltam, chame `baixar_efeitos`, rode o comando dela e rode o script de novo.

Depois **leia o guia inteiro**: `~/.creator-hub/carrossel-animado/GUIA.md`. Ele é o método: o que perguntar, a ordem das lâminas, os campos de cada tipo de lâmina, as regras de texto, as conferências, a legenda e como postar. O `carrossel.json` da mesma pasta é um exemplo completo.

## 2. A marca e a pasta

O carrossel fica na pasta do cliente, em `~/Edicoes/<Cliente>/`. "Cliente" pode ser a própria pessoa. Se a pasta ainda não existe, crie.

- Se existe `~/Edicoes/<Cliente>/marca-carrossel.json`, use o que está lá.
- Se não existe, pergunte num cartão o @ do Instagram, a cor principal, a segunda cor (opcional) e o visual, e grave o arquivo:
  ```json
  { "nome": "Doce da Lu", "arroba": "@seuperfil", "cor": "#c2185b", "cor2": "#f59e0b", "visual": "papel" }
  ```
  Se a pessoa não sabe o código da cor e tem o logo ou um print do perfil, tire a cor com `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/cor_da_imagem.sh" "<imagem>"`.

Crie o projeto do carrossel, com o mês atual em português e maiúscula:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/carrossel/carrossel.sh" novo "<pasta-do-cliente>/<Mês>/carrossel-<nome-sem-acento>"
```

## 3. Escrever

Pergunte o que o guia manda perguntar (o assunto, para quem é e o pedido do fim), escreva as lâminas e **mostre o texto de todas para a pessoa aprovar**. Só depois grave o `carrossel.json` na pasta do carrossel, por cima do exemplo, com a marca e o visual do `marca-carrossel.json`. Foto que a pessoa mandar vai na pasta `fotos/` do carrossel.

## 4. Gerar e conferir

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/carrossel/carrossel.sh" gerar "<pasta-do-carrossel>"
```

Ele monta as lâminas e faz as conferências: os avisos do gerador, as margens e uma foto de cada lâmina. Resolva tudo o que ele apontar mexendo no `carrossel.json` e gere de novo, até ele responder "Conferido". Depois olhe a folha `snapshots/contact-sheet.jpg` (a primeira foto é a capa no primeiro quadro) e abra as fotos em que tiver dúvida.

Para a pessoa escolher o visual vendo, gere com o nome dele no fim (`escuro`, `limpo` ou `papel`) e mostre a capa de cada um:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/carrossel/carrossel.sh" gerar "<pasta-do-carrossel>" limpo
```

O visual escolhido vai no `carrossel.json`. Gere uma última vez sem o nome no fim.

## 5. Prévia

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/previa.sh" "<pasta-do-carrossel>"
```

Abra no painel do navegador o endereço da última linha. As lâminas passam uma depois da outra, na ordem. Espere a pessoa aprovar. Mudou alguma coisa? Mude no `carrossel.json`, gere de novo e a prévia atualiza.

## 6. Gravar e entregar

Só com a aprovação. Um carrossel de 8 lâminas leva de 1 a 3 minutos, conforme o computador.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/carrossel/carrossel.sh" gravar "<pasta-do-carrossel>" "<pasta-do-cliente>/<Mês>/Prontos/<nome>"
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/fechar_previa.sh" "<pasta-do-carrossel>"
```

Na pasta de entrega ficam `lamina-01.mp4`, `lamina-02.mp4`… (na ordem de postar) e a imagem `.png` de cada lâmina. Escreva ali o `legenda.txt`, como o guia ensina, e abra a primeira lâmina para a pessoa ver:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-cliente>/<Mês>/Prontos/<nome>/lamina-01.mp4"
```

Diga em poucas linhas onde está a pasta e como postar (está no fim do guia).
