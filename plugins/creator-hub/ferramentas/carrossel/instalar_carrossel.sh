#!/usr/bin/env bash
# Instala o Carrossel Animado em ~/.creator-hub/carrossel-animado, a partir do pacote que o comando de baixar_carrossel grava.
# Uso: bash instalar_carrossel.sh
#   Sem o pacote, diz o que fazer. Com a mesma versão já instalada, não refaz nada. Pacote novo troca a instalação inteira.
# Extrai com caminho relativo: no Windows, o tar do Git Bash leria o "C:" de um caminho completo como um computador remoto.
set -e

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

mkdir -p "$HOME/.creator-hub"
CASA="$(caminho "$HOME/.creator-hub")"
PACOTE="$CASA/carrossel-animado.tar.gz"
MARCA="$CASA/carrossel-animado/.instalado"

if [ -f "$PACOTE" ] && { [ ! -f "$MARCA" ] || [ "$PACOTE" -nt "$MARCA" ]; }; then
  rm -rf "$CASA/carrossel-animado.novo"
  mkdir -p "$CASA/carrossel-animado.novo"
  (cd "$CASA/carrossel-animado.novo" && tar -xzf ../carrossel-animado.tar.gz)
  [ -f "$CASA/carrossel-animado.novo/VERSAO" ] && [ -f "$CASA/carrossel-animado.novo/gerar.cjs" ] || { echo "O pacote do Carrossel Animado veio incompleto: chame baixar_carrossel de novo."; exit 1; }
  rm -rf "$CASA/carrossel-animado"
  mv "$CASA/carrossel-animado.novo" "$CASA/carrossel-animado"
  : > "$CASA/carrossel-animado/.instalado"
  echo "Carrossel Animado instalado (versão $(cat "$CASA/carrossel-animado/VERSAO"))."
elif [ -f "$MARCA" ]; then
  echo "Carrossel Animado já instalado (versão $(cat "$CASA/carrossel-animado/VERSAO"))."
else
  echo "Falta o Carrossel Animado: chame a ferramenta baixar_carrossel, rode o comando dela e rode este script de novo."
fi
