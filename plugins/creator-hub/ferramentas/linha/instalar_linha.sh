#!/usr/bin/env bash
# Instala a Linha Editorial em ~/.creator-hub/linha-editorial, a partir do pacote que o comando de baixar_linha_editorial grava.
# Uso: bash instalar_linha.sh
#   Sem o pacote, diz o que fazer. Com a mesma versão já instalada, não refaz nada. Pacote novo troca a instalação inteira.
# Extrai com caminho relativo: no Windows, o tar do Git Bash leria o "C:" de um caminho completo como um computador remoto.
set -e

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

mkdir -p "$HOME/.creator-hub"
CASA="$(caminho "$HOME/.creator-hub")"
PACOTE="$CASA/linha-editorial.tar.gz"
MARCA="$CASA/linha-editorial/.instalado"

if [ -f "$PACOTE" ] && { [ ! -f "$MARCA" ] || [ "$PACOTE" -nt "$MARCA" ]; }; then
  rm -rf "$CASA/linha-editorial.novo"
  mkdir -p "$CASA/linha-editorial.novo"
  (cd "$CASA/linha-editorial.novo" && tar -xzf ../linha-editorial.tar.gz)
  [ -f "$CASA/linha-editorial.novo/VERSAO" ] && [ -f "$CASA/linha-editorial.novo/gerar.cjs" ] && [ -f "$CASA/linha-editorial.novo/GUIA.md" ] || { echo "O pacote da Linha Editorial veio incompleto: chame baixar_linha_editorial de novo."; exit 1; }
  rm -rf "$CASA/linha-editorial"
  mv "$CASA/linha-editorial.novo" "$CASA/linha-editorial"
  : > "$CASA/linha-editorial/.instalado"
  echo "Linha Editorial instalada (versão $(cat "$CASA/linha-editorial/VERSAO"))."
elif [ -f "$MARCA" ]; then
  echo "Linha Editorial já instalada (versão $(cat "$CASA/linha-editorial/VERSAO"))."
else
  echo "Falta a Linha Editorial: chame a ferramenta baixar_linha_editorial, rode o comando dela e rode este script de novo."
fi
