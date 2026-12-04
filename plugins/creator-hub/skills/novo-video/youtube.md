# YouTube (vídeo deitado)

Vídeo longo, deitado (1920×1080), para o YouTube: aula, tutorial, vídeo de vendas, conversa para a câmera. A edição tira os erros e as pausas longas, põe cartelas nos momentos certos e entrega os capítulos para a descrição. Não há legenda palavra por palavra, tela de impacto, zoom nem marcação: no YouTube a pessoa assiste sentada, e o que segura é o ritmo da fala e a informação na hora certa.

Você não escreve o vídeo à mão. Você escreve dois arquivos, o `1-corte/takes.json` e o `2-legendas/cartelas.json`, e as ferramentas do kit fazem o resto.

Economize o uso do plano da pessoa: leia o `falas.txt` e o `palavras.txt` em partes, escreva cada arquivo inteiro uma vez e depois só faça edições pequenas.

## 1. Os trechos (takes.json)

O `falas.txt` lista cada frase do bruto. Num vídeo longo, quase tudo fica: o trabalho é achar o que sai.

- **Sai:** começo abandonado, frase dita duas vezes (fica a última tentativa completa), palavra solta antes de recomeçar, voz de quem grava (`fundo`), conversa de bastidor, silêncio longo de troca de cena, "corta", "de novo".
- **Fica:** todo o resto, na ordem em que foi gravado. Não reordene o vídeo nem corte ideia para encurtar, a não ser que a pessoa peça.
- Escreva **um take por bloco de fala boa**, do começo da primeira frase ao fim da última antes do próximo erro. Num vídeo de 40 min, isso dá algo entre 40 e 150 takes.
- Num bloco longo, **não escreva a `fala`**: a conferência usa o que a transcrição ouviu entre o início e o fim. Escreva a `fala` só em take curto, de uma frase.
- Em `parte`, ponha o assunto do bloco (o mesmo nome do capítulo, quando houver). Em `motivo`, diga o que saiu antes dele, como "tirei o começo abandonado".
- **Take colado na frase de antes:** se, no `falas.txt`, a frase que fica começa menos de 0,3 s depois do fim da que sai, ponha `"forcar_inicio": true` e o `inicio` no começo exato da primeira palavra (veja com o `ver_trecho.sh`). Sem isso, o corte volta um pouco para pegar o começo da fala e leva junto o fim da palavra de antes.
- Palavra de duração quase zero no meio do silêncio (como "Vamos lá." em 0,02 s, num trecho de -80 dB) é invenção da transcrição: não conte como fala.

```json
[{ "inicio": 12.3, "fim": 184.6, "parte": "abertura", "motivo": "do começo até a primeira troca de câmera" },
 { "inicio": 191.2, "fim": 402.9, "parte": "o que você precisa", "motivo": "tirei a primeira tentativa da explicação" }]
```

Pausas de 0,40 s ou mais viram 0,20 s, e o último trecho termina com respiro. Esse é o ritmo do YouTube: mais calmo que o dos Reels.

Antes de cortar, leia o texto inteiro dos takes escolhidos procurando frase repetida e começo abandonado. A transcrição costuma esconder a repetição: escreve a frase uma vez só e estica uma palavra por cima.

## 2. As cartelas (cartelas.json)

Depois do corte, o `palavras.txt` traz cada palavra no tempo do vídeo cortado. Use estes tempos, nunca os do bruto.

Cada cartela aparece no canto de baixo e some sozinha. Ela mostra o que a pessoa está dizendo naquela hora, para quem quer anotar ou copiar. O texto sai da fala: número, nome, comando e link só entram se a pessoa disse. Se faltar um dado, pergunte a ela.

