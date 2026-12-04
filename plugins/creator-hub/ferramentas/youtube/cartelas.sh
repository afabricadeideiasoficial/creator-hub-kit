#!/usr/bin/env bash
# Desenha as cartelas do cartelas.json, monta a prévia e os capítulos. Rode de novo a cada mudança no cartelas.json.
# Uso: bash cartelas.sh <pasta-do-video>
set -e
unset LC_ALL; export LC_NUMERIC=C
[ $# -eq 1 ] || { echo "Uso: bash cartelas.sh <pasta-do-video>"; exit 1; }
export PATH="$HOME/.creator-hub/bin:$PATH"
AQUI="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd -P; })"
[ -f "$1/2-legendas/cartelas.json" ] || { echo "Falta o cartelas.json: rode o preparar.sh do YouTube antes."; exit 1; }
node "$AQUI/cartelas.cjs" "$1/2-legendas"
