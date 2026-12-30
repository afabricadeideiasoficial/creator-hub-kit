---
name: fabrica
description: Menu do kit do Creator Hub. Mostra o que dá para pedir, onde ver os estilos (o catálogo), confere a instalação deste computador e explica como atualizar. Use quando a pessoa digitar /fabrica, pedir "menu", "o que dá pra fazer", "ajuda com o kit", "abre o catálogo", "quero ver os estilos", "confere a instalação" ou "atualiza o kit".
---

# Menu do kit

Fale em português simples.

## O que dá para pedir

| Pedido | O que acontece |
|---|---|
| "abre o catálogo" ou "quero ver os estilos" | o link da página "Exemplos de edição", na área de membros: o vídeo de cada estilo e o botão "Copiar o comando" |
| `/novo-video` ou "edita esse vídeo" | ficha, corte, legendas na marca, mapa de edição, prévia e render com a sua aprovação |
| "legenda esse vídeo" | o mesmo caminho, sem o corte, para vídeo já editado |
| `/estudio` ou "abre o estúdio" | abre a página do Estúdio de Reels: você escolhe um modelo de vídeo, cola o roteiro, recebe o plano de gravação e solta os vídeos para sair editado na sua marca |
| `/cortes` ou "extrai os cortes dessa gravação" | transforma uma gravação longa em vários vídeos curtos: acha os melhores momentos, você aprova e ele edita |
| `/plano-continuo` ou "faz um vídeo animado" | vídeo animado sobre uma narração sua, sem filmagem |
| `/mascote-3d` ou "cria meu mascote com essa selfie" | vídeo 3D de história "e se?" com o mascote do seu canal, criado por escolhas ou pela sua selfie (vendido à parte) |
| `/carrossel` ou "faz um carrossel animado sobre [assunto]" | carrossel de Instagram em que cada lâmina é um vídeo curto, na sua marca, com a legenda do post (vendido à parte) |
| `/linha-editorial` ou "monta minha linha editorial" | plano de 30 dias de posts para o Instagram, com a fala de cada Reels, o texto de cada slide e a legenda pronta, numa página e em PDF, para refazer quantas vezes quiser (vendida à parte) |
| `/cliente-novo` ou "muda as cores da minha marca" | cria ou ajusta a marca |
| "quais estilos eu tenho?" | a lista dos estilos prontos, dos que estão a caminho e dos seus |
| `/referencia` ou "quero editar nesse estilo" (com um vídeo ou um link) | copia o jeito de editar de um vídeo que você gosta e cria um estilo seu, para usar no `/novo-video` |
| "confere a instalação" | confere o que está instalado neste computador, sem instalar nada |
| "atualiza o kit" | instala a versão nova do kit, quando aparecer o aviso de versão nova |
| "deu erro" ou "não está funcionando" | confere a instalação e, se não resolver, mostra o caminho do suporte |

Para saber os estilos, chame `listar_estilos`. Os estilos que a pessoa criou com a `/referencia` ficam em `~/Edicoes/Estilos/`, um por pasta: procure os `estilo.md` com a busca de arquivos.

## Abrir o catálogo

O catálogo de quem tem o Creator Hub fica na área de membros, na página "Exemplos de edição": https://app.creatorflowia.com/membros#exemplos

Mande esse link para a pessoa. Ela entra com o e-mail da compra. Lá cada estilo tem um vídeo de exemplo e o botão "Copiar o comando". A pessoa copia, volta para esta conversa e cola o comando junto com o vídeo bruto: arrastando o vídeo para cá ou escrevendo onde ele está. O comando traz o nome da skill e o do estilo (por exemplo, `novo-video estilo: dinamico` ou `plano-continuo estilo: editorial`): siga essa skill, nesse estilo.

O catálogo não fica neste computador: não procure arquivo de catálogo nem abra página local. Se a pessoa quiser a lista só em texto, chame `listar_estilos`. Os estilos que ela mesma criou com a `/referencia` não aparecem na área de membros: estão em `~/Edicoes/Estilos/`.

## Conferir a instalação

Confira, sem instalar nada:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/ferramentas/conferir_instalacao.sh"
```

Depois chame `listar_estilos`. Se ela responder, a assinatura e o conector estão certos. Se o script disser que falta algo, rode você mesmo a instalação de novo, como em "Atualizar".

Não investigue a instalação além disso: nada de listar pastas nem de ler `~/.claude/plugins`. Cada comando próprio abre uma janela de permissão para a pessoa. Se o script e a ferramenta responderam, a instalação está certa. Se algo ainda parecer errado, diga isso à pessoa e indique o suporte.

## Atualizar

Os estilos e os motores ficam no servidor e chegam sozinhos. As instruções do kit mudam de vez em quando, e o kit avisa no começo da sessão quando sai uma versão nova. Para atualizar, rode a instalação de novo, que só refaz o que mudou.

Rode o comando nesta sessão, se puder. Se o app pedir permissão, explique que é a atualização do kit.

- no Mac:

```bash
curl -fsSL https://raw.githubusercontent.com/afabricadeideiasoficial/creator-hub-kit/main/instalador/instalar.sh | zsh
```

- no Windows:

```bash
powershell -NoProfile -Command "irm https://raw.githubusercontent.com/afabricadeideiasoficial/creator-hub-kit/main/instalador/instalar.ps1 | iex"
```

Depois, peça para a pessoa abrir uma sessão nova.

Se você não for rodar o comando aqui, ou se ele for bloqueado, dê o caminho para a pessoa rodar sozinha. Fora do Claude, o instalador acha o programa que vem dentro do app do Claude e liga o plugin do mesmo jeito.

- **No Windows:** abrir o menu Iniciar, escrever PowerShell e clicar em Windows PowerShell, do jeito normal (sem "Executar como administrador"). Colar com Ctrl + V e apertar Enter:

```
irm https://raw.githubusercontent.com/afabricadeideiasoficial/creator-hub-kit/main/instalador/instalar.ps1 | iex
```

- **No Mac:** apertar ⌘ + espaço, escrever Terminal e apertar Enter. Colar com ⌘V e apertar Enter:

```
curl -fsSL https://raw.githubusercontent.com/afabricadeideiasoficial/creator-hub-kit/main/instalador/instalar.sh | zsh
```

Não pede senha. A pessoa espera aparecer "Tudo pronto" e abre uma sessão nova do Claude na pasta `Edicoes`. Se aparecer "não achei o programa do Claude", ela manda uma mensagem qualquer numa sessão do app, espera a resposta e cola o comando de novo.

## Problemas

- **"Deu erro" ou "não está funcionando":** confira a instalação, como em "Conferir a instalação", e conte o resultado em palavras simples. Se falta algo, rode a instalação de novo. Se o aviso diz que falta o Git, quem instala é a pessoa, pelo endereço que o aviso mostra: rodar a instalação de novo não resolve essa parte.
- **O conector pede login ou diz "token expirado":** digite `/mcp` e escolha `fabrica`, aqui mesmo nesta sessão do app, sem abrir terminal. Não use `/login`.
- **"O Creator Hub não está ativo":** a mensagem traz o link para renovar.
- **Ainda não deu certo:** use o botão de suporte da área de membros.