| Tipo | Quando | Campos | Tempo na tela |
|---|---|---|---|
| `capitulo` | cada mudança de assunto; o primeiro logo depois da abertura | `titulo` (até 42 letras), `parte` opcional (até 36, como "Parte 1 · o básico") | 4 s (de 3 a 6) |
| `lista` | a pessoa enumera coisas ("você precisa de três coisas") | `rotulo`, `itens` (de 2 a 5, até 56 letras cada) | do primeiro ao último item falado, de 4 a 20 s |
| `passos` | um passo a passo em ordem | `rotulo`, `itens` numerados sozinhos | de 4 a 20 s |
| `dica` | um conselho ou um atalho | `rotulo`, `texto` (até 150) | de 4 a 14 s |
| `atencao` | um aviso, um erro comum | `rotulo`, `texto` | de 4 a 14 s |
| `comando` | um comando ou texto para copiar e colar | `rotulo`, `texto` (até 160), `nota` opcional, como "Está na descrição" | de 4 a 20 s |
| `link` | um site ou endereço que a pessoa falou | `rotulo`, `texto` (o endereço, até 60), `nota` opcional | de 4 a 14 s |

Toda cartela leva `ini` e `fim` em segundos. Só o `capitulo` pode ir sem `fim` (fica 4 s).

- **Quando entra:** no início da palavra que puxa o assunto, menos 0,1 s. Numa lista, entra no primeiro item e fica até o último item ser dito, mais 1,5 s.
- **Quantos:** um capítulo a cada mudança de assunto (de 4 a 12 num vídeo de 20 a 40 min) e, em média, uma cartela de informação a cada 1 ou 2 minutos. Sem cartela nos primeiros 15 s: a abertura é da pessoa.
- **Nunca dois ao mesmo tempo:** deixe pelo menos 0,3 s entre um e outro.
- **Lado:** a cartela fica no canto de baixo do lado contrário ao rosto. Olhe uma folha do `quadros.sh` antes: se a pessoa está à esquerda, use `"lado": "direita"`. Dá para mudar o lado de uma cartela só com `"lado"` dentro dele.
- **Texto curto:** o rótulo diz o assunto em poucas palavras; o texto e os itens usam as palavras da pessoa, enxugadas. Nada de frase inventada para vender.

```json
{
  "lado": "esquerda",
  "cartelas": [
    { "tipo": "capitulo", "parte": "Parte 1", "titulo": "Do que você precisa", "ini": 41.2 },
    { "tipo": "lista", "rotulo": "Do que você precisa", "itens": ["Um computador com chip M1 ou mais novo", "Espaço livre no disco"], "ini": 52.8, "fim": 66.0 },
    { "tipo": "comando", "rotulo": "Copie no Terminal", "texto": "brew install ffmpeg", "nota": "Está na descrição", "ini": 312.4, "fim": 322.0 }
  ]
}
```

Depois de escrever, rode o `youtube/cartelas.sh`. Ele confere o arquivo e diz o que ajustar. Olhe a `cartelas/folha.jpg`: cada cartela aparece sobre o quadro em que entra. Mude o `lado` da cartela que cobrir o rosto ou a tela que a pessoa está mostrando.

## 3. Capítulos e texto do YouTube

O `cartelas.sh` escreve o `capitulos.txt` a partir das cartelas de capítulo, começando em 0:00, como o YouTube pede. O YouTube só mostra os capítulos quando há pelo menos 3, cada um com pelo menos 10 s.

Escreva também o `2-legendas/youtube.txt`, para a pessoa colar no YouTube:

- 3 opções de título, com até 70 letras, com palavras da própria fala;
- a descrição: 2 ou 3 linhas sobre o que o vídeo ensina, os comandos e links das cartelas, e os capítulos no fim, copiados do `capitulos.txt`.

Não invente promessa, número nem resultado que a pessoa não disse.

## 4. Conferir

1. `youtube/cartelas.sh` sem nenhum ajuste pendente.
2. A `cartelas/folha.jpg`: nenhuma cartela sobre o rosto nem sobre o que a pessoa mostra.
3. Na prévia, assista à abertura, a 2 ou 3 cartelas e ao fim.
4. Faça no máximo 3 rodadas de ajuste. Se ainda faltar algo, mostre a prévia e diga à pessoa o que faltou.
