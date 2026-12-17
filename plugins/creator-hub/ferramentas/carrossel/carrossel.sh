#!/usr/bin/env bash
# As ferramentas do Carrossel Animado, a partir do pacote instalado em ~/.creator-hub/carrossel-animado (bash instalar_carrossel.sh).
# Uso: bash carrossel.sh <comando> [argumentos]
#   novo <pasta-do-carrossel>                      cria o projeto: o motor, o carrossel.json de exemplo e o programa de vídeo
#   gerar <pasta-do-carrossel> [visual]            monta as lâminas e confere: avisos, margens e a foto de cada lâmina
#   gravar <pasta-do-carrossel> <pasta-de-saida>   grava e entrega um vídeo e uma imagem por lâmina
# Tudo roda neste computador: nenhum texto, foto ou quadro sai dele.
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
AQUI="$(caminho "$(dirname "$0")")"
FERRAMENTAS="$(dirname "$AQUI")"
M="$KIT_CASA/carrossel-animado"
[ -f "$KIT_CASA/pacotes/node_modules/hyperframes/package.json" ] || { echo "O kit não está instalado neste computador. Rode o instalador do Creator Hub."; exit 1; }
[ -f "$M/VERSAO" ] || { echo "Falta o Carrossel Animado: chame a ferramenta baixar_carrossel, rode o comando dela e depois bash instalar_carrossel.sh."; exit 1; }

COMANDO="${1:-}"
[ $# -gt 0 ] && shift

case "$COMANDO" in
  novo)
    [ $# -eq 1 ] || { echo "Uso: bash carrossel.sh novo <pasta-do-carrossel>"; exit 1; }
    mkdir -p "$1"
    V="$(caminho "$1")"
    # O package.json do kit vem antes: assim o projeto usa o programa de vídeo fixo do kit.
    [ -f "$V/package.json" ] || cp "$FERRAMENTAS/modelo/package.json" "$V/package.json"
    # O motor vai inteiro (rodar de novo numa pasta que já existe atualiza o motor). O carrossel.json da pessoa nunca é trocado.
    TINHA=""; [ -f "$V/carrossel.json" ] && TINHA=1
    node -e '
      const fs = require("fs"), path = require("path");
      const [de, para] = process.argv.slice(1);
      const FORA = new Set(["VERSAO", ".instalado", "GUIA.md"]);
      fs.cpSync(de, para, { recursive: true, filter: (origem) => {
        const nome = path.relative(de, origem);
        return !FORA.has(nome) && !(nome === "carrossel.json" && fs.existsSync(path.join(para, nome)));
      } });' "$M" "$V"
    mkdir -p "$V/fotos"
    [ -e "$V/node_modules" ] || node -e 'require("fs").symlinkSync(process.argv[1], process.argv[2], "junction")' "$KIT_CASA/pacotes/node_modules" "$V/node_modules"
    if [ -n "$TINHA" ]; then echo "Motor atualizado em $V (o carrossel.json que já estava lá foi mantido)."
    else echo "Projeto criado em $V. O carrossel.json é um exemplo: escreva o seu por cima. Fotos da pessoa vão em $V/fotos."; fi
    ;;

  gerar)
    [ $# -ge 1 ] && [ $# -le 2 ] || { echo "Uso: bash carrossel.sh gerar <pasta-do-carrossel> [escuro|limpo|papel]"; exit 1; }
    V="$(caminho "$1")"
    [ -f "$V/gerar.cjs" ] || { echo "Esta pasta ainda não é um carrossel: rode bash carrossel.sh novo \"$1\" antes."; exit 1; }
    cd "$V"
    if [ -n "${2:-}" ]; then node gerar.cjs --visual "$2"; else node gerar.cjs; fi
    RESOLVER=""
    # O programa de vídeo dá 9 avisos conhecidos neste formato (trilha cheia, camadas e estrutura das lâminas): só erro conta.
    LINT="$(node node_modules/hyperframes/dist/cli.js lint . 2>&1 | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g')" || true
    printf '%s\n' "$LINT" | grep -q ' 0 error(s)' || { printf '%s\n' "$LINT" | grep -A1 '✗\|error' | head -20; RESOLVER="$RESOLVER página,"; }
    node medir_margens.cjs || RESOLVER="$RESOLVER margens,"
    node fotos.cjs
    echo "Folha com todas as lâminas: $V/snapshots/contact-sheet.jpg"
    if [ -n "$RESOLVER" ]; then echo "Falta resolver:${RESOLVER%,}. Ajuste o carrossel.json e gere de novo."; exit 1; fi
    echo "Conferido: sem erro na página e todas as lâminas dentro da margem. Olhe a folha antes de abrir a prévia."
    ;;

  gravar)
    [ $# -eq 2 ] || { echo "Uso: bash carrossel.sh gravar <pasta-do-carrossel> <pasta-de-saida>"; exit 1; }
    V="$(caminho "$1")"
    [ -f "$V/index.html" ] && [ -f "$V/laminas.json" ] || { echo "Falta gerar: rode bash carrossel.sh gerar \"$1\" antes."; exit 1; }
    [ "$V/carrossel.json" -nt "$V/index.html" ] && { echo "O carrossel.json mudou depois da última vez que você gerou: rode bash carrossel.sh gerar \"$1\" de novo, confira e mostre a prévia antes de gravar."; exit 1; }
    [ -e "$2/lamina-01.mp4" ] && { echo "Já existe um carrossel em $2: escolha outra pasta (-v2, -v3) para não gravar por cima de um carrossel aprovado."; exit 1; }
    mkdir -p "$2"
    OUT="$(caminho "$2")"
    cd "$V"
    node medir_margens.cjs > /dev/null || { node medir_margens.cjs | head -12; echo "Há lâminas fora da margem segura: ajuste o carrossel.json e gere de novo."; exit 1; }
    df -Pk "$V" | awk 'NR==2 && $4 < 5 * 1048576 {print "Aviso: menos de 5 GB livres no disco."}'
    mkdir -p renders
    rm -f renders/carrossel.mp4
    bash "$FERRAMENTAS/rodar_render.sh" -o renders/carrossel.mp4 --fps 30 --quality high
    node separar.cjs renders/carrossel.mp4 "$OUT"
    N=$(node -e 'console.log(JSON.parse(require("fs").readFileSync("laminas.json", "utf8")).laminas.length)' | tr -d '\r')
    FEITOS=$(ls "$OUT" | grep -c '^lamina-[0-9][0-9]\.mp4$' || true)
    [ "$FEITOS" = "$N" ] || { echo "Eram $N lâminas e saíram $FEITOS vídeos: a gravação não terminou. Rode de novo."; exit 1; }
    echo "Carrossel pronto em $OUT: $N vídeos (lamina-01.mp4 em diante, na ordem de postar) e a imagem de cada lâmina. Falta escrever o legenda.txt nessa pasta."
    ;;

  *)
    sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
