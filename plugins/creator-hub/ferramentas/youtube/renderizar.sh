#!/usr/bin/env bash
# Renderiza o vídeo de YouTube: o vídeo cortado em 1920×1080 com as cartelas por cima, a voz e a música, se houver.
# Uso: bash renderizar.sh <pasta-do-video> <arquivo-de-saida.mp4>
#   Não passa pelo navegador: o ffmpeg sobrepõe os PNGs do cartelas.cjs, com a mesma entrada da prévia
#   (sobe 16 px e aparece em 0,35 s; some em 0,3 s). Assim um vídeo de 40 min sai em minutos, não em horas.
#   Ao lado do vídeo ficam os capítulos e, se houver, o texto do YouTube (youtube.txt).
# No Windows (Git Bash), os programas terminam a linha com \r: por isso o tr -d '\r' em cada resposta.
set -e -o pipefail
unset LC_ALL; export LC_NUMERIC=C
[ $# -eq 2 ] || { echo "Uso: bash renderizar.sh <pasta-do-video> <arquivo-de-saida.mp4>"; exit 1; }

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

export PATH="$HOME/.creator-hub/bin:$PATH"
AQUI="$(caminho "$(dirname "$0")")"
FERRAMENTAS="$(caminho "$AQUI/..")"
V="$(caminho "$1")"
L="$V/2-legendas"
mkdir -p "$(dirname "$2")"
OUT="$(caminho "$(dirname "$2")")/$(basename "$2")"
BASE="${OUT%.mp4}"

[ -f "$L/cartelas/tempos.json" ] || { echo "Faltam as cartelas: rode o cartelas.sh antes de renderizar."; exit 1; }
[ "$L/cartelas/tempos.json" -nt "$L/cartelas.json" ] || { echo "O cartelas.json mudou depois do último desenho: rode o cartelas.sh de novo."; exit 1; }
df -Pk "$V" | awk 'NR==2 && $4 < 10 * 1048576 {print "Aviso: menos de 10 GB livres no disco."}'

FPS=$(node "$FERRAMENTAS/ler_trilha.cjs" "$L/assets/video.mp4" v:0 r_frame_rate | tr -d '\r')
MUSICA=""
COM_MUSICA=()
if [ -f "$L/assets/musica.m4a" ] && grep -q '"musica"' "$L/video.json"; then MUSICA="$L/assets/musica.m4a"; COM_MUSICA=(-i "$MUSICA"); fi

# O filtro vai num arquivo: com dezenas de cartelas ele não cabe na linha de comando do Windows.
FILTRO="$L/cartelas/render.filtro.txt"
ENTRADAS="$L/cartelas/render.entradas.txt"
node - "$L" "$FPS" "$FILTRO" "$ENTRADAS" "$MUSICA" <<'NODE'
const fs = require("fs");
const path = require("path");
const [L, fps, filtro, entradas, musica] = process.argv.slice(2);
const cartelas = JSON.parse(fs.readFileSync(path.join(L, "cartelas/tempos.json"), "utf8"));
const f = ["[0:v]scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,setsar=1[v0]"];
const args = [];
let ultimo = "v0";
cartelas.forEach((c, k) => {
  const i = k + 1 + (musica ? 1 : 0);
  const d = (c.fim - c.ini).toFixed(3);
  const ini = c.ini.toFixed(3);
  args.push("-framerate", fps, "-loop", "1", "-t", d, "-i", path.join(L, c.arquivo));
  f.push(`[${i}:v]format=rgba,fade=t=in:st=0:d=0.35:alpha=1,fade=t=out:st=${(c.fim - c.ini - 0.3).toFixed(3)}:d=0.3:alpha=1,setpts=PTS-STARTPTS+${ini}/TB[c${k}]`);
  f.push(`[${ultimo}][c${k}]overlay=x=0:y='if(lt(t-${ini},0.35),16*(1-(t-${ini})/0.35),0)':eof_action=pass:enable='between(t,${ini},${c.fim.toFixed(3)})'[v${k + 1}]`);
  ultimo = `v${k + 1}`;
});
f.push(`[${ultimo}]format=yuv420p[v]`);
f.push(musica ? "[1:a]volume=0.1[m];[0:a][m]amix=inputs=2:duration=first:normalize=0[a]" : "[0:a]anull[a]");
fs.writeFileSync(filtro, f.join(";\n"));
fs.writeFileSync(entradas, args.join("\n"));
NODE

# Lê as entradas linha a linha: caminho com espaço continua inteiro.
ARGS=()
while IFS= read -r linha || [ -n "$linha" ]; do ARGS+=("$(printf '%s' "$linha" | tr -d '\r')"); done < "$ENTRADAS"

# No Mac, o codificador do próprio chip é várias vezes mais rápido; nos outros, o x264 rápido.
if ffmpeg -hide_banner -encoders 2>/dev/null | grep -q h264_videotoolbox; then
  CODIF=(-c:v h264_videotoolbox -b:v 12M -maxrate 16M -bufsize 32M -profile:v high)
else
  CODIF=(-c:v libx264 -preset veryfast -crf 18 -profile:v high)
fi

echo "Renderizando $(node -p 'require(process.argv[1]).length' "$L/cartelas/tempos.json" | tr -d '\r') cartelas sobre o vídeo cortado. Num vídeo longo, isto leva alguns minutos."
ffmpeg -hide_banner -loglevel error -stats -y -i "$L/assets/video.mp4" "${COM_MUSICA[@]}" "${ARGS[@]}" \
  -/filter_complex "$FILTRO" -map "[v]" -map "[a]" "${CODIF[@]}" -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart "$OUT" 2>&1 | tr '\r' '\n' | tail -1

volume() { ffmpeg -hide_banner -nostats -i "$1" -af ebur128=framelog=quiet -vn -f null - 2>&1 | tr -d '\r' | grep -E '^ +I:' | tail -1 | grep -oE -e '-[0-9.]+'; }
LUFS=$(volume "$OUT")
if awk -v l="$LUFS" 'BEGIN { exit !(l != "" && (l < -16.5 || l > -13.5)) }'; then
  ffmpeg -hide_banner -loglevel error -y -i "$OUT" -c:v copy -af "loudnorm=I=-15:TP=-1.5:LRA=11" -c:a aac -b:a 192k -movflags +faststart "${BASE}-n.mp4"
  mv "${BASE}-n.mp4" "$OUT"
  LUFS=$(volume "$OUT")
fi

cp "$L/capitulos.txt" "$BASE - capitulos.txt"
[ -f "$L/youtube.txt" ] && cp "$L/youtube.txt" "$BASE - youtube.txt"

D0=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$L/assets/video.mp4" | tr -d '\r')
D1=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT" | tr -d '\r')
echo "Duração: corte ${D0}s, vídeo final ${D1}s."
echo "Tamanho: $(node "$FERRAMENTAS/ler_trilha.cjs" "$OUT" v:0 width | tr -d '\r')x$(node "$FERRAMENTAS/ler_trilha.cjs" "$OUT" v:0 height | tr -d '\r')."
echo "Volume: ${LUFS} LUFS."
LUZ=$(ffmpeg -hide_banner -sseof -0.2 -i "$OUT" -vf "scale=96:54,format=gray,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -an -f null - 2>/dev/null | grep -o "YAVG=[0-9]*" | head -1)
echo "Último quadro: $LUZ (0 seria tela preta)."
echo "Capítulos: $BASE - capitulos.txt"
[ -f "$BASE - youtube.txt" ] && echo "Texto do YouTube: $BASE - youtube.txt"
echo "Pronto: $OUT ($(du -h "$OUT" | cut -f1))"
