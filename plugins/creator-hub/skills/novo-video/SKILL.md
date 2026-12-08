---
name: novo-video
description: Começa a edição de um vídeo com o kit do Creator Hub. Mostra a ficha do vídeo, corta o bruto, escreve as legendas na marca da pessoa, monta o mapa de edição, abre a prévia e só renderiza com aprovação. Use quando a pessoa digitar /novo-video, colar "/novo-video estilo: <estilo>" vindo da vitrine ou da skill referencia, disser que tem vídeo novo ou pedir para legendar ou editar um vídeo.
---

# Novo vídeo

Quem usa isto nem sempre é técnico. Fale em português simples e mostre as escolhas em cartões. Nunca peça para a pessoa escrever um prompt nem abrir o Terminal.

Se a pasta do vídeo já tem `project.md`, leia o "Estado atual" e continue de onde parou. Não refaça a ficha.

Se a pessoa quer vários vídeos de uma gravação longa, como um bate-papo, um podcast ou uma aula, use a skill `cortes`. Se ela quer um vídeo longo e deitado para o YouTube, use o estilo YouTube e siga "YouTube (vídeo deitado)". Se o bruto tem mais de 10 minutos e a pessoa não disse o que quer, pergunte se é um vídeo longo para o YouTube ou vários cortes.

Para mostrar um arquivo à pessoa, rode `abrir.sh`, que abre o arquivo sozinho, e cite o caminho completo que ele mostrar. Nunca escreva link para o arquivo, como `[mapa](../mapa.html)`: o app procura o link a partir da pasta da sessão, e ele quebra.

Se uma ferramenta do kit disser que o Creator Hub não está ativo, mostre a mensagem com o link e pare. Se o Claude pedir login no conector, diga para a pessoa digitar `/mcp` e escolher `fabrica`.

## 1. Achar o vídeo

- Se a pessoa disse qual, use esse.
- Senão, procure em `~/Edicoes/*/*/Brutos/` os vídeos que ainda não têm pasta de projeto. Se houver mais de um, pergunte qual na ficha.
- Se não houver nenhum, explique onde colocar: `~/Edicoes/<Cliente>/<Mês>/Brutos/`, com o mês em português e maiúscula.
- Se o cliente ainda não tem pasta em `~/Edicoes`, ou se a pasta não tem `marca.json`, use a skill `cliente-novo` antes de continuar.
- A pasta `~/Edicoes/Estilos` guarda os estilos próprios da pessoa: não é cliente.
- A pasta `~/Edicoes/Estudio` guarda os pedidos da página do Estúdio: não é cliente.

## 2. A ficha

Chame `listar_estilos`. Procure também, com a busca de arquivos, os estilos próprios da pessoa, criados com a skill `referencia`: cada `~/Edicoes/Estilos/<id>/estilo.md`, com o nome, o resumo e o "quandoUsar" no cabeçalho. Depois faça uma única chamada de `AskUserQuestion`, pulando o que já estiver respondido:

| Pergunta | Opções |
|---|---|
| Cliente | as pastas de cliente em `~/Edicoes` |
| Tipo de edição | Edição completa (bruto: corte, legenda e mapa de edição) · Só legenda (vídeo já editado) |
| Estilo | os estilos prontos, com o nome e o resumo que a ferramenta devolveu, o Padrão da marca primeiro como recomendado. Os estilos próprios entram com "(seu)" depois do nome |
| Música (na edição completa) | Sem música · Vou escolher um arquivo. A música é da pessoa: peça o caminho do arquivo |
| Cor (na edição completa) | Vídeo normal (celular ou câmera sem LOG), recomendado · Gravei em LOG: Sony S-Log3 · Panasonic V-Log · iPhone Apple Log |

Estilo marcado "com receita" só serve para edição completa: logo depois da ficha, chame `ler_receita` com o id dele. O estilo YouTube não tem receita: segue a seção "YouTube (vídeo deitado)" do começo ao fim, e não "Edição completa". Se a resposta disser que o estilo ainda não liberou, mostre a data e ofereça outro estilo. Guarde a receita: ela vale até o fim do vídeo.

