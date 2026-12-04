#!/usr/bin/env bash
# Prepara a pasta do vídeo de YouTube para escrever as cartelas. Roda depois do preparar_depois_do_corte.sh.
# Uso: bash preparar.sh <pasta-do-video>
#   - escreve 2-legendas/palavras.txt, com a duração, os cortes, a cor de destaque e cada palavra no tempo do vídeo cortado
#   - copia as fontes das cartelas
#   - deixa um cartelas.json de exemplo, se ainda não houver um
#   - mostra o tamanho do vídeo: o YouTube pede vídeo deitado
# No Windows (Git Bash), os programas terminam a linha com \r: por isso o tr -d '\r' em cada resposta.
set -e
unset LC_ALL; export LC_NUMERIC=C
[ $# -eq 1 ] || { echo "Uso: bash preparar.sh <pasta-do-video>"; exit 1; }

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

# PATH pelo $HOME: no Git Bash ele vem como /c/Users/...; a forma C:/ do caminho() quebraria no ":" do PATH.
export PATH="$HOME/.creator-hub/bin:$PATH"
AQUI="$(caminho "$(dirname "$0")")"
FERRAMENTAS="$(caminho "$AQUI/..")"
[ -f "$1/2-legendas/video.json" ] && [ -f "$1/2-legendas/transcript.json" ] || { echo "Falta preparar o vídeo cortado: rode o preparar_depois_do_corte.sh antes."; exit 1; }
L="$(caminho "$1/2-legendas")"

mkdir -p "$L/assets/fonts"
cp "$FERRAMENTAS/receita/fontes/Poppins-Medium.ttf" "$FERRAMENTAS/receita/fontes/Poppins-SemiBold.ttf" "$FERRAMENTAS/receita/fontes/Poppins-Bold.ttf" "$L/assets/fonts/"
# O medidor de margens dos Reels não vale aqui: as cartelas têm a conferência delas no cartelas.cjs.
rm -f "$L/medir_margens.cjs"

node "$FERRAMENTAS/receita/escrever_palavras.cjs" "$L"

if [ ! -f "$L/cartelas.json" ]; then
  cat > "$L/cartelas.json" <<'JSON'
{
  "lado": "esquerda",
  "cartelas": []
}
JSON
fi

LARGURA=$(node "$FERRAMENTAS/ler_trilha.cjs" "$L/assets/video.mp4" v:0 width | tr -d '\r')
ALTURA=$(node "$FERRAMENTAS/ler_trilha.cjs" "$L/assets/video.mp4" v:0 height | tr -d '\r')
DUR=$(node -p 'require(process.argv[1]).dur' "$L/video.json" | tr -d '\r')
echo "Vídeo cortado: ${LARGURA}x${ALTURA}, $(node -p 'const s=Math.round(+process.argv[1]);`${Math.floor(s/60)} min ${s%60} s`' "$DUR")."
if [ "$ALTURA" -gt "$LARGURA" ]; then
  echo "Aviso: o vídeo está em pé. No YouTube ele vai sair com faixas pretas dos lados; para vídeo em pé, use um estilo de Reels."
fi
echo "Pasta pronta para escrever as cartelas: $L/palavras.txt traz os tempos e $L/cartelas.json é onde elas entram."
