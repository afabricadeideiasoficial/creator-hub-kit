---
name: linha-editorial
description: Monta a linha editorial de 30 dias do Instagram de uma pessoa, ou de um cliente dela, com o posicionamento, os quadros, o calendário e os 30 posts completos (a fala de cada Reels, o texto de cada slide e de cada story, a legenda pronta e a dica de gravação), e entrega numa página e em PDF. Faz as perguntas em cartões, mostra o mês para aprovar e deixa trocar um dia, refazer uma semana ou fazer o mês seguinte quantas vezes a pessoa quiser. Use quando a pessoa digitar /linha-editorial ou pedir "linha editorial", "plano de conteúdo", "calendário de posts", "30 dias de conteúdo", "o que postar este mês", "troca o dia 12 da linha" ou "faz a linha do mês que vem".
---

# Linha editorial de 30 dias

Um plano de conteúdo de 30 dias para o Instagram, pronto para gravar e postar, numa página e em PDF. Tudo é escrito neste chat e montado neste computador: nenhuma resposta sai dele, nada aqui gasta crédito de outro serviço, e a pessoa pode refazer e ajustar quantas vezes quiser.

Quem usa isto nem sempre é técnico. Fale em português simples e mostre as escolhas em cartões. Nunca peça para a pessoa escrever um prompt nem abrir o Terminal.

Rode o comando que a ferramenta devolve exatamente como veio, sem acrescentar nada a ele. Ele vale 10 minutos e uma vez só: se o `curl` responder que o pedido não existe ou venceu, chame a ferramenta de novo. Para conferir e gerar, use só os scripts do kit, e não comandos próprios.

Se uma ferramenta do kit disser que o Creator Hub não está ativo ou que a Linha Editorial não está liberada, mostre a mensagem e pare. Se o Claude pedir login no conector, diga para a pessoa digitar `/mcp` e escolher `fabrica`.

## 1. Instalar

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/linha/instalar_linha.sh"
```

Se ele disser que falta, chame `baixar_linha_editorial`, rode o comando que ela devolver e rode o script de novo.

Se a ferramenta `baixar_linha_editorial` não existir neste Claude, peça para a pessoa fechar e abrir o app e tentar de novo. Não monte a linha de outro jeito.

Depois **leia o guia inteiro**: `~/.creator-hub/linha-editorial/GUIA.md`. Ele é o método: o que perguntar, como pensar o mês, como escrever cada formato, as regras e as conferências. O `exemplo/linha.json` da mesma pasta é uma linha completa: leia antes de escrever a sua.

## 2. A pasta

A linha fica na pasta do cliente, em `~/Edicoes/<Cliente>/linha-editorial/`. "Cliente" pode ser a própria pessoa. Se a pasta ainda não existe, crie.

- `respostas.json`: o que a pessoa respondeu, com as palavras dela. Serve para os próximos meses.
- `ja-postados.txt`: os títulos dos meses anteriores, um por linha, para não repetir.
- `<ano>-<mês>/linha.json`: a linha de cada mês, numa pasta só dela (por exemplo `2027-02/`).

Se já existe o `respostas.json`, mostre um resumo curto e pergunte só o que mudou e quando começa o mês novo.

## 3. Perguntar

Pergunte o que o guia manda, nos quatro blocos, um por mensagem, com cartões onde ele indica. Se a pessoa colou um briefing, o texto do site ou a bio, tire as respostas dali e pergunte só o que falta. Grave o `respostas.json`.

Se a pessoa não sabe o código da cor da marca e tem o logo ou um print do perfil, tire a cor com `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/cor_da_imagem.sh" "<imagem>"`.

## 4. O mês, para aprovar

Pense o mês como o guia ensina e **mostre no chat, antes de escrever os posts**: a frase de apresentação, o assunto de cada semana e a tabela dos 30 dias (dia, formato, título e o que o post pede no fim). Pergunte se é isso ou o que ela quer trocar. Só siga com o ok.

## 5. Escrever

Escreva os 30 posts, uma semana por vez, e grave o `linha.json` na pasta do mês a cada semana. Ao terminar, releia os 30 temas procurando ideia repetida e leia cada fala em voz alta, como o guia pede.

## 6. Conferir e gerar

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/linha/linha.sh" gerar "<pasta-do-mês>"
```

Ele confere o `linha.json` e, sem erro, monta a página e o PDF na mesma pasta. Resolva tudo o que ele apontar em "Para corrigir" mexendo no `linha.json` e gere de novo. Os avisos não barram, mas resolva os que fizerem sentido. Se ele disser que uma folha passou do tamanho da página, encurte o texto daquele dia.

Para só conferir, sem gerar:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/linha/linha.sh" conferir "<pasta-do-mês>"
```

## 7. Entregar

Abra a página para a pessoa ver:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-mês>/linha-editorial.html"
```

Diga em poucas linhas onde está a pasta, que o PDF está nela (é o arquivo para mandar a um cliente ou imprimir) e que a página tem um botão para copiar cada legenda. Se sobrou algum trecho [entre colchetes], diga quais são: são dados que só ela tem e que precisam ser trocados antes de postar.

Acrescente os títulos deste mês ao `ja-postados.txt`.

## 8. Depois

A pessoa pode pedir o que quiser, quantas vezes quiser: "troca o dia 12", "refaz a semana 3 mais leve", "tira os stories", "faz o mês que vem". Mude o `linha.json` (ou comece a pasta do mês novo), gere de novo e abra a página.