O estilo próprio também é um estilo com receita: chame `ler_receita` com `estilo: "estilo-proprio"` e leia o `estilo.md` dele inteiro. Nos scripts, o `<id-do-estilo>` dele é `estilo-proprio`, e a `<pasta-do-estilo>` é o caminho completo de `~/Edicoes/Estilos/<id>`. Se a pessoa colou "/novo-video estilo: <id>" e o id não está na lista da ferramenta, procure-o na pasta `Estilos`.

Só use estilos que a ferramenta listou como prontos ou os estilos próprios da pasta `Estilos`. Se a pessoa pedir um estilo que está "a caminho", diga que ainda não chegou ao kit dela. Aqui entram só os estilos com a pessoa na tela: para um estilo marcado como vídeo animado, use a skill `plano-continuo`.

Crie a pasta do vídeo em `~/Edicoes/<Cliente>/<Mês>/<nome-sem-acento>/`. Escreva `project.md` nela, começando por "Estado atual", e atualize a cada etapa.

Na edição completa, confira os efeitos sonoros, que trazem o clique de câmera das legendas:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/instalar_efeitos.sh"
```

Se ele disser que faltam, chame `baixar_efeitos`, rode o comando que ela devolver e rode este script de novo.

Rode os comandos que as ferramentas devolvem exatamente como vieram, na pasta indicada, sem acrescentar nada a eles. Cada comando de ferramenta vale 10 minutos e uma vez só. Se o `curl` responder que o pedido não existe ou venceu, ou der erro 404, chame a mesma ferramenta de novo e rode o comando novo: acontece quando a edição fica parada. Edite os arquivos com a sua ferramenta de edição, nunca com um script: script pede permissão à pessoa a cada vez. Nunca escreva à mão um arquivo que uma ferramenta gera.

**Para conferir, use só os scripts do kit.** Não rode comandos próprios, como `ls`, `cat`, `grep`, `tail`, `ffmpeg`, `ffprobe` ou `node`: cada um abre uma janela de permissão para a pessoa, e os scripts do kit não abrem.

| Para saber | Rode |
|---|---|
| duração, tamanho e como está a imagem de um vídeo | `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/quadros.sh" "<video>" "<pasta-do-video>/quadros/<nome>.jpg"` e olhe o jpg |
| palavras, tempos e volume do bruto | `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/ver_trecho.sh" "<pasta-do-video>" 3.9-5.4`, ou sem trechos para ver todas as palavras |
| como a legenda fica num instante | `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/plano/fotos.sh" "<pasta-do-video>/2-legendas" "1.2,3.4"` e olhe as fotos de `2-legendas/snapshots` |
| se a tela da prévia alterou a edição | `bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/conferir_comp.sh" "<pasta-do-video>/2-legendas"` |

Rode cada script sozinho, sem variável antes e sem `|`, `;` ou `&&`: comando encadeado também abre janela. Para ver o que há numa pasta, use a sua ferramenta de busca de arquivos. Para ler um arquivo ou a saída de um comando em segundo plano, use a sua ferramenta de leitura de arquivos. Nunca clique na tela da prévia para conferir: um clique na linha do tempo muda a edição. Se faltar uma informação que esses scripts não dão, diga isso à pessoa em vez de improvisar.

## 3. Edição completa

Vá até o fim destes passos e depois siga para "Mapa, prévia e render". Num estilo com receita ou próprio, vá só até "Conferir o corte e preparar as legendas" e siga para "Estilo com receita".

**Preparar o bruto.** A primeira transcrição do computador baixa o modelo e pode demorar. Avise antes.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/preparar_corte.sh" "<bruto>" "<pasta-do-video>" "<pasta-do-cliente>" "<id-do-estilo>"
```

**Corrigir a cor.** Só se a pessoa gravou em LOG. Use `slog3`, `vlog` ou `applelog`:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/cor/preparar_cor.sh" "<pasta-do-video>" "<entrada>"
```

