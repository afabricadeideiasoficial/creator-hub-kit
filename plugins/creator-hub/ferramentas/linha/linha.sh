#!/usr/bin/env bash
# As ferramentas da Linha Editorial, a partir do pacote instalado em ~/.creator-hub/linha-editorial (bash instalar_linha.sh).
# Uso: bash linha.sh <comando> <pasta-da-linha>
#   conferir <pasta-da-linha>   confere o linha.json: dias, formatos, fechos repetidos, palavras proibidas, tamanho dos textos
#   gerar <pasta-da-linha>      confere e monta a página (linha-editorial.html) e o PDF, na mesma pasta
# Tudo roda neste computador: nenhuma resposta nem texto da linha sai dele.
set -e

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

KIT_CASA="$(caminho "$HOME")/.creator-hub"
# PATH pelo $HOME: no Git Bash ele vem como /c/Users/...; a forma C:/ do caminho() quebraria no ":" do PATH.
export PATH="$HOME/.creator-hub/bin:$PATH"
M="$KIT_CASA/linha-editorial"
command -v node > /dev/null 2>&1 || { echo "O kit não está instalado neste computador. Rode o instalador do Creator Hub."; exit 1; }
[ -f "$M/VERSAO" ] || { echo "Falta a Linha Editorial: chame a ferramenta baixar_linha_editorial, rode o comando dela e depois bash instalar_linha.sh."; exit 1; }

COMANDO="${1:-}"
[ $# -gt 0 ] && shift

case "$COMANDO" in
  conferir | gerar)
    [ $# -eq 1 ] || { echo "Uso: bash linha.sh $COMANDO <pasta-da-linha>"; exit 1; }
    [ -d "$1" ] || { echo "Não encontrei a pasta: $1"; exit 1; }
    V="$(caminho "$1")"
    [ -f "$V/linha.json" ] || { echo "Falta o linha.json em $V. Escreva a linha, como o guia ensina, antes de $COMANDO."; exit 1; }
    # O navegador escondido do kit faz o PDF. Sem ele, a página sai do mesmo jeito e o gerador avisa.
    export LINHA_NODE_MODULES="$KIT_CASA/pacotes/node_modules"
    node "$M/$COMANDO.cjs" "$V"
    ;;
  *)
    echo "Uso: bash linha.sh <conferir|gerar> <pasta-da-linha>"
    exit 1
    ;;
esac
