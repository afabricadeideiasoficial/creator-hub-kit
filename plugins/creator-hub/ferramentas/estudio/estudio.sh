#!/usr/bin/env bash
# As ferramentas do Estúdio de Reels, a partir do pacote instalado em ~/.creator-hub/estudio (bash instalar_estudio.sh confere).
# Uso: bash estudio.sh <comando> [argumentos]
#   abrir                                     sobe a página em http://127.0.0.1:30950/ e fica rodando: chame em segundo plano
#   esperar                                   termina quando a pessoa pede algo na página e mostra o pedido: em segundo plano
#   transcrever <vídeo> <pasta>               escreve a fala de um vídeo em <pasta>/transcripts e mostra o texto
#   sem-imagem <vídeo>                        os trechos de tela preta de um vídeo que chegou
#   rodar <programa do Estúdio> [argumentos]  roda um programa do pacote (.cjs, .py ou .sh), pelo caminho a partir da pasta dele
#   conferir <pasta 2-legendas>               erros da página, margem segura e mistura do som, antes da prévia
#   renderizar <pasta-do-video> <saida.mp4>   o vídeo final, na taxa de quadros do corte, com as conferências de entrega
# abrir e esperar aceitam --porta <número>, para quando a 30950 está ocupada. Nenhum quadro nem vídeo sai deste computador.
# No Windows (Git Bash), os programas terminam a linha com \r: por isso o tr -d '\r' em cada resposta.
set -e
# Em português, o awk e o sort usariam vírgula nos decimais e leriam errado os números do ffmpeg.
unset LC_ALL; export LC_NUMERIC=C
# Sem dados de uso e sem checagem de versão no programa de vídeo: a versão do kit é fixa.
export HYPERFRAMES_NO_TELEMETRY=1 HYPERFRAMES_NO_UPDATE_CHECK=1
unset GEMINI_API_KEY GOOGLE_API_KEY

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

KIT_CASA="$(caminho "$HOME")/.creator-hub"
# PATH pelo $HOME: no Git Bash ele vem como /c/Users/...; a forma C:/ do caminho() quebraria no ":" do PATH.
export PATH="$HOME/.creator-hub/bin:$PATH"
# Programa do pacote que chama python3 pelo nome usa o Python do kit: num Mac sem as ferramentas de desenvolvedor,
# o python3 do sistema abre a janela de instalação da Apple.
PATH="$HOME/.creator-hub/video-use/.venv/bin:$PATH"
AQUI="$(caminho "$(dirname "$0")")"
FERRAMENTAS="$(dirname "$AQUI")"
E="$KIT_CASA/estudio"
PY="$KIT_CASA/video-use/.venv/bin/python"
[ -x "$PY" ] || [ -x "$PY.exe" ] || { echo "O kit não está instalado neste computador. Rode o instalador do Creator Hub."; exit 1; }
[ -f "$E/VERSAO" ] || { echo "Falta o Estúdio de Reels: rode bash instalar_estudio.sh, que diz o que fazer."; exit 1; }

COMANDO="${1:-}"
[ $# -gt 0 ] && shift

# A porta da página: a de sempre, ou a que veio com --porta.
PORTA=30950
anterior=""
for a in "$@"; do
  [ "$anterior" = "--porta" ] && PORTA="$a"
  anterior="$a"
done
case "$PORTA" in ''|*[!0-9]*) echo "A porta tem de ser um número, como 30950."; exit 1 ;; esac

# Quem está na porta: "estudio" (a página já aberta), "outro" (outro programa) ou "livre".
quem_esta_na_porta() {
  node -e '
    const fim = (t) => { console.log(t); process.exit(0); };
    const req = require("http").get({ host: "127.0.0.1", port: +process.argv[1], path: "/api/saude", timeout: 1500 }, (res) => {
      let corpo = "";
      res.setEncoding("utf8");
      res.on("data", (p) => (corpo += p)).on("end", () => {
        try { fim(JSON.parse(corpo).ok === true ? "estudio" : "outro"); } catch { fim("outro"); }
      });
    });
    req.on("timeout", () => fim("outro"));
    req.on("error", (e) => fim(e.code === "ECONNREFUSED" ? "livre" : "outro"));' "$1" | tr -d '\r'
}