Olhe `1-corte/cor-comparacao.jpg` e abra o arquivo para a pessoa:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-video>/1-corte/cor-comparacao.jpg"
```

A S-Log3 foi conferida com vídeo real; V-Log e Apple Log seguem a fórmula do fabricante e ainda não foram testadas com vídeo de câmera, então peça atenção à comparação. Se o rosto ficar escuro, rode de novo com `--exposicao 0.5` ou `--exposicao 1`, porque o ajuste é na exposição. Se a pessoa tiver uma LUT dela, acrescente `--look "<arquivo.cube>" --look-espera rec709 --intensidade 0.5`. Siga quando ela aprovar.

**Escolher os takes.** Chame `analisar_falas` e rode o comando na pasta `1-corte`. Leia o `falas.txt` inteiro e escreva o `takes.json` no formato que o comando mostrou.

- Não use fala marcada como `fundo`: costuma ser a voz de quem está gravando. Confira as marcadas como `duvida` pelo contexto.
- Entre tentativas da mesma frase, prefira a mais completa e firme. A última costuma ser a melhor.
- Se a gravação acaba no meio de uma fala, não use esse take.
- A ordem do `takes.json` é a ordem do vídeo final.

**Cortar.** Chame `decidir_cortes` e rode o comando na pasta `1-corte`. Leia os avisos: se apontarem algum problema, ajuste o `takes.json`, chame a ferramenta de novo e rode o novo comando. Depois:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/cortar.sh" "<pasta-do-video>"
```

**Conferir o corte e preparar as legendas.** Sem música, omita o último argumento:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/preparar_depois_do_corte.sh" "<pasta-do-video>" "<pasta-do-cliente>" "<id-do-estilo>" "<arquivo-da-musica>"
```

O script termina com a conferência das palavras, que compara as falas do `takes.json` com o que a transcrição ouviu no corte. Leia essa conferência. Se ela apontar uma diferença:

- Se faltou uma palavra no começo de um trecho, use `"forcar_inicio": true` nesse take. Se faltou no fim, aumente o `fim`.
- Se uma palavra saiu partida ou trocada, como `era "esse", ouvi "o"`, ponha a pausa daquele ponto em `"nao_cortar"` nesse take. Se for o começo do take, use `"forcar_inicio": true`.
- Se sobrou voz de bastidor, encurte o take.

Nesses casos, volte a "Cortar". Se a diferença for só outra grafia de um nome, siga. Se você mudou um take de propósito, atualize a `fala` dele.

**Roteiro.** Chame `rascunhar_roteiro` e rode o comando na pasta `2-legendas`, uma vez só por vídeo. Revise como em "Revisar o roteiro".

**Gerar.** Chame `gerar_legendas` com `modo: "com-video"` e rode o comando na pasta `2-legendas`.

- Se ele mostrar um erro, corrija o roteiro e rode o mesmo comando de novo.
- Se ele mostrar uma conferência com ajustes, corrija o roteiro e chame `gerar_legendas` de novo, porque o pedido já fechou.

Só use tela de impacto em frase de virada e quando a pessoa não estiver mostrando nada com as mãos.

Confira a margem e corrija o que sair dela:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/medir_margens.sh" "<pasta-do-video>/2-legendas"
```

## YouTube (vídeo deitado)

Para o estilo `youtube`: vídeo longo e deitado, com cartelas e capítulos, sem legenda palavra por palavra. Antes de começar, leia inteiro o `youtube.md` desta skill (na mesma pasta deste arquivo): ele diz como escolher os trechos e as cartelas. Aqui estão os comandos. Na ficha, recomende "Sem música": num vídeo longo, música por baixo cansa.

**Comandos demorados.** Num vídeo longo, o preparo, o corte e o render levam vários minutos. Rode esses scripts em segundo plano (`run_in_background`) e espere o aviso de que terminaram: em primeiro plano, o comando para depois de 10 minutos. Avise a pessoa do tempo antes de cada um. Não fique conferindo a saída enquanto roda.

**Preparar o bruto** (em segundo plano). A transcrição de uma gravação de 40 minutos leva alguns minutos num Mac com chip M; num computador sem placa de vídeo, bem mais.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/preparar_corte.sh" "<bruto>" "<pasta-do-video>" "<pasta-do-cliente>" youtube
```

Se a pessoa gravou em LOG, corrija a cor como em "Edição completa".

**Escolher os trechos.** Chame `analisar_falas` e rode o comando na pasta `1-corte`. Leia o `falas.txt` em partes e escreva o `takes.json` como o `youtube.md` manda: um take por bloco de fala boa, sem os erros.

**Cortar** (em segundo plano). Chame `decidir_cortes` e rode o comando na pasta `1-corte`. Leia os avisos e ajuste o `takes.json` se precisar. Depois:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/cortar.sh" "<pasta-do-video>"
```

