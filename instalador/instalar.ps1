# Instalador do kit de edicao do Creator Hub para Windows 10/11 (64 bits). E o par do instalar.sh do Mac.
# Nao pede senha nem administrador. Pode rodar quantas vezes quiser: o que ja esta pronto e pulado.
#
#   irm <url> | iex                                          instala o que falta
#   $env:KIT_CHECAR=1; irm <url> | iex                       so confere, sem instalar nada
#   $env:KIT_CHATGPT='1'; irm <url> | iex                    para o app do ChatGPT (Codex), no lugar do Claude
#   powershell -ExecutionPolicy Bypass -File instalar.ps1 [--checar] [--chatgpt]    o mesmo, rodando do arquivo
#
# So para testar: $env:KIT_FONTE=<pasta> copia os arquivos do kit dessa pasta em vez de baixar do GitHub.
#                 $env:KIT_RAMO=<ramo> baixa o kit desse ramo do repositorio, e nao do main.
#
# Onde as coisas ficam: tudo em $HOME\.creator-hub e $HOME\Edicoes, com quatro excecoes. Tres tem o caminho
# fixo nas proprias ferramentas: $HOME\.cache\puppeteer (o Chrome do Puppeteer), $HOME\.cache\hyperframes
# (o Chrome que o HyperFrames usa no render) e $HOME\.hyperframes (configuracao do HyperFrames, com a
# telemetria desligada). A quarta e a variavel de usuario PYTHONUTF8=1: sem ela o Python do Windows
# estraga os acentos dos arquivos.
#
# Regras para quem mexer aqui:
# - Este arquivo so tem caracteres ASCII, de proposito. Rodando do arquivo, o PowerShell 5.1 sem BOM le em
#   outra codificacao e estraga os acentos; com BOM, o iex quebra. Por isso os acentos das mensagens sao
#   escritos como \u00e3 e a funcao A os traduz na hora de mostrar. Mensagem nao leva caminho de pasta.
# - Sem exit dentro do bloco: no iex ele fecharia a janela da pessoa. Sem $PSScriptRoot: no iex ele nao existe.
# - Roda em Windows PowerShell 5.1: nada de ternario, &&, ||, nem Join-Path com mais de dois caminhos.
# - O plugin entra por um marketplace numa pasta local, porque "marketplace add" com fonte no GitHub chama o git.
#   O escopo e o da pasta Edicoes: o plugin nao aparece em outros projetos da pessoa. Computador da empresa, que
#   tem o kit em Edicoes com skills de mesmo nome, nao recebe o plugin.
# - Com 2>&1 em comando externo, $ErrorActionPreference tem de ficar em Continue, senao o 5.1 trata
#   qualquer linha no stderr como erro fatal. Funcao que devolve verdadeiro/falso nao pode deixar sair
#   mais nada: New-Item e companhia vao para Out-Null.

