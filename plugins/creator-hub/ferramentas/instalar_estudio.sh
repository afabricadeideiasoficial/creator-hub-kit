#!/usr/bin/env bash
# Instala e confere o Estúdio de Reels em ~/.creator-hub/estudio. Quem baixa o pacote (~/.creator-hub/estudio.tar.gz) é o
# comando que a ferramenta baixar_estudio devolve, como nos efeitos sonoros; este script extrai e confere.
# Uso: bash instalar_estudio.sh
#   Sem o Estúdio e sem o pacote: diz o que fazer.
#   Com o pacote baixado e a pasta faltando, pela metade ou de outra versão: extrai por cima.
#   Com o Estúdio no lugar: diz a versão e confere o que ele usa do kit (Node, ffmpeg, programa de vídeo, Python e pacotes).
# Nunca apaga nada: extrair de novo por cima dá a mesma pasta. Os pedidos da pessoa ficam em ~/Edicoes/Estudio/pedidos.
# Extrai com caminho relativo: no Windows, o tar do Git Bash leria o "C:" de um caminho completo como um computador remoto.
# No Windows (Git Bash), os programas terminam a linha com \r: por isso o tr -d '\r' em cada resposta.
set -e

caminho() { (cd "$1" && { pwd -W 2>/dev/null || pwd -P; }); }

mkdir -p "$HOME/.creator-hub"
CASA="$(caminho "$HOME/.creator-hub")"
E="$CASA/estudio"

# O pacote baixado: a lista dos arquivos e a versão. Download cortado no meio dá erro na lista, e o pacote não é usado.
PACOTE=""
LISTA=""
if [ -f "$CASA/estudio.tar.gz" ]; then
  PACOTE=ruim
  if LISTA="$(cd "$CASA" && tar -tzf estudio.tar.gz 2>/dev/null)"; then
    LISTA="$(printf '%s\n' "$LISTA" | tr -d '\r')"
    V_PACOTE="$(cd "$CASA" && { tar -xzOf estudio.tar.gz ./VERSAO 2>/dev/null || tar -xzOf estudio.tar.gz VERSAO 2>/dev/null; } | tr -d '\r')"
    # Sem o VERSAO, o Estúdio não saberia que está no kit e guardaria os pedidos dentro da própria pasta.
    [ -n "$V_PACOTE" ] && printf '%s\n' "$LISTA" | grep -q -x -e './servidor.cjs' -e 'servidor.cjs' && PACOTE=bom
  fi
fi

# Algum arquivo do pacote não está na pasta? É o que sobra de uma extração que parou no meio.
falta_arquivo() {
  local f
  while IFS= read -r f; do
    f="${f#./}"
    [ -z "$f" ] || [ -e "$E/$f" ] || return 0
  done <<< "$LISTA"
  return 1
}

if [ "$PACOTE" = bom ] && { [ ! -f "$E/VERSAO" ] || [ "$(tr -d '\r' < "$E/VERSAO")" != "$V_PACOTE" ] || falta_arquivo; }; then
  mkdir -p "$E"
  (cd "$E" && tar -xzf ../estudio.tar.gz)
  echo "Estúdio de Reels instalado (versão $(cat "$E/VERSAO"))."
elif [ -f "$E/VERSAO" ]; then
  [ "$PACOTE" != ruim ] || echo "O pacote baixado veio incompleto e não foi usado. Para atualizar, chame baixar_estudio de novo."
  echo "Estúdio de Reels já instalado (versão $(cat "$E/VERSAO"))."
elif [ "$PACOTE" = ruim ]; then
  echo "O pacote do Estúdio de Reels veio incompleto: chame baixar_estudio de novo."
  exit 1
else
  echo "Falta o Estúdio de Reels: chame a ferramenta baixar_estudio e rode o comando dela, que baixa o pacote. Depois rode este script de novo: ele instala e confere."
  exit 0
fi

# O que o Estúdio usa do kit. No Windows, os programas terminam em .exe.
faltam=""
confere() {
  [ -e "$CASA/$2" ] || [ -e "$CASA/$2.exe" ] || faltam="$faltam
- $1 ($CASA/$2)"
}
confere "Node" bin/node
confere "ffmpeg" bin/ffmpeg
confere "ffprobe" bin/ffprobe
confere "programa de vídeo" pacotes/node_modules/hyperframes/package.json
confere "transcrição" video-use/helpers/transcribe_local.py
confere "Python" video-use/.venv/bin/python
PY="$CASA/video-use/.venv/bin/python"
if [ -x "$PY" ] || [ -x "$PY.exe" ]; then
  "$PY" -c "import numpy, PIL" 2>/dev/null || faltam="$faltam
- pacotes do Python: numpy e Pillow"
  # A transcrição é o mlx-whisper no Mac com chip Apple e o faster-whisper nos outros computadores.
  "$PY" -c "import importlib.util as u, sys; sys.exit(0 if u.find_spec('mlx_whisper') or u.find_spec('faster_whisper') else 1)" 2>/dev/null || faltam="$faltam
- pacote de transcrição do Python (mlx-whisper ou faster-whisper)"
fi
if [ -n "$faltam" ]; then
  echo "Falta no kit, para o Estúdio funcionar:$faltam"
  echo "Rode o instalador do Creator Hub de novo."
  exit 1
fi
echo "O que o Estúdio usa do kit: tudo no lugar."
if [ ! -f "$CASA/efeitos/kit.json" ]; then
  echo "Efeitos sonoros: ainda não instalados. Os modelos usam esses sons: rode o instalar_efeitos.sh antes de editar."
fi