**Conferir o corte** (em segundo plano). Sem música, omita o último argumento:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/preparar_depois_do_corte.sh" "<pasta-do-video>" "<pasta-do-cliente>" youtube "<arquivo-da-musica>"
```

Leia a conferência das palavras e corrija como em "Edição completa". Depois:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/youtube/preparar.sh" "<pasta-do-video>"
```

Se ele avisar que o vídeo está em pé, diga à pessoa que no YouTube ele sai com faixas pretas e ofereça um estilo de Reels.

**Cartelas.** Veja de que lado está o rosto numa folha do `quadros.sh`. Escreva o `2-legendas/cartelas.json` seguindo o `youtube.md`, a partir do `palavras.txt`, e rode:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/youtube/cartelas.sh" "<pasta-do-video>"
```

Corrija o que ele listar e rode de novo. Olhe a `2-legendas/cartelas/folha.jpg`. Escreva o `2-legendas/youtube.txt` como o `youtube.md` manda.

**Prévia.**

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/previa.sh" "<pasta-do-video>/2-legendas"
```

Abra no painel do navegador o endereço da última linha. Diga em 3 ou 4 linhas o que entrou no vídeo (quanto ele durava e quanto dura agora, quantas cartelas e capítulos) e que basta apertar o play, ignorando os outros botões da tela. Cada ajuste entra no `cartelas.json` ou no `takes.json`, nunca na tela da prévia: rode o `cartelas.sh` de novo e a página recarrega sozinha. Mudança nos trechos volta a "Cortar".

**Render** (em segundo plano). Só com a aprovação:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/youtube/renderizar.sh" "<pasta-do-video>" "<pasta-do-cliente>/<Mês>/Prontos/<nome>.mp4"
```

Confira as linhas de duração, volume e último quadro no fim da saída. Abra o vídeo e o texto do YouTube para a pessoa:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-cliente>/<Mês>/Prontos/<nome>.mp4"
```

Atualize o `project.md` e diga o caminho completo do vídeo, dos capítulos e do texto do YouTube. O bruto nunca é alterado.

## 4. Só legenda

Vá até o fim destes passos e depois siga para "Prévia e render do só legenda".

**Preparar.** A primeira transcrição do computador baixa o modelo e pode demorar. Avise antes.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/preparar_legenda.sh" "<video>" "<pasta-do-video>" "<pasta-do-cliente>" "<id-do-estilo>"
```

**Roteiro.** Chame `rascunhar_roteiro` e rode o comando na pasta `2-legendas`, uma vez só por vídeo. Revise como em "Revisar o roteiro".

**Gerar.** Chame `gerar_legendas` com `modo: "so-legenda"` e rode o comando na pasta `2-legendas`.

- Se ele mostrar um erro, corrija o roteiro e rode o mesmo comando de novo.
- Se ele mostrar uma conferência com ajustes, corrija o roteiro e chame `gerar_legendas` de novo, porque o pedido já fechou.

Confira a margem e corrija o que sair dela:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/medir_margens.sh" "<pasta-do-video>/2-legendas"
```

## Estilo com receita

Neste caminho não há roteiro, gerador nem mapa: quem escreve o vídeo é você, seguindo a receita.

**Preparar.**

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/receita/preparar_receita.sh" "<pasta-do-video>"
```

Num estilo próprio, rode este no lugar dele. Ele faz o mesmo preparo, lista as fontes que o vídeo pode usar e traz os efeitos sonoros que o estilo pede:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/referencia/preparar_estilo.sh" "<pasta-do-video>" "<pasta-do-estilo>"
```

**Planejar.** Faça o plano que a receita pede e mostre à pessoa, em 3 ou 4 linhas, o que vai acontecer no vídeo. Espere ela aprovar antes de escrever.

**Escrever.** Escreva `2-legendas/index.html` seguindo a receita. Depois disso, só edições pequenas. Se uma cena usa um quadro do vídeo, tire o quadro assim:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/receita/quadro.sh" "<pasta-do-video>/2-legendas" "<segundos>"
```

**Conferir.** Confira a margem e olhe as fotos, como a receita manda:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/medir_margens.sh" "<pasta-do-video>/2-legendas"
```

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/plano/fotos.sh" "<pasta-do-video>/2-legendas" "<tempos separados por vírgula>"
```

Depois siga para "Prévia" e "Render" em "Mapa, prévia e render", sem o mapa.

Num estilo próprio, o ajuste que a pessoa pede e que vale para todo vídeo do estilo entra também no `estilo.md`, como a receita manda. Depois do primeiro vídeo pronto nesse estilo, ofereça trocar a capa do estilo por um quadro do vídeo:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/referencia/capa.sh" "<video-pronto>" "<segundos>" "<pasta-do-estilo>"
```