& {
  # Versoes revisadas. Para atualizar, troque a versao e o SHA-256 juntos, e teste de novo.
  $NODE_VERSAO = '22.23.4'
  $NODE_SHA = 'cbc74b5e0982c9dbb41525fd8fb5dcd32fbee237863f7829072f4639a1ce5f20'
  $FFMPEG_VERSAO = '9.0.2'
  $FFMPEG_SHA = '60f467265b1e312373dbcd92200c2618a74850f98d3d078e94296bb3fa2047ba'
  $UV_VERSAO = '0.13.4'
  $UV_SHA = 'ccec7508a07d9933d7cb1261880633efcf1f30d6e6eddab21823f1dae6f23225'
  $VIDEO_USE_COMMIT = 'b877063835e6ea6e457124da7e28a0ae26691dc3'
  # 3.12 e a versao com pacote pronto de tudo nos tres sistemas (igual ao instalar.sh).
  $PYTHON_VERSAO = '3.12'
  # Pacotes de Python publicados ate esta data: o assinante recebe o que foi testado, nao o lancamento de hoje.
  $PYTHON_PACOTES_ATE = '2026-11-01T00:00:00Z'

  $KIT_RAW = 'https://raw.githubusercontent.com/afabricadeideiasoficial/creator-hub-kit/main'
  $KIT_MCP_URL = 'https://kit.creatorflowia.com/mcp'
  $KIT_ZIP = 'https://codeload.github.com/afabricadeideiasoficial/creator-hub-kit/zip/refs/heads/main'
  if ($env:KIT_RAMO -match '^[A-Za-z0-9._-]+$') {
    $KIT_RAW = $KIT_RAW -replace '/main$', "/$env:KIT_RAMO"
    $KIT_ZIP = $KIT_ZIP -replace '/main$', "/$env:KIT_RAMO"
  }
  $ARQ_TRANSCRICAO = 'plugins/creator-hub/ferramentas/transcribe_local.py'
  $ARQ_PACKAGE = 'plugins/creator-hub/ferramentas/modelo/package.json'
  $ARQ_LOCK = 'plugins/creator-hub/ferramentas/modelo/package-lock.json'

  $ErrorActionPreference = 'Continue'
  $ProgressPreference = 'SilentlyContinue'   # no 5.1 a barra de progresso deixa o download dezenas de vezes mais lento
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
  try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch {}

  $CHATGPT = ($args -contains '--chatgpt') -or ($args -contains '-chatgpt') -or ($env:KIT_CHATGPT -eq '1')
  $APP = 'Claude'
  if ($CHATGPT) { $APP = 'ChatGPT' }
  $CHECAR = ($args -contains '--checar') -or ($args -contains '-checar') -or ($env:KIT_CHECAR -eq '1')
  $FALHAS = New-Object System.Collections.Generic.List[string]
  $E = @{ erro = ''; saida = ''; empresa = $false; semCodex = $false; semGit = $false }

  $RAIZ = Join-Path $HOME '.creator-hub'
  $BIN = Join-Path $RAIZ 'bin'
  $NODE = Join-Path $BIN 'node.exe'
  $NPM_CLI = Join-Path $BIN 'node_modules\npm\bin\npm-cli.js'
  $FFMPEG = Join-Path $BIN 'ffmpeg.exe'
  $FFPROBE = Join-Path $BIN 'ffprobe.exe'
  $UV = Join-Path $BIN 'uv.exe'
  $VU = Join-Path $RAIZ 'video-use'
  $VENV = Join-Path $VU '.venv'
  $PY = Join-Path $VENV 'Scripts\python.exe'
  $PAC = Join-Path $RAIZ 'pacotes'
  $HF_CLI = Join-Path $PAC 'node_modules\hyperframes\dist\cli.js'
  $MARCA = Join-Path $PAC 'node_modules\.kit-lock'
  $EDICOES = Join-Path $HOME 'Edicoes'
  $MKT = Join-Path $RAIZ 'marketplace'
  $CODEX_CASA = $env:CODEX_HOME
  if (-not $CODEX_CASA) { $CODEX_CASA = Join-Path $HOME '.codex' }
  $CODEX_CONFIG = Join-Path $CODEX_CASA 'config.toml'
  $CODEX_REGRAS = Join-Path (Join-Path $CODEX_CASA 'rules') 'creator-hub.rules'
  # O Node acha a pasta do Chrome pelo USERPROFILE, que quase sempre e igual ao $HOME.
  $PERFIL = $env:USERPROFILE
  if (-not $PERFIL) { $PERFIL = $HOME }

  # -------------------------------------------------------------------------
  # Mensagens e controle dos passos

  function A([string]$t) { [regex]::Replace($t, '\\u([0-9a-fA-F]{4})', { param($m) [string][char][Convert]::ToInt32($m.Groups[1].Value, 16) }) }
  function Titulo($t) { Write-Host ''; Write-Host (A $t) }
  function Linha($t) { Write-Host ('  ' + (A $t)) }
  function Aviso($t) { Write-Host ('  ' + (A "ATEN\u00c7\u00c3O: $t")) }
  function AnotarFalha($t) { $FALHAS.Add((A $t)) }

  function Registra($texto) {
    if ($LOG -and $texto) { try { Add-Content -LiteralPath $LOG -Value $texto -Encoding UTF8 } catch {} }
  }

  # Passo <nome> <funcao que confere> <funcao que instala> <o que esta fazendo>
  # O passo so conta como pronto se a conferencia passar depois de instalar.
  function Passo($nome, $conferir, $instalar, $andamento) {
    if (& $conferir) { Linha "${nome}: ok"; return $true }
    if ($CHECAR) {
      Linha "${nome}: falta"
      AnotarFalha $nome
      return $false
    }
    Write-Host (A "  ${nome}: $andamento... ") -NoNewline
    $E.erro = ''
    if ((& $instalar) -and (& $conferir)) { Write-Host 'pronto'; return $true }
    Write-Host (A 'n\u00e3o deu certo')
    $msg = $E.erro
    if (-not $msg) { $msg = 'n\u00e3o ficou pronto. Rode o instalador de novo: ele continua de onde parou.' }
    AnotarFalha "${nome}: $msg"
    return $false
  }

  # Roda um programa, guarda o que ele escreveu no registro e diz se deu certo.
  function Roda([string]$exe, [string[]]$params) {
    try {
      $saida = & $exe @params 2>&1 | ForEach-Object { "$_" }
      $rc = $LASTEXITCODE
    } catch {
      Registra "$_"
      $E.saida = "$_"
      return $false
    }
    Registra $saida
    $E.saida = ($saida -join "`n")
    return ($rc -eq 0)
  }

  function PrimeiraLinha([string]$exe, [string[]]$params) {
    if (-not (Test-Path -LiteralPath $exe)) { return '' }
    try { $s = @(& $exe @params 2>$null) } catch { return '' }
    if ($s.Count -gt 0) { return [string]$s[0] }
    return ''
  }

  function NovaPasta($p) { New-Item -ItemType Directory -Force -Path $p -ErrorAction Stop | Out-Null }

  # O antivirus pode segurar um arquivo recem-baixado por alguns segundos: tenta de novo antes de desistir.
  function Trocar($origem, $destino) {
    for ($i = 1; $i -le 5; $i++) {
      try {
        if (Test-Path -LiteralPath $destino) { Remove-Item -LiteralPath $destino -Recurse -Force -ErrorAction Stop }
        Move-Item -LiteralPath $origem -Destination $destino -Force -ErrorAction Stop
        return
      } catch {
        if ($i -eq 5) { throw }
        Start-Sleep -Seconds 2
      }
    }
  }

  function Iguais($a, $b) {
    (Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
  }

  function Achou($pasta, $arquivo) {
    if (-not (Test-Path -LiteralPath $pasta)) { return $false }
    return [bool](Get-ChildItem -LiteralPath $pasta -Recurse -File -Filter $arquivo -ErrorAction SilentlyContinue | Select-Object -First 1)
  }

  # -------------------------------------------------------------------------
  # Downloads

  function Baixar($oque, $url, $destino) {
    for ($i = 1; $i -le 3; $i++) {
      try {
        Invoke-WebRequest -Uri $url -OutFile $destino -UseBasicParsing -ErrorAction Stop
        return $true
      } catch {
        Registra "$url -> $_"
        if ($i -lt 3) { Start-Sleep -Seconds 3 }
      }
    }
    Remove-Item -LiteralPath $destino -Force -ErrorAction SilentlyContinue
    $E.erro = "n\u00e3o consegui baixar $oque. Confira a internet e rode o instalador de novo: ele continua de onde parou."
    return $false
  }

  function BaixarConferido($oque, $url, $sha, $destino) {
    if (-not (Baixar $oque $url $destino)) { return $false }
    if ((Get-FileHash -LiteralPath $destino -Algorithm SHA256).Hash -ne $sha) {
      Remove-Item -LiteralPath $destino -Force -ErrorAction SilentlyContinue
      $E.erro = "o arquivo baixado veio diferente do esperado e foi descartado, por seguran\u00e7a. Rode o instalador de novo. Se repetir, fale com o suporte."
      return $false
    }
    return $true
  }

  function Extrair($zip, $pasta) {
    try {
      Add-Type -AssemblyName System.IO.Compression.FileSystem
      [IO.Compression.ZipFile]::ExtractToDirectory($zip, $pasta)
      return $true
    } catch {
      Registra "$zip -> $_"
      $E.erro = 'n\u00e3o consegui abrir o arquivo baixado. Rode o instalador de novo: ele continua de onde parou.'
      return $false
    }
  }

  function NoKit($caminho) { Join-Path $TMP "kit/$caminho" }

  # Deixa o arquivo do kit em $TMP/kit/<caminho>.
  function PegarDoKit($caminho) {
    $destino = NoKit $caminho
    if (Test-Path -LiteralPath $destino) { return $true }
    try {
      NovaPasta (Split-Path -Parent $destino)
      if ($env:KIT_FONTE) {
        Copy-Item -LiteralPath (Join-Path $env:KIT_FONTE $caminho) -Destination $destino -ErrorAction Stop
        return $true
      }
    } catch {
      Registra "$caminho -> $_"
      $E.erro = "n\u00e3o achei o arquivo $caminho do kit."
      return $false
    }
    return (Baixar "o arquivo $caminho do kit" "$KIT_RAW/$caminho" $destino)
  }

  # -------------------------------------------------------------------------
  # bin\: Node, ffmpeg, ffprobe e uv

  function ConferirNode {
    return ((PrimeiraLinha $NODE @('-v')) -eq "v$NODE_VERSAO") -and (Test-Path -LiteralPath $NPM_CLI)
  }

  function InstalarNode {
    $nome = "node-v$NODE_VERSAO-win-x64"
    $zip = Join-Path $TMP 'node.zip'
    if (-not (BaixarConferido 'o Node' "https://nodejs.org/dist/v$NODE_VERSAO/$nome.zip" $NODE_SHA $zip)) { return $false }
    $aberto = Join-Path $TMP 'node'
    if (-not (Extrair $zip $aberto)) { return $false }
    $origem = Join-Path $aberto $nome
    try {
      NovaPasta $BIN
      # o node vai por ultimo: se ele esta la na versao certa, o npm tambem esta
      foreach ($n in 'node_modules', 'npm', 'npm.cmd', 'npx', 'npx.cmd', 'node.exe') {
        Trocar (Join-Path $origem $n) (Join-Path $BIN $n)
      }
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  function ConferirFfmpeg { return (PrimeiraLinha $FFMPEG @('-version')) -like "ffmpeg version $FFMPEG_VERSAO*" }
  function ConferirFfprobe { return (PrimeiraLinha $FFPROBE @('-version')) -like "ffprobe version $FFMPEG_VERSAO*" }

  # O ffmpeg e o ffprobe vem no mesmo arquivo.
  function InstalarFfmpeg {
    $nome = "ffmpeg-$FFMPEG_VERSAO-essentials_build"
    $zip = Join-Path $TMP 'ffmpeg.zip'
    if (-not (BaixarConferido 'o ffmpeg' "https://github.com/GyanD/codexffmpeg/releases/download/$FFMPEG_VERSAO/$nome.zip" $FFMPEG_SHA $zip)) { return $false }
    $aberto = Join-Path $TMP 'ffmpeg'
    if (-not (Extrair $zip $aberto)) { return $false }
    $origem = Join-Path $aberto "$nome\bin"
    try {
      NovaPasta $BIN
      Trocar (Join-Path $origem 'ffmpeg.exe') $FFMPEG
      Trocar (Join-Path $origem 'ffprobe.exe') $FFPROBE
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  function ConferirUv { return (PrimeiraLinha $UV @('--version')) -like "uv $UV_VERSAO*" }

  function InstalarUv {
    $zip = Join-Path $TMP 'uv.zip'
    if (-not (BaixarConferido 'o uv' "https://github.com/astral-sh/uv/releases/download/$UV_VERSAO/uv-x86_64-pc-windows-msvc.zip" $UV_SHA $zip)) { return $false }
    $aberto = Join-Path $TMP 'uv'
    if (-not (Extrair $zip $aberto)) { return $false }
    try {
      NovaPasta $BIN
      Trocar (Join-Path $aberto 'uv.exe') $UV
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  # -------------------------------------------------------------------------
  # video-use\: cortes e transcricao

  function ConferirVideoUse {
    $commit = Join-Path $VU '.commit'
    if (-not (Test-Path -LiteralPath $commit)) { return $false }
    return ((Get-Content -LiteralPath $commit -Raw).Trim() -eq $VIDEO_USE_COMMIT) -and (Test-Path -LiteralPath (Join-Path $VU 'helpers\render.py'))
  }

  function InstalarVideoUse {
    $zip = Join-Path $TMP 'video-use.zip'
    if (-not (Baixar 'o video-use' "https://codeload.github.com/browser-use/video-use/zip/$VIDEO_USE_COMMIT" $zip)) { return $false }
    $aberto = Join-Path $TMP 'video-use'
    if (-not (Extrair $zip $aberto)) { return $false }
    try {
      TirarAtalho (Join-Path $VENV 'bin')
      Trocar (Join-Path $aberto "video-use-$VIDEO_USE_COMMIT") $VU
      Set-Content -LiteralPath (Join-Path $VU '.commit') -Value $VIDEO_USE_COMMIT -Encoding Ascii -ErrorAction Stop
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  function ConferirTranscricao {
    $instalado = Join-Path $VU 'helpers\transcribe_local.py'
    if (-not (Test-Path -LiteralPath $instalado)) { return $false }
    if (-not (PegarDoKit $ARQ_TRANSCRICAO)) { return $true }   # sem internet para comparar, fica o que ja esta la
    return (Iguais (NoKit $ARQ_TRANSCRICAO) $instalado)
  }

  function InstalarTranscricao {
    if (-not (PegarDoKit $ARQ_TRANSCRICAO)) { return $false }
    try {
      Copy-Item -LiteralPath (NoKit $ARQ_TRANSCRICAO) -Destination (Join-Path $VU 'helpers\transcribe_local.py') -Force -ErrorAction Stop
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  function TirarAtalho($atalho) {
    $i = Get-Item -LiteralPath $atalho -Force -ErrorAction SilentlyContinue
    if ($i -and $i.LinkType) { cmd /c rmdir "$atalho" | Out-Null }
  }

  # Atalho de pasta como juncao, que nao pede administrador. Nunca symlink.
  function Junta($atalho, $alvo) {
    $i = Get-Item -LiteralPath $atalho -Force -ErrorAction SilentlyContinue
    if ($i -and -not $i.LinkType) { return $false }   # pasta de verdade: nao mexe
    TirarAtalho $atalho
    New-Item -ItemType Junction -Path $atalho -Target $alvo -ErrorAction SilentlyContinue | Out-Null
    return (Test-Path -LiteralPath $atalho)
  }

  function ImportaTudo { return (Roda $PY @('-c', 'import librosa, matplotlib, numpy, PIL, requests, faster_whisper')) }

  function ConferirAmbiente {
    if (-not (Test-Path -LiteralPath $PY)) { return $false }
    if (-not (Test-Path -LiteralPath (Join-Path $VENV 'bin\python.exe'))) { return $false }
    return (ImportaTudo)
  }

  # PC sem o Visual C++ da Microsoft: o motor da transcricao precisa do msvcp140.dll, que so existe no Windows
  # depois que algum programa o instalou. O instalador oficial pede administrador, entao as bibliotecas
  # vem de um pacote (msvc-runtime) e vao para perto do Python. So roda se a transcricao nao abriu.
  function InstalarBibliotecasMicrosoft {
    if (-not (Roda $UV @('pip', 'install', '-q', '--python', $PY, '--only-binary', ':all:', 'msvc-runtime'))) { return }
    try {
      $casa = PrimeiraLinha $PY @('-c', 'import sys; print(sys.base_prefix)')
      if ($casa) { Get-ChildItem -LiteralPath (Join-Path $VENV 'Scripts') -Filter '*.dll' | Copy-Item -Destination $casa -Force -ErrorAction Stop }
    } catch {
      Registra "$_"
    }
  }

  function InstalarAmbiente {
    $E.erro = 'n\u00e3o consegui preparar a transcri\u00e7\u00e3o. Confira a internet e rode o instalador de novo: ele continua de onde parou.'
    TirarAtalho (Join-Path $VENV 'bin')
    if (-not (Roda $UV @('venv', '-q', '--clear', '--python', $PYTHON_VERSAO, $VENV))) { return $false }
    # so pacote pronto: compilar pediria ferramentas que o assinante nao tem
    if (-not (Roda $UV @('pip', 'install', '-q', '--python', $PY, '--only-binary', ':all:', '-r', (Join-Path $VU 'pyproject.toml'), 'faster-whisper>=1.1'))) { return $false }
    if (-not (Roda $UV @('pip', 'install', '-q', '--python', $PY, '--no-deps', '-e', $VU))) { return $false }
    # os caminhos do kit (.venv/bin/python) valem igual no Mac e no Git Bash do Windows
    if (-not (Junta (Join-Path $VENV 'bin') (Join-Path $VENV 'Scripts'))) { return $false }
    if (ImportaTudo) { return $true }
    if ($E.saida -match 'DLL load failed') {
      InstalarBibliotecasMicrosoft
      $E.erro = 'falta um componente da Microsoft (Visual C++). Baixe e instale https://aka.ms/vs/17/release/vc_redist.x64.exe e rode o instalador de novo.'
    }
    return $true   # quem decide agora e a conferencia do Passo
  }

  # Placa NVIDIA: a transcricao de uma gravacao longa fica muito mais rapida, mas as bibliotecas da placa nao vem com o faster-whisper.
  # Sem placa, ou se o download falhar, a transcricao usa o processador: nunca conta como falha da instalacao.
  function ConferirPlaca { return (Roda $PY @('-c', 'import nvidia.cublas, nvidia.cudnn')) }

  function PlacaNvidia {
    if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { return }
    if (ConferirPlaca) { Linha 'Placa NVIDIA: a transcri\u00e7\u00e3o usa a placa'; return }
    if ($CHECAR) { Linha 'Placa NVIDIA: faltam as bibliotecas, ent\u00e3o a transcri\u00e7\u00e3o usa o processador. Rode o instalador sem --checar.'; return }
    Write-Host (A '  Placa NVIDIA: baixando as bibliotecas (cerca de 1 GB)... ') -NoNewline
    if ((Roda $UV @('pip', 'install', '-q', '--python', $PY, '--only-binary', ':all:', 'nvidia-cublas-cu12', 'nvidia-cudnn-cu12==9.*')) -and (ConferirPlaca)) { Write-Host 'pronto'; return }
    Write-Host (A 'n\u00e3o deu certo')
    Aviso 'a transcri\u00e7\u00e3o vai usar o processador, mais devagar. O resto do kit funciona. Rode o instalador de novo para tentar outra vez.'
  }

  # Sem isto o Python do Windows le e grava texto em outra codificacao e estraga os acentos dos arquivos.
  function ConferirUtf8 { return [Environment]::GetEnvironmentVariable('PYTHONUTF8', 'User') -eq '1' }
  function InstalarUtf8 {
    [Environment]::SetEnvironmentVariable('PYTHONUTF8', '1', 'User')
    return $true
  }

  # -------------------------------------------------------------------------
  # pacotes\: HyperFrames, Puppeteer (com o Chrome) e GSAP

  function ConferirPacotes {
    if (-not ((Test-Path -LiteralPath $HF_CLI) -and (Test-Path -LiteralPath $MARCA))) { return $false }
    if (PegarDoKit $ARQ_LOCK) {
      if (-not (Iguais (NoKit $ARQ_LOCK) $MARCA)) { return $false }
    }
    if (-not (Roda $NODE @($HF_CLI, '--version'))) { return $false }
    return (Achou (Join-Path $PERFIL '.cache\puppeteer\chrome') 'chrome.exe') -and (Achou (Join-Path $PERFIL '.cache\hyperframes\chrome') 'chrome-headless-shell.exe')
  }

  function InstalarPacotes {
    if (-not ((PegarDoKit $ARQ_PACKAGE) -and (PegarDoKit $ARQ_LOCK))) { return $false }
    $E.erro = 'n\u00e3o consegui instalar as ferramentas de v\u00eddeo. Confira a internet e rode o instalador de novo: ele continua de onde parou.'
    try {
      NovaPasta $PAC
      Copy-Item -LiteralPath (NoKit $ARQ_PACKAGE) -Destination (Join-Path $PAC 'package.json') -Force -ErrorAction Stop
      Copy-Item -LiteralPath (NoKit $ARQ_LOCK) -Destination (Join-Path $PAC 'package-lock.json') -Force -ErrorAction Stop
      # chama o npm pelo node, sem o npm.cmd: assim um nome de pasta com espaco ou parenteses nao passa pelo cmd
      Push-Location -LiteralPath $PAC
      try { $ok = Roda $NODE @($NPM_CLI, 'ci', '--no-audit', '--no-fund', '--loglevel=error') } finally { Pop-Location }
      if (-not $ok) { return $false }
      # O render do HyperFrames usa um Chrome proprio e o baixaria no primeiro video: o browser ensure ja o traz.
      if (-not (Roda $NODE @($HF_CLI, 'browser', 'ensure'))) { return $false }
      # O npm ci apaga node_modules ao comecar: a marca so existe depois de uma instalacao inteira.
      Copy-Item -LiteralPath (NoKit $ARQ_LOCK) -Destination $MARCA -Force -ErrorAction Stop
      return $true
    } catch {
      Registra "$_"
      return $false
    }
  }

  # -------------------------------------------------------------------------
  # Git Bash

  # Sem ele o Claude usa o PowerShell no lugar do Bash, e as ferramentas .sh do kit nao rodam.
  # Procura como o Claude: a variavel dele, as pastas padrao e o git do PATH. O bash do WSL nao conta.
  function TemGitBash {
    $lugares = New-Object System.Collections.Generic.List[string]
    if ($env:CLAUDE_CODE_GIT_BASH_PATH) { $lugares.Add($env:CLAUDE_CODE_GIT_BASH_PATH) }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
      if ($base) { $lugares.Add((Join-Path (Join-Path $base 'Git') 'bin\bash.exe')) }
    }
    $git = Get-Command 'git.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($git) {
      # O git do PATH fica em Git\cmd, Git\bin ou Git\mingw64\bin.
      $pasta = Split-Path -Parent $git.Path
      for ($i = 0; ($i -lt 3) -and $pasta; $i++) {
        $lugares.Add((Join-Path $pasta 'bin\bash.exe'))
        $pasta = Split-Path -Parent $pasta
      }
    }
    foreach ($lugar in $lugares) {
      if (Test-Path -LiteralPath $lugar -PathType Leaf) { return $true }
    }
    return $false
  }

  # So avisa: o resto da instalacao continua, e o Git quem instala e a pessoa.
  # No modo ChatGPT a conferencia e a do InstalarChatgpt, que precisa do caminho do programa.
  function ConferirGit {
    if ($CHATGPT) { return }
    if (TemGitBash) {
      Linha 'Git: ok'
      return
    }
    $E.semGit = $true
    Linha 'Git: falta'
    AnotarFalha 'Git: n\u00e3o achei o Git neste computador, e as ferramentas de v\u00eddeo do kit precisam dele. Instale em https://git-scm.com/downloads/win, aceitando as op\u00e7\u00f5es que ele sugere. Depois feche o app do Claude, abra de novo e pe\u00e7a para atualizar o kit.'
  }

  # -------------------------------------------------------------------------
  # Pasta Edicoes

  function CopiarInicial($caminho) {
    $origem = "instalador/pasta-inicial/$caminho"
    $destino = Join-Path $EDICOES $caminho
    if (Test-Path -LiteralPath $destino) {
      # Ligar o plugin acrescenta o marketplace a este arquivo, entao ele nao fica igual ao modelo.
      if (($caminho -eq '.claude/settings.json') -and ((Get-Content -LiteralPath $destino -Raw) -like '*creator-hub*')) {
        Linha "Pasta Edicoes, ${caminho}: ok"
        return
      }
      if ((PegarDoKit $origem) -and -not (Iguais (NoKit $origem) $destino)) {
        Aviso "o arquivo $caminho j\u00e1 existe na pasta Edicoes e \u00e9 diferente do modelo. N\u00e3o mexi nele."
      } else {
        Linha "Pasta Edicoes, ${caminho}: ok"
      }
      return
    }
    if ($CHECAR) {
      Linha "Pasta Edicoes, ${caminho}: falta"
      AnotarFalha "Pasta Edicoes, $caminho"
      return
    }
    $E.erro = ''
    $ok = PegarDoKit $origem
    if ($ok) {
      try {
        NovaPasta (Split-Path -Parent $destino)
        Copy-Item -LiteralPath (NoKit $origem) -Destination $destino -ErrorAction Stop
      } catch {
        Registra "$_"
        $ok = $false
      }
    }
    if ($ok) {
      Linha "Pasta Edicoes, ${caminho}: pronto"
    } else {
      Linha "Pasta Edicoes, ${caminho}: n\u00e3o deu certo"
      $msg = $E.erro
      if (-not $msg) { $msg = 'n\u00e3o consegui copiar o arquivo. Rode o instalador de novo.' }
      AnotarFalha "Pasta Edicoes, ${caminho}: $msg"
    }
  }

  # -------------------------------------------------------------------------

  # -------------------------------------------------------------------------
  # Plugin do kit

  # Serve como Claude? O app da Microsoft Store tambem se chama Claude.exe, mas nao entende "plugin install".
  function ServeComoClaude($c) {
    if (-not $c) { return $false }
    if ($c -match '[\\/](WindowsApps|AnthropicClaude)[\\/]') { return $false }
    if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { return $false }
    return ((PrimeiraLinha $c @('--version')) -match '^\s*\d+\.\d+')
  }

  function VersaoDoCaminho($caminho) {
    $m = [regex]::Match($caminho, '[\\/]claude-code[\\/](\d+(\.\d+)+)[\\/]')
    if ($m.Success) { try { return [version]$m.Groups[1].Value } catch {} }
    return [version]'0.0'
  }

  # O app do Claude guarda o programa numa pasta por versao, e quem usa so o app nao tem o claude no PATH.
  function PastasDoApp {
    $pastas = @()
    if ($env:APPDATA) { $pastas += (Join-Path $env:APPDATA 'Claude\claude-code') }
    if ($env:LOCALAPPDATA) {
      $pastas += (Join-Path $env:LOCALAPPDATA 'Claude\claude-code')
      # App da Microsoft Store, visto num PC de verdade: Claude-Data\claude_<id>\claude-code\<versao>\<hash>\claude.exe
      $dados = Join-Path $env:LOCALAPPDATA 'Claude-Data'
      if (Test-Path -LiteralPath $dados) {
        foreach ($p in @(Get-ChildItem -LiteralPath $dados -Directory -Filter 'claude_*' -ErrorAction SilentlyContinue)) {
          $pastas += (Join-Path $p.FullName 'claude-code')
        }
      }
      $loja = Join-Path $env:LOCALAPPDATA 'Packages'
      if (Test-Path -LiteralPath $loja) {
        foreach ($p in @(Get-ChildItem -LiteralPath $loja -Directory -Filter '*Claude*' -ErrorAction SilentlyContinue)) {
          $pastas += (Join-Path $p.FullName 'LocalCache\Roaming\Claude\claude-code')
        }
      }
    }
    return $pastas
  }

  # O mais novo por versao, e depois por data. Se nao achar nas pastas, tenta um que esteja rodando.
  function ClaudeDoApp {
    $achados = @()
    foreach ($pasta in @(PastasDoApp)) {
      if (Test-Path -LiteralPath $pasta) {
        $achados += @(Get-ChildItem -LiteralPath $pasta -Recurse -Filter 'claude.exe' -File -ErrorAction SilentlyContinue)
      }
    }
    $ordem = @($achados | Sort-Object @{ Expression = { VersaoDoCaminho $_.FullName }; Descending = $true }, @{ Expression = 'LastWriteTime'; Descending = $true })
    foreach ($a in $ordem) {
      if (ServeComoClaude $a.FullName) { return $a.FullName }
    }
    foreach ($p in @(Get-Process -Name 'claude' -ErrorAction SilentlyContinue)) {
      if ($p.Path -and ($p.Path -match '[\\/]claude-code[\\/]') -and (ServeComoClaude $p.Path)) { return $p.Path }
    }
    return $null
  }

  function AcharClaude {
    $indicado = $env:CLAUDE_CODE_EXECPATH
    if ($indicado) {
      # Vindo do Git Bash, o caminho pode chegar como /c/Users/...
      $noWindows = $indicado -replace '^/([a-zA-Z])/', '$1:/'
      foreach ($c in @($indicado, "$indicado.exe", $noWindows, "$noWindows.exe")) {
        if (ServeComoClaude $c) { return $c }
      }
    }
    foreach ($c in @(Get-Command claude -All -ErrorAction SilentlyContinue)) {
      if (ServeComoClaude $c.Source) { return $c.Source }
    }
    $locais = @(Join-Path $HOME '.local\bin\claude.exe')
    if ($env:APPDATA) { $locais += (Join-Path $env:APPDATA 'npm\claude.cmd') }
    foreach ($c in $locais) {
      if (ServeComoClaude $c) { return $c }
    }
    return (ClaudeDoApp)
  }

  # Para o registro, sem o nome da pessoa.
  function SemUsuario($texto) {
    if (-not $texto) { return 'nenhum' }
    return ([string]$texto).Replace([string]$HOME, '~')
  }

  function BaixarMarketplace {
    $novo = "$MKT.novo"
    try {
      if (Test-Path -LiteralPath $novo) { Remove-Item -LiteralPath $novo -Recurse -Force -ErrorAction Stop }
      NovaPasta $novo
      if ($env:KIT_FONTE) {
        $origem = $env:KIT_FONTE
      } else {
        $zip = Join-Path $TMP 'kit.zip'
        $pasta = Join-Path $TMP 'kit-zip'
        if (-not (Baixar 'o plugin do kit' $KIT_ZIP $zip)) { return $false }
        if (-not (Extrair $zip $pasta)) { return $false }
        $origem = (Get-ChildItem -LiteralPath $pasta -Directory | Select-Object -First 1).FullName
      }
      if (-not (Test-Path -LiteralPath (Join-Path $origem 'plugins/creator-hub/.claude-plugin/plugin.json'))) { throw 'plugin incompleto' }
      Copy-Item -LiteralPath (Join-Path $origem '.claude-plugin') -Destination $novo -Recurse -ErrorAction Stop
      Copy-Item -LiteralPath (Join-Path $origem 'plugins') -Destination $novo -Recurse -ErrorAction Stop
      Trocar $novo $MKT
      return $true
    } catch {
      Registra "marketplace -> $_"
      $E.erro = 'o plugin baixado veio incompleto. Rode o instalador de novo.'
      return $false
    }
  }

  function LigarPlugin($claude) {
    Push-Location -LiteralPath $EDICOES
    try {
      return ((Roda $claude @('plugin', 'marketplace', 'add', $MKT, '--scope', 'project')) -and
        (Roda $claude @('plugin', 'marketplace', 'update', 'creator-hub')) -and
        (Roda $claude @('plugin', 'install', 'creator-hub@creator-hub', '--scope', 'project')) -and
        (Roda $claude @('plugin', 'update', 'creator-hub@creator-hub', '--scope', 'project')))
    } finally {
      Pop-Location
    }
  }

  function PluginLigado($claude) {
    Push-Location -LiteralPath $EDICOES
    try {
      if (-not (Roda $claude @('plugin', 'list', '--json'))) { return $false }
      # O Roda junta o stderr na saida: o JSON e o que esta entre o primeiro [ e o ultimo ].
      $t = $E.saida
      $i = $t.IndexOf('[')
      $f = $t.LastIndexOf(']')
      if ($i -lt 0 -or $f -lt $i) { return $false }
      foreach ($p in ($t.Substring($i, $f - $i + 1) | ConvertFrom-Json)) {
        if ($p.id -eq 'creator-hub@creator-hub' -and $p.enabled) { return $true }
      }
      return $false
    } catch {
      Registra "lista de plugins -> $_"
      return $false
    } finally {
      Pop-Location
    }
  }

  function InstalarPlugin {
    if (Test-Path -LiteralPath (Join-Path $EDICOES '.claude/skills/novo-video/SKILL.md')) {
      $E.empresa = $true
      Linha 'Plugin do kit: este computador j\u00e1 tem o kit da empresa na pasta Edicoes. N\u00e3o instalei, para n\u00e3o misturar os dois.'
      return
    }
    $claude = AcharClaude
    Registra "CLAUDE_CODE_EXECPATH: $(SemUsuario $env:CLAUDE_CODE_EXECPATH)"
    Registra "Programa do Claude usado: $(SemUsuario $claude)"
    if ($CHECAR) {
      if (-not $claude) {
        Linha 'Plugin do kit: s\u00f3 d\u00e1 para conferir de dentro do app do Claude.'
      } elseif (PluginLigado $claude) {
        Linha 'Plugin do kit: ok'
      } else {
        Linha 'Plugin do kit: falta'
        AnotarFalha 'Plugin do kit'
      }
      return
    }
    Write-Host -NoNewline (A '  Plugin do kit: baixando... ')
    $E.erro = ''
    if (-not (BaixarMarketplace)) {
      Write-Host (A 'n\u00e3o deu certo')
      AnotarFalha "Plugin do kit: $($E.erro)"
      return
    }
    Write-Host 'pronto'
    if (-not $claude) {
      Linha 'Plugin do kit: falta ligar.'
      AnotarFalha 'Plugin do kit: n\u00e3o achei o programa do Claude neste computador. Pe\u00e7a ao Claude, no app, para rodar este mesmo comando de novo com o caminho do programa dele em CLAUDE_CODE_EXECPATH.'
      return
    }
    Write-Host -NoNewline (A '  Plugin do kit: ligando na pasta Edicoes... ')
    if ((LigarPlugin $claude) -and (PluginLigado $claude)) {
      Write-Host 'pronto'
      return
    }
    Write-Host (A 'n\u00e3o deu certo')
    AnotarFalha 'Plugin do kit: n\u00e3o consegui ligar o plugin na pasta Edicoes. Rode o instalador de novo.'
  }

  # -------------------------------------------------------------------------
  # Modo ChatGPT: o app do ChatGPT roda o kit pelo Codex, e os comandos dele vao para o PowerShell. As ferramentas
  # do kit sao em bash, entao cada uma e chamada pelo Git Bash com o caminho inteiro: so "bash" pode abrir o WSL.
  # As skills vao para Edicoes\.agents\skills (ferramentas/chatgpt/preparar.cjs). O login a pessoa faz nas configuracoes
  # do app (Plugins, aba MCPs): o "codex mcp add" abre o navegador e fica esperando, entao a linha do conector e escrita direto no arquivo.

  function AcharGitBash {
    $pastas = @()
    foreach ($chave in @('HKLM:\SOFTWARE\GitForWindows', 'HKCU:\SOFTWARE\GitForWindows')) {
      try { $pastas += (Get-ItemProperty -LiteralPath $chave -Name 'InstallPath' -ErrorAction Stop).InstallPath } catch {}
    }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) { if ($base) { $pastas += (Join-Path $base 'Git') } }
    if ($env:LOCALAPPDATA) { $pastas += (Join-Path $env:LOCALAPPDATA 'Programs\Git') }
    foreach ($pasta in $pastas) {
      if (-not $pasta) { continue }
      $exe = Join-Path $pasta 'bin\bash.exe'
      if ((Test-Path -LiteralPath $exe -PathType Leaf) -and ((PrimeiraLinha $exe @('--version')) -match 'GNU bash')) { return $exe }
    }
    return ''
  }

  # O programa do Codex so serve para conferir o conector e as regras. Onde o app o guarda no Windows nao e fixo:
  # vale o do PATH ou o de um Codex aberto agora.
  function AcharCodex {
    foreach ($c in @(Get-Command 'codex.exe', 'codex.cmd' -CommandType Application -ErrorAction SilentlyContinue)) {
      if ((PrimeiraLinha $c.Source @('--version')) -match 'codex') { return $c.Source }
    }
    foreach ($p in @(Get-Process -Name 'codex' -ErrorAction SilentlyContinue)) {
      if ($p.Path -and ((PrimeiraLinha $p.Path @('--version')) -match 'codex')) { return $p.Path }
    }
    return ''
  }

  function GravarTexto($arquivo, $texto) { [IO.File]::WriteAllText($arquivo, $texto, (New-Object Text.UTF8Encoding($false))) }
  function LerTexto($arquivo) { [IO.File]::ReadAllText($arquivo, (New-Object Text.UTF8Encoding($false))) }

  # Qualquer forma de declarar o fabrica conta: duas declaracoes quebrariam a configuracao inteira do app.
  function ConectorCadastrado {
    if (-not (Test-Path -LiteralPath $CODEX_CONFIG)) { return $false }
    return ((LerTexto $CODEX_CONFIG) -match '(?m)mcp_servers\.fabrica|^\s*fabrica\s*=')
  }

  function LigarConector($codex) {
    if (ConectorCadastrado) { Linha 'Conector fabrica no ChatGPT: ok'; return }
    if (-not $codex) {
      $E.semCodex = $true
      Linha 'Conector fabrica no ChatGPT: n\u00e3o achei o programa do ChatGPT. O que fazer est\u00e1 no fim.'
      return
    }
    Write-Host -NoNewline (A '  Conector fabrica no ChatGPT: cadastrando... ')
    $existia = Test-Path -LiteralPath $CODEX_CONFIG
    $antes = ''
    try {
      if ($existia) { $antes = LerTexto $CODEX_CONFIG }
      NovaPasta $CODEX_CASA
      # uma tabela nova no fim do arquivo e TOML valido
      GravarTexto $CODEX_CONFIG ($antes + "`n[mcp_servers.fabrica]`nurl = `"$KIT_MCP_URL`"`n")
      if (Roda $codex @('mcp', 'get', 'fabrica')) { Write-Host 'pronto'; return }
    } catch { Registra "conector -> $_" }
    # o app da pessoa nao pode ficar pior do que estava
    try {
      if ($existia) { GravarTexto $CODEX_CONFIG $antes } elseif (Test-Path -LiteralPath $CODEX_CONFIG) { Remove-Item -LiteralPath $CODEX_CONFIG -Force -ErrorAction Stop }
    } catch { Registra "conector, volta -> $_" }
    Write-Host (A 'n\u00e3o deu certo')
    AnotarFalha "Conector fabrica no ChatGPT: n\u00e3o consegui cadastrar. Nas configura\u00e7\u00f5es do app do ChatGPT (Ctrl + v\u00edrgula), em Plugins, na aba MCPs, clique em Adicionar e em Adicionar servidor MCP: nome fabrica, endere\u00e7o $KIT_MCP_URL."
  }

  function EhNosso($arquivo) {
    return ((Test-Path -LiteralPath $arquivo) -and ((LerTexto $arquivo) -like '*creator-hub: gerado*'))
  }

  # O arquivo novo so vai para o lugar depois que o proprio Codex o le e libera um script, quando da para conferir.
  function LigarRegras($codex, $bash) {
    Write-Host -NoNewline (A '  Regras do kit no ChatGPT: gravando... ')
    $novo = Join-Path $TMP 'creator-hub.rules'
    $plugin = Join-Path $MKT 'plugins\creator-hub'
    if (-not (Roda $NODE @((Join-Path $plugin 'ferramentas\chatgpt\preparar.cjs'), '--regras', $plugin, '--bash', $bash, '--saida', $novo))) {
      Write-Host (A 'n\u00e3o deu certo')
      AnotarFalha 'Regras do kit no ChatGPT: n\u00e3o consegui gerar. Rode o instalador de novo.'
      return
    }
    if ($codex) {
      $um = ((Join-Path $plugin 'ferramentas\abrir.sh') -replace '\\', '/')
      $aceitou = (Roda $codex @('execpolicy', 'check', '--rules', $novo, '--', ($bash -replace '\\', '/'), $um)) -and ($E.saida -match '"decision":\s*"allow"')
      if (-not $aceitou) {
        Write-Host (A 'n\u00e3o deu certo')
        AnotarFalha 'Regras do kit no ChatGPT: o app n\u00e3o aceitou as regras. O kit funciona, mas o app vai pedir autoriza\u00e7\u00e3o a cada passo.'
        return
      }
    }
    try {
      NovaPasta (Split-Path -Parent $CODEX_REGRAS)
      Move-Item -LiteralPath $novo -Destination $CODEX_REGRAS -Force -ErrorAction Stop
      Write-Host 'pronto'
    } catch {
      Registra "regras -> $_"
      Write-Host (A 'n\u00e3o deu certo')
      AnotarFalha 'Regras do kit no ChatGPT: n\u00e3o consegui gravar. Rode o instalador de novo.'
    }
  }

  function PastaChatgptPronta {
    return ((Test-Path -LiteralPath (Join-Path $EDICOES '.agents\skills\novo-video\SKILL.md')) -and
      (Test-Path -LiteralPath (Join-Path $EDICOES '.agents\skills\.creator-hub.json')) -and
      (EhNosso (Join-Path $EDICOES 'AGENTS.md')))
  }

  function InstalarChatgpt {
    if (Test-Path -LiteralPath (Join-Path $EDICOES '.claude/skills/novo-video/SKILL.md')) {
      $E.empresa = $true
      Linha 'Kit para o ChatGPT: este computador j\u00e1 tem o kit da empresa na pasta Edicoes. N\u00e3o instalei, para n\u00e3o misturar os dois.'
      return
    }
    $bash = AcharGitBash
    Registra "Git Bash: $(SemUsuario $bash)"
    if ($bash) {
      Linha 'Git Bash: ok'
    } else {
      Linha 'Git Bash: falta'
      AnotarFalha 'Git Bash: as ferramentas do kit precisam do Git para Windows. Instale por git-scm.com/download/win, deixando tudo como vem marcado, e rode o instalador de novo.'
    }
    if ($CHECAR) {
      if (PastaChatgptPronta) { Linha 'Pasta Edicoes para o ChatGPT: ok' } else { Linha 'Pasta Edicoes para o ChatGPT: falta'; AnotarFalha 'Pasta Edicoes para o ChatGPT' }
      if (ConectorCadastrado) { Linha 'Conector fabrica no ChatGPT: ok' } else { Linha 'Conector fabrica no ChatGPT: falta'; AnotarFalha 'Conector fabrica no ChatGPT' }
      if (EhNosso $CODEX_REGRAS) { Linha 'Regras do kit no ChatGPT: ok' } else { Linha 'Regras do kit no ChatGPT: falta'; AnotarFalha 'Regras do kit no ChatGPT' }
      return
    }
    if (-not $bash) { return }
    if (-not (ConferirNode)) { AnotarFalha 'Pasta Edicoes para o ChatGPT: depende do Node, que n\u00e3o ficou pronto.'; return }
    Write-Host -NoNewline (A '  Kit para o ChatGPT: baixando... ')
    $E.erro = ''
    if (-not (BaixarMarketplace)) {
      Write-Host (A 'n\u00e3o deu certo')
      AnotarFalha "Kit para o ChatGPT: $($E.erro)"
      return
    }
    Write-Host 'pronto'
    Write-Host -NoNewline (A '  Pasta Edicoes para o ChatGPT: preparando... ')
    $plugin = Join-Path $MKT 'plugins\creator-hub'
    if (-not ((Roda $NODE @((Join-Path $plugin 'ferramentas\chatgpt\preparar.cjs'), $plugin, $EDICOES, '--bash', $bash)) -and (PastaChatgptPronta))) {
      Write-Host (A 'n\u00e3o deu certo')
      AnotarFalha 'Pasta Edicoes para o ChatGPT: n\u00e3o consegui preparar as instru\u00e7\u00f5es do kit. Rode o instalador de novo.'
      return
    }
    Write-Host 'pronto'
    foreach ($l in ($E.saida -split "`n")) { if ($l -match '^ATEN') { Linha $l } }
    $codex = AcharCodex
    Registra "Programa do ChatGPT usado: $(SemUsuario $codex)"
    LigarRegras $codex $bash
    LigarConector $codex
  }

  function Resumo {
    Titulo 'Resumo'
    if ($FALHAS.Count -eq 0) {
      if ($CHECAR) { Linha 'Tudo instalado.' } else { Linha 'Tudo pronto: programas, transcri\u00e7\u00e3o, ferramentas de v\u00eddeo e pasta Edicoes.' }
      if ($E.empresa) {
        Linha 'Este computador continua usando o kit da empresa.'
      } elseif ((-not $CHECAR) -and $CHATGPT) {
        Linha 'Agora feche o app do ChatGPT e abra de novo, para ele enxergar o kit.'
        if ($E.semCodex) {
          Linha "N\u00e3o consegui conferir o app do ChatGPT. Nas configura\u00e7\u00f5es dele (Ctrl + v\u00edrgula), em Plugins, na aba MCPs, clique em Adicionar e em Adicionar servidor MCP: nome fabrica, tipo Streamable HTTP, endere\u00e7o $KIT_MCP_URL."
        }
        Linha 'Nas configura\u00e7\u00f5es do app (Ctrl + v\u00edrgula), entre em Plugins, na aba MCPs, e clique em Autenticar no fabrica. Entre com o e-mail da compra e o c\u00f3digo que chega nele.'
        Linha 'Depois, no Codex, clique em Novo chat, escolha o projeto Edicoes (a pasta fica na sua pasta de usu\u00e1rio) e escreva: $fabrica confere a instala\u00e7\u00e3o'
      } elseif (-not $CHECAR) {
        Linha 'Agora abra uma sess\u00e3o NOVA no app do Claude, na pasta Edicoes (na sua pasta de usu\u00e1rio), e digite /fabrica.'
        Linha 'A sess\u00e3o que est\u00e1 aberta agora n\u00e3o enxerga o plugin.'
        Linha 'Se o kit pedir login, digite /mcp nessa sess\u00e3o nova do app e escolha fabrica. Funciona ali mesmo, sem abrir terminal.'
      }
      return
    }
    Linha "$($FALHAS.Count) item(ns) com problema:"
    foreach ($f in $FALHAS) { Write-Host "  - $f" }
    # O Git o instalador nao resolve: sem esta linha, a pessoa roda de novo e cai no mesmo aviso.
    $resto = $FALHAS.Count
    $semChecar = 'Rode o instalador sem --checar para resolver.'
    $deNovo = 'Basta rodar o instalador de novo: ele continua de onde parou.'
    if ($E.semGit) {
      $resto = $resto - 1
      $semChecar = 'Para os outros itens, rode o instalador sem --checar.'
      $deNovo = 'Para os outros itens, basta rodar o instalador de novo: ele continua de onde parou.'
      Linha 'O Git \u00e9 voc\u00ea quem instala, pelo endere\u00e7o acima: rodar o instalador de novo n\u00e3o resolve essa parte.'
    }
    if ($resto -le 0) { return }
    if ($CHECAR) {
      Linha $semChecar
    } else {
      Linha ($deNovo + ' Se repetir, mostre esta mensagem ao ' + $APP + ' (detalhes em .creator-hub/instalador.log, na sua pasta de usu\u00e1rio).')
    }
  }

  if (-not [Environment]::Is64BitOperatingSystem) {
    Write-Host (A 'O kit precisa do Windows de 64 bits, e este computador \u00e9 de 32 bits.')
    $global:LASTEXITCODE = 1
    return
  }

  try {
    if ($CHECAR) {
      $TMP = Join-Path ([IO.Path]::GetTempPath()) "creator-hub-$PID"
      $LOG = $null
    } else {
      $TMP = Join-Path $RAIZ '.tmp'   # no mesmo disco do destino: mover entre discos falha no 5.1
      $LOG = Join-Path $RAIZ 'instalador.log'
    }
    try {
      if (Test-Path -LiteralPath $TMP) { Remove-Item -LiteralPath $TMP -Recurse -Force -ErrorAction Stop }
      NovaPasta $TMP
      if ($LOG) { Set-Content -LiteralPath $LOG -Value '' -Encoding UTF8 -ErrorAction Stop }
    } catch {
      Write-Host (A 'N\u00e3o consegui criar a pasta do kit na sua pasta de usu\u00e1rio.')
      $global:LASTEXITCODE = 1
      return
    }

    $env:PATH = $BIN + [IO.Path]::PathSeparator + $env:PATH
    # Tudo fica dentro de .creator-hub, e nada de Python do sistema nem configuracao de fora.
    $env:UV_CACHE_DIR = Join-Path $RAIZ 'cache\uv'
    $env:UV_PYTHON_INSTALL_DIR = Join-Path $RAIZ 'python'
    $env:UV_PYTHON_BIN_DIR = Join-Path $RAIZ 'python\bin'
    $env:UV_PYTHON_PREFERENCE = 'only-managed'
    $env:UV_PYTHON_INSTALL_REGISTRY = '0'
    $env:UV_NO_CONFIG = '1'
    $env:UV_EXCLUDE_NEWER = $PYTHON_PACOTES_ATE
    $env:NPM_CONFIG_CACHE = Join-Path $RAIZ 'cache\npm'
    $env:NPM_CONFIG_UPDATE_NOTIFIER = 'false'
    $env:MPLCONFIGDIR = Join-Path $TMP 'matplotlib'
    $env:PYTHONUTF8 = '1'
    # Sem telemetria e sem procurar atualizacao nos comandos deste instalador.
    $env:DO_NOT_TRACK = '1'
    $env:HYPERFRAMES_NO_TELEMETRY = '1'
    $env:HYPERFRAMES_NO_UPDATE_CHECK = '1'
    Remove-Item Env:VIRTUAL_ENV, Env:PYTHONHOME, Env:PYTHONPATH -ErrorAction SilentlyContinue

    if ($CHATGPT) { Titulo 'Kit de edi\u00e7\u00e3o do Creator Hub, para o app do ChatGPT' } else { Titulo 'Kit de edi\u00e7\u00e3o do Creator Hub' }
    $livre = $null
    try { $livre = [math]::Floor((Get-PSDrive -Name ($HOME.Substring(0, 1)) -ErrorAction Stop).Free / 1GB) } catch {}
    if ($null -ne $livre) {
      Linha "Windows 64 bits, $livre GB livres no disco"
      if ($livre -lt 30) { Aviso 'pouco espa\u00e7o no disco. O kit ocupa cerca de 4 GB, contando o modelo de transcri\u00e7\u00e3o, e cada v\u00eddeo pede mais alguns. Libere espa\u00e7o assim que puder.' }
    } else {
      Linha 'Windows 64 bits'
    }

    Titulo 'Programas'
    ConferirGit
    [void](Passo "Node $NODE_VERSAO" 'ConferirNode' 'InstalarNode' 'baixando')
    [void](Passo "ffmpeg $FFMPEG_VERSAO" 'ConferirFfmpeg' 'InstalarFfmpeg' 'baixando')
    [void](Passo "ffprobe $FFMPEG_VERSAO" 'ConferirFfprobe' 'InstalarFfmpeg' 'baixando')
    [void](Passo "uv $UV_VERSAO" 'ConferirUv' 'InstalarUv' 'baixando')

    Titulo 'Transcri\u00e7\u00e3o e cortes'
    if (Passo 'video-use' 'ConferirVideoUse' 'InstalarVideoUse' 'baixando') {
      [void](Passo 'Transcri\u00e7\u00e3o local' 'ConferirTranscricao' 'InstalarTranscricao' 'copiando')
      if (ConferirUv) {
        if (Passo 'Ambiente de transcri\u00e7\u00e3o' 'ConferirAmbiente' 'InstalarAmbiente' 'preparando (alguns minutos)') { PlacaNvidia }
      } else {
        AnotarFalha 'Ambiente de transcri\u00e7\u00e3o: depende do uv, que n\u00e3o ficou pronto.'
      }
      [void](Passo 'Acentos no Python' 'ConferirUtf8' 'InstalarUtf8' 'ajustando')
    }

    Titulo 'Ferramentas de v\u00eddeo'
    if (ConferirNode) {
      $pacotesOk = Passo 'HyperFrames e Chrome' 'ConferirPacotes' 'InstalarPacotes' 'instalando (alguns minutos)'
      if ($pacotesOk -and -not $CHECAR) { [void](Roda $NODE @($HF_CLI, 'telemetry', 'disable')) }
    } else {
      AnotarFalha 'HyperFrames e Chrome: depende do Node, que n\u00e3o ficou pronto.'
    }

    Titulo 'Sua pasta de trabalho'
    if (Test-Path -LiteralPath $EDICOES) {
      Linha 'Pasta Edicoes: ok'
    } elseif ($CHECAR) {
      Linha 'Pasta Edicoes: falta'
      AnotarFalha 'Pasta Edicoes'
    } else {
      try {
        NovaPasta $EDICOES
        Linha 'Pasta Edicoes: criada'
      } catch {
        Linha 'Pasta Edicoes: n\u00e3o deu certo'
        AnotarFalha 'Pasta Edicoes: n\u00e3o consegui criar a pasta na sua pasta de usu\u00e1rio.'
      }
    }
    if ($CHATGPT) {
      InstalarChatgpt
    } else {
      CopiarInicial 'CLAUDE.md'
      CopiarInicial '.claude/settings.json'
      InstalarPlugin
    }

    # O cache so serve para retomar uma instalacao interrompida.
    if ((-not $CHECAR) -and $FALHAS.Count -eq 0) {
      Remove-Item -LiteralPath (Join-Path $RAIZ 'cache') -Recurse -Force -ErrorAction SilentlyContinue
    }

    Resumo
    if ($FALHAS.Count -eq 0) { $global:LASTEXITCODE = 0 } else { $global:LASTEXITCODE = 1 }
  } finally {
    if ($TMP) { Remove-Item -LiteralPath $TMP -Recurse -Force -ErrorAction SilentlyContinue }
  }
} @args

# Rodando do arquivo, devolve o resultado para quem chamou. No iex, o exit fecharia a janela da pessoa.
if ($PSCommandPath) { exit $LASTEXITCODE }