case "$COMANDO" in
  abrir)
    case "$(quem_esta_na_porta "$PORTA")" in
      estudio) echo "O Estúdio já está aberto em http://127.0.0.1:$PORTA/"; exit 0 ;;
      outro) echo "A porta $PORTA está ocupada por outro programa. Abra em outra: bash estudio.sh abrir --porta $((PORTA + 1)), e passe a mesma porta ao esperar."; exit 1 ;;
    esac
    exec node "$E/servidor.cjs" --porta "$PORTA"
    ;;

  esperar)
    [ "$(quem_esta_na_porta "$PORTA")" = estudio ] || { echo "O Estúdio não está aberto. Rode antes, em segundo plano: bash estudio.sh abrir"; exit 2; }
    exec node "$E/esperar.cjs" "$@"
    ;;

  transcrever)
    [ $# -eq 2 ] || { echo "Uso: bash estudio.sh transcrever <vídeo> <pasta>"; exit 1; }
    [ -f "$1" ] || { echo "Não encontrei o vídeo: $1"; exit 1; }
    SRC="$(caminho "$(dirname "$1")")/$(basename "$1")"
    mkdir -p "$2"
    D="$(caminho "$2")"
    NOME="$(basename "$SRC")"; NOME="${NOME%.*}"
    "$PY" "$KIT_CASA/video-use/helpers/transcribe_local.py" "$SRC" --language pt --edit-dir "$D" >/dev/null
    "$PY" - "$D/transcripts/$NOME.json" <<'PY'
import json, sys
palavras = [w for w in json.load(open(sys.argv[1], encoding="utf-8"))["words"] if w.get("type") != "spacing" and w.get("text", "").strip()]
if palavras:
    print(f"Transcrição: {sys.argv[1]} ({len(palavras)} palavras, a última termina em {palavras[-1]['end']:.2f}s)")
    print("Fala: " + " ".join(w["text"].strip() for w in palavras))
else:
    print(f"Transcrição: {sys.argv[1]} (nenhuma palavra: o vídeo não tem fala)")
PY
    ;;

  sem-imagem)
    [ $# -eq 1 ] || { echo "Uso: bash estudio.sh sem-imagem <vídeo>"; exit 1; }
    [ -f "$1" ] || { echo "Não encontrei o vídeo: $1"; exit 1; }
    SAIDA="$(ffmpeg -hide_banner -nostats -i "$1" -vf blackdetect=d=0.3:pix_th=0.10 -an -f null - 2>&1)" || { echo "Não consegui ler o vídeo: $1"; exit 1; }
    PRETOS="$(printf '%s\n' "$SAIDA" | tr -d '\r' | grep -o 'black_start:[0-9.]* black_end:[0-9.]* black_duration:[0-9.]*' || true)"
    if [ -z "$PRETOS" ]; then
      echo "Nenhum trecho de tela preta com 0,3 s ou mais."
    else
      printf '%s\n' "$PRETOS" | awk -F'[: ]' '{ printf "Tela preta de %.2fs a %.2fs (%.2fs).\n", $2, $4, $6 }'
    fi
    ;;

  rodar)
    [ $# -ge 1 ] || { echo "Uso: bash estudio.sh rodar <programa do Estúdio> [argumentos], como: rodar modelos/tres-angulos/gerar.cjs <pasta 2-legendas>"; exit 1; }
    REL="$1"; shift
    # Aceita também o caminho inteiro, como os guias do pacote escrevem.
    REL="${REL#"$E/"}"; REL="${REL#"$HOME/.creator-hub/estudio/"}"; REL="${REL#"~/.creator-hub/estudio/"}"
    case "$REL" in
      /*|[A-Za-z]:*|*..*|*\\*) echo "O rodar só chama programas de dentro do Estúdio, pelo caminho a partir da pasta dele (base/..., modelos/...)."; exit 1 ;;
    esac
    [ -f "$E/$REL" ] || { echo "Não existe no Estúdio: $REL"; exit 1; }
    case "$REL" in
      *.cjs) exec node "$E/$REL" "$@" ;;
      *.py) exec "$PY" "$E/$REL" "$@" ;;
      *.sh) exec bash "$E/$REL" "$@" ;;
      *) echo "O rodar só chama programas .cjs, .py e .sh do Estúdio."; exit 1 ;;
    esac
    ;;

  conferir)
    [ $# -eq 1 ] || { echo "Uso: bash estudio.sh conferir <pasta 2-legendas>"; exit 1; }
    [ -f "$1/index.html" ] || { echo "Falta o index.html em $1: gere o vídeo antes."; exit 1; }
    cd "$1"
    ESC="$(printf '\033')"
    RESOLVER=""
    echo "== Página (lint) =="
    LINT="$(node node_modules/hyperframes/dist/cli.js lint . 2>&1)" || RESOLVER="$RESOLVER página,"
    printf '%s\n' "$LINT" | sed "s/${ESC}\[[0-9;]*m//g" | tr -d '\r'
    echo "== Margem segura =="
    MARGENS="$(node "$E/base/medir.cjs" 2>&1 | tr -d '\r')" || true
    printf '%s\n' "$MARGENS"
    printf '%s\n' "$MARGENS" | tail -1 | grep -q "todas as telas dentro" || RESOLVER="$RESOLVER margem segura,"
    echo "== Mistura do som =="
    MISTURA="$("$PY" "$E/base/pico_mistura.py" 2>&1 | tr -d '\r')" || true
    printf '%s\n' "$MISTURA"
    printf '%s\n' "$MISTURA" | tail -1 | grep -q " OK$" || RESOLVER="$RESOLVER mistura do som,"
    if [ -n "$RESOLVER" ]; then
      echo "Conferência: falta resolver:${RESOLVER%,}."
      exit 1
    fi
    echo "Conferência: página sem erro, tudo dentro da margem segura e mistura OK."
    ;;

  renderizar)
    [ $# -eq 2 ] || { echo "Uso: bash estudio.sh renderizar <pasta-do-video> <saida.mp4>"; exit 1; }
    V="$(caminho "$1")"
    L="$V/2-legendas"
    [ -f "$L/index.html" ] || { echo "Falta o index.html: gere o vídeo antes de renderizar."; exit 1; }
    [ -f "$V/1-corte/corte-info.json" ] || { echo "Falta o 1-corte/corte-info.json: faça o corte antes de renderizar."; exit 1; }
    [ -e "$2" ] && { echo "Já existe $2: escolha outro nome (-v2, -v3) para não gravar por cima de um vídeo aprovado."; exit 1; }
    mkdir -p "$(dirname "$2")"
    OUT="$(caminho "$(dirname "$2")")/$(basename "$2")"
    # A taxa de quadros é a do corte (24000/1001, 30000/1001...), não um número fixo.
    FPS="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).fps || "")' "$V/1-corte/corte-info.json" | tr -d '\r')"
    [ -n "$FPS" ] || { echo "O 1-corte/corte-info.json não diz a taxa de quadros (fps): refaça o corte."; exit 1; }

    bash "$FERRAMENTAS/conferir_comp.sh" "$L"

    cd "$L"
    MARGENS="$(node "$E/base/medir.cjs" | tr -d '\r')"
    echo "$MARGENS" | tail -1 | grep -q "todas as telas dentro" || { echo "$MARGENS" | grep FORA; echo "Há telas fora da margem segura: ajuste os dados do vídeo e gere de novo."; exit 1; }
    df -Pk "$V" | awk 'NR==2 && $4 < 10 * 1048576 {print "Aviso: menos de 10 GB livres no disco."}'

    bash "$FERRAMENTAS/rodar_render.sh" -o "$OUT" --fps "$FPS" --quality high

    volume() { ffmpeg -hide_banner -nostats -i "$1" -af ebur128=framelog=quiet -vn -f null - 2>&1 | tr -d '\r' | grep -E '^ +I:' | tail -1 | grep -oE -e '-[0-9.]+'; }
    LUFS=$(volume "$OUT")
    if awk -v l="$LUFS" 'BEGIN { exit !(l != "" && (l < -16.5 || l > -13.5)) }'; then
      ffmpeg -hide_banner -loglevel error -y -i "$OUT" -c:v copy -af "loudnorm=I=-15:TP=-1.5:LRA=11" -c:a aac -b:a 192k "${OUT%.mp4}-n.mp4"
      mv "${OUT%.mp4}-n.mp4" "$OUT"
      LUFS=$(volume "$OUT")
    fi

    D0=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V/1-corte/edited.mp4" | tr -d '\r')
    D1=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT" | tr -d '\r')
    echo "Duração: corte ${D0}s, vídeo final ${D1}s."
    echo "Tamanho: $(node "$FERRAMENTAS/ler_trilha.cjs" "$OUT" v:0 width)x$(node "$FERRAMENTAS/ler_trilha.cjs" "$OUT" v:0 height), a ${FPS} quadros por segundo."
    echo "Volume: ${LUFS} LUFS."
    LUZ=$(ffmpeg -hide_banner -sseof -0.2 -i "$OUT" -vf "scale=54:96,format=gray,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -an -f null - 2>/dev/null | grep -a YAVG | tail -1 | cut -d= -f2 | tr -d '\r')
    echo "Último quadro: $LUZ (0 seria tela preta)."
    echo "Pronto: $OUT ($(du -h "$OUT" | cut -f1))"
    ;;

  *)
    sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