## Revisar o roteiro

Siga as instruções do topo do `roteiro-legendas.txt` e as metas que o comando mostrou.

- Corrija a grafia só onde o Whisper errou um nome: as palavras precisam continuar as mesmas e na mesma ordem do `transcript.json`. Nomes recorrentes vão em `correcoes` no `marca.json` do cliente; depois disso, rode o preparo de novo.
- Escolha os destaques pelo sentido da frase: a palavra que a pessoa enfatiza, o número, o conceito.
- Ponha as marcações em palavras seguidas de pausa, nunca na frase de abertura colada na seguinte.
- Toda tela de impacto leva uma palavra grande: `>> frase curta / **PALAVRA**`. Sem ela, a tela sai com letra pequena e sem as letras entrando uma a uma.
- Se ouvir no texto a voz de quem está gravando ("de novo", "boa", instruções), comece essa linha com `~`.

## Mapa, prévia e render

**Mapa.** Escreva `2-legendas/mapa.json`:

```json
{ "titulo": "<título>", "cliente": "<cliente>", "video": "2-legendas/assets/video.mp4", "notas": [] }
```

Em `notas`, ponha as decisões que não estão na comp, como a música escolhida: `{ "t": 0, "tipo": "musica", "o_que": "<música>", "por_que": "<motivo>" }`. Sem música, não escreva nota de música. Chame `montar_mapa` e rode o comando na pasta `2-legendas`. Se um motivo sair genérico, troque em `ajustes`, como o comando mostra, e rode de novo.

Abra o mapa para a pessoa:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-video>/mapa.html"
```

Diga que o vídeo do mapa mostra só o corte, ainda sem legendas e efeitos, e que eles aparecem na prévia. Explique em 3 ou 4 linhas o que vai acontecer no vídeo e peça a aprovação para abrir a prévia, ou os ajustes que ela quiser, como "no 0:23 tira o zoom". A cada ajuste, atualize o roteiro, gere de novo e monte o mapa de novo. Depois de gerar de novo por causa de um ajuste na prévia, a página recarrega sozinha.

**Prévia.**

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/previa.sh" "<pasta-do-video>/2-legendas"
```

Abra no painel do navegador o endereço que o script mostrar na última linha: ele muda quando já há outra prévia aberta. Diga que basta apertar o play, ignorando os outros botões da tela. Espere a pessoa aprovar.

**Render.** Só com a aprovação:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/renderizar.sh" "<pasta-do-video>" "<pasta-do-cliente>/<Mês>/Prontos/<nome>.mp4"
```

Confira as linhas de duração, volume e último quadro no fim da saída. Depois abra o vídeo para a pessoa:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<pasta-do-cliente>/<Mês>/Prontos/<nome>.mp4"
```

Atualize o `project.md` e diga em uma linha o caminho completo do arquivo. O bruto nunca é alterado.

## Prévia e render do só legenda

**Prévia.** Para a pessoa ver a legenda sobre o vídeo, chame `gerar_legendas` com `modo: "com-video"` e rode o comando. Ignore a conferência desse resultado, porque ela já foi feita. Depois:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/previa.sh" "<pasta-do-video>/2-legendas"
```

Abra no painel do navegador o endereço que o script mostrar na última linha: ele muda quando já há outra prévia aberta. Diga em 2 ou 3 linhas o que entrou no vídeo e que basta apertar o play, ignorando os outros botões da tela. Espere a pessoa aprovar ou pedir ajustes. A cada ajuste, volte a "Gerar".

**Render.** Só com a aprovação. Chame `gerar_legendas` com `modo: "so-legenda"`, rode o comando e depois:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/legendar.sh" "<pasta-do-video>"
```

Confira as linhas de duração e do último quadro no fim da saída. Depois abra o vídeo para a pessoa, com o caminho da linha "Pronto":

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/abrir.sh" "<arquivo-pronto>"
```

Atualize o `project.md` e diga em uma linha o caminho completo do arquivo. O vídeo original nunca é alterado.
