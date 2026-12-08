// O Estúdio de Reels no kit: o instalar_estudio.sh (confere o que o comando da ferramenta baixar_estudio instalou) e o
// estudio.sh (as ferramentas da skill). Casa, kit e pacote de mentira num diretório temporário; nada vem da rede.
// Uso: node --test teste/*.test.cjs
const assert = require("node:assert/strict");
const { execFile, spawnSync } = require("node:child_process");
const fs = require("node:fs");
const http = require("node:http");
const os = require("node:os");
const path = require("node:path");
const { test } = require("node:test");

const RAIZ = path.join(__dirname, "..");
const PLUGIN = path.join(RAIZ, "plugins/creator-hub");
const INSTALAR = path.join(PLUGIN, "ferramentas/instalar_estudio.sh");
const ESTUDIO = path.join(PLUGIN, "ferramentas/estudio/estudio.sh");
const SKILL = path.join(PLUGIN, "skills/estudio/SKILL.md");
const PATH_BASE = "/usr/bin:/bin";
const VERSAO = "estudio teste1 (2026-12-05)";

const pastaNova = () => fs.mkdtempSync(path.join(os.tmpdir(), "estudio-"));

function escrever(arquivo, texto, modo) {
  fs.mkdirSync(path.dirname(arquivo), { recursive: true });
  fs.writeFileSync(arquivo, texto, modo ? { mode: modo } : undefined);
}
const programa = (arquivo, corpo) => escrever(arquivo, `#!/bin/bash\n${corpo}\n`, 0o755);

// O Python do kit, de mentira: aceita as conferências do instalador e mostra o que recebeu.
const PYTHON = `case "$1" in
  -c) exit 0 ;;
  *pico_mistura.py) echo "\${MISTURA:-2 efeitos · pico da voz -2.30 dB · pico da mistura -2.30 dB · OK}" ;;
  *) echo "py $*" ;;
esac`;

// O que o instalador do Creator Hub deixa em ~/.creator-hub. O node é o de verdade: o estudio.sh usa o do kit.
function kitDeMentira(casa, { python = PYTHON, exe = "", ffmpeg = "" } = {}) {
  const kit = path.join(casa, ".creator-hub");
  escrever(path.join(kit, "pacotes/node_modules/hyperframes/package.json"), "{}");
  escrever(path.join(kit, "video-use/helpers/transcribe_local.py"), "");
  programa(path.join(kit, "video-use/.venv/bin/python"), python);
  programa(path.join(kit, "video-use/.venv/bin/python3"), "echo python3 do kit");
  fs.mkdirSync(path.join(kit, "bin"), { recursive: true });
  fs.symlinkSync(process.execPath, path.join(kit, `bin/node${exe}`));
  if (ffmpeg) fs.symlinkSync(ffmpeg, path.join(kit, "bin/ffmpeg"));
  else programa(path.join(kit, `bin/ffmpeg${exe}`), "exit 0");
  programa(path.join(kit, `bin/ffprobe${exe}`), "exit 0");
  return kit;
}

// Um pacote com a forma do de verdade (./VERSAO, ./servidor.cjs, ./esperar.cjs, ./base, ./modelos), com programas que
// só mostram o que receberam.
function pacoteDeMentira(destino, { versao = VERSAO, semVersao = false } = {}) {
  const p = pastaNova();
  if (!semVersao) escrever(path.join(p, "VERSAO"), `${versao}\n`);
  escrever(path.join(p, "servidor.cjs"), 'console.log("servidor " + process.argv.slice(2).join(" "));\n');
  escrever(path.join(p, "esperar.cjs"), 'console.log("esperar " + process.argv.slice(2).join(" "));\n');
  escrever(path.join(p, "LEIA.md"), "guia\n");
  escrever(path.join(p, "base/eco.cjs"), 'console.log("cjs " + process.argv.slice(2).join(" "));\n');
  escrever(path.join(p, "base/eco.py"), "");
  escrever(path.join(p, "base/eco.sh"), 'echo "sh $*"\ncommand -v python3\n');
  escrever(path.join(p, "base/medir.cjs"), 'console.log(process.env.MEDIR || "3 elemento(s) medidos. todas as telas dentro da margem segura");\n');
  escrever(path.join(p, "base/pico_mistura.py"), "");
  escrever(path.join(p, "modelos/m/gerar.cjs"), 'console.log("gerar " + process.argv.slice(2).join(" "));\n');
  const r = spawnSync("/usr/bin/tar", ["-czf", destino, "-C", p, "."], { encoding: "utf8", env: { PATH: PATH_BASE, COPYFILE_DISABLE: "1" } });
  assert.equal(r.status, 0, r.stderr);
  return destino;
}

// O comando que a ferramenta baixar_estudio devolve, com cp no lugar do curl: só baixa o pacote (o --create-dirs cria a pasta).
function comandoDoServidor(casa, pacote) {
  const comando = 'mkdir -p ~/.creator-hub && cp "$PACOTE" ~/.creator-hub/estudio.tar.gz';
  const r = spawnSync("/bin/bash", ["-c", comando], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, PACOTE: pacote } });
  assert.equal(r.status, 0, r.stderr);
}

// O pacote extraído à mão, para comparar com o que o instalador deixa.
function extrairNaMao(casa) {
  const comando = "mkdir -p ~/.creator-hub/estudio && cd ~/.creator-hub/estudio && tar -xzf ../estudio.tar.gz";
  const r = spawnSync("/bin/bash", ["-c", comando], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa } });
  assert.equal(r.status, 0, r.stderr);
}

const instalar = (casa) => spawnSync("/bin/bash", [INSTALAR], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa } });
const estudio = (casa, args, env = {}) => spawnSync("/bin/bash", [ESTUDIO, ...args], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, ...env } });
const pastaEstudio = (casa) => path.join(casa, ".creator-hub/estudio");

// Todos os arquivos de uma pasta, com o conteúdo, para comparar duas instalações.
function arvore(pasta) {
  return fs.readdirSync(pasta, { withFileTypes: true, recursive: true })
    .filter((d) => d.isFile())
    .map((d) => path.join(d.parentPath ?? d.path, d.name))
    .sort()
    .map((arq) => `${path.relative(pasta, arq)}=${fs.readFileSync(arq, "utf8")}`);
}

// Casa com o kit e o Estúdio no lugar, como fica depois do comando da ferramenta e do instalar_estudio.sh.
// (Com um kit de mentira incompleto o instalador sai com 1, mas já extraiu: é o que os testes de "falta no kit" usam.)
function casaComEstudio(opcoes) {
  const casa = pastaNova();
  kitDeMentira(casa, opcoes);
  comandoDoServidor(casa, pacoteDeMentira(path.join(pastaNova(), "pacote.tar.gz")));
  instalar(casa);
  assert.ok(fs.existsSync(path.join(pastaEstudio(casa), "VERSAO")), "o instalador extraiu o pacote");
  return casa;
}

// ---------------------------------------------------------------------------
// instalar_estudio.sh

test("instalar: sem o Estúdio e sem o pacote, diz para chamar a ferramenta e não cria nada", () => {
  const casa = pastaNova();
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /Falta o Estúdio de Reels/);
  assert.match(r.stdout, /baixar_estudio/);
  assert.ok(!fs.existsSync(pastaEstudio(casa)));
});

test("instalar: depois do comando da ferramenta, instala; de novo, só confere (a versão e o que o Estúdio usa do kit)", () => {
  const casa = pastaNova();
  kitDeMentira(casa);
  comandoDoServidor(casa, pacoteDeMentira(path.join(pastaNova(), "pacote.tar.gz")));
  assert.ok(!fs.existsSync(pastaEstudio(casa)), "o comando da ferramenta só baixa");
  const primeira = instalar(casa);
  assert.equal(primeira.status, 0, primeira.stdout + primeira.stderr);
  assert.match(primeira.stdout, /Estúdio de Reels instalado \(versão estudio teste1/);
  assert.match(primeira.stdout, /tudo no lugar/);
  const antes = arvore(pastaEstudio(casa));
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, new RegExp(`já instalado \\(versão ${VERSAO.replace(/[()]/g, "\\$&")}\\)`));
  assert.match(r.stdout, /tudo no lugar/);
  assert.deepEqual(arvore(pastaEstudio(casa)), antes);
  // rodar de novo dá a mesma resposta
  assert.equal(instalar(casa).stdout, r.stdout);
});

test("instalar: com o pacote baixado e a pasta faltando, extrai e fica igual ao pacote extraído à mão", () => {
  const pacote = pacoteDeMentira(path.join(pastaNova(), "pacote.tar.gz"));
  const referencia = pastaNova();
  comandoDoServidor(referencia, pacote);
  extrairNaMao(referencia);

  const casa = pastaNova();
  kitDeMentira(casa);
  comandoDoServidor(casa, pacote);
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /Estúdio de Reels instalado \(versão estudio teste1/);
  assert.deepEqual(arvore(pastaEstudio(casa)), arvore(pastaEstudio(referencia)));
});

test("instalar: extração que parou no meio é completada", () => {
  const casa = casaComEstudio();
  const inteira = arvore(pastaEstudio(casa));
  fs.renameSync(path.join(pastaEstudio(casa), "servidor.cjs"), path.join(casa, "servidor-tirado.cjs"));
  fs.renameSync(path.join(pastaEstudio(casa), "base"), path.join(casa, "base-tirada"));
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /Estúdio de Reels instalado/);
  assert.deepEqual(arvore(pastaEstudio(casa)), inteira);
});

test("instalar: versão nova por cima da antiga, sem apagar o que a pessoa tem na pasta", () => {
  const casa = pastaNova();
  kitDeMentira(casa);
  const e = pastaEstudio(casa);
  escrever(path.join(e, "VERSAO"), "estudio velho (2026-12-01)\n");
  escrever(path.join(e, "base/eco.cjs"), "// antigo\n");
  escrever(path.join(e, "pedidos/2026-12-05-aula/pedido.json"), '{"modelo":"aula"}\n');
  escrever(path.join(e, "minha-nota.txt"), "minha\n");
  pacoteDeMentira(path.join(casa, ".creator-hub/estudio.tar.gz"));

  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /Estúdio de Reels instalado \(versão estudio teste1/);
  assert.equal(fs.readFileSync(path.join(e, "VERSAO"), "utf8"), `${VERSAO}\n`);
  assert.match(fs.readFileSync(path.join(e, "base/eco.cjs"), "utf8"), /console\.log/);
  assert.equal(fs.readFileSync(path.join(e, "pedidos/2026-12-05-aula/pedido.json"), "utf8"), '{"modelo":"aula"}\n');
  assert.equal(fs.readFileSync(path.join(e, "minha-nota.txt"), "utf8"), "minha\n");
  assert.ok(fs.existsSync(path.join(casa, ".creator-hub/estudio.tar.gz")), "o pacote baixado também fica");
});

test("instalar: download cortado no meio não é usado, e o Estúdio que já estava continua", () => {
  const casa = casaComEstudio();
  const antes = arvore(pastaEstudio(casa));
  const pacote = path.join(casa, ".creator-hub/estudio.tar.gz");
  fs.writeFileSync(pacote, fs.readFileSync(pacote).subarray(0, 200));
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /veio incompleto e não foi usado/);
  assert.match(r.stdout, /já instalado/);
  assert.deepEqual(arvore(pastaEstudio(casa)), antes);
});

test("instalar: download cortado e nenhum Estúdio: para e manda baixar de novo", () => {
  const casa = pastaNova();
  kitDeMentira(casa);
  const inteiro = pacoteDeMentira(path.join(pastaNova(), "pacote.tar.gz"));
  fs.writeFileSync(path.join(casa, ".creator-hub/estudio.tar.gz"), fs.readFileSync(inteiro).subarray(0, 200));
  const r = instalar(casa);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /veio incompleto: chame baixar_estudio de novo/);
  assert.ok(!fs.existsSync(path.join(pastaEstudio(casa), "VERSAO")));
});

test("instalar: pacote sem o VERSAO não é instalado (sem ele, os pedidos iriam para dentro do Estúdio)", () => {
  const casa = pastaNova();
  kitDeMentira(casa);
  pacoteDeMentira(path.join(casa, ".creator-hub/estudio.tar.gz"), { semVersao: true });
  const r = instalar(casa);
  assert.equal(r.status, 1);
  assert.ok(!fs.existsSync(path.join(pastaEstudio(casa), "servidor.cjs")));
});

test("instalar: diz o que falta no kit para o Estúdio funcionar", () => {
  const casa = pastaNova();
  comandoDoServidor(casa, pacoteDeMentira(path.join(pastaNova(), "pacote.tar.gz")));
  const r = instalar(casa);
  assert.equal(r.status, 1);
  for (const nome of ["Node", "ffmpeg", "ffprobe", "programa de vídeo", "transcrição", "Python"]) assert.match(r.stdout, new RegExp(`- ${nome} \\(`), nome);
  assert.match(r.stdout, /Rode o instalador do Creator Hub de novo/);
  assert.doesNotMatch(r.stdout, /tudo no lugar/);
});

test("instalar: avisa quando falta pacote do Python (numpy, Pillow ou a transcrição)", () => {
  const semNumpy = casaComEstudio({ python: 'case "$*" in *"import numpy, PIL"*) exit 1 ;; esac\nexit 0' });
  const r1 = instalar(semNumpy);
  assert.equal(r1.status, 1);
  assert.match(r1.stdout, /pacotes do Python: numpy e Pillow/);

  const semTranscricao = casaComEstudio({ python: 'case "$*" in *find_spec*) exit 1 ;; esac\nexit 0' });
  const r2 = instalar(semTranscricao);
  assert.equal(r2.status, 1);
  assert.match(r2.stdout, /pacote de transcrição do Python \(mlx-whisper ou faster-whisper\)/);
  assert.doesNotMatch(r2.stdout, /numpy/);
});

test("instalar: aceita os programas com o nome do Windows (.exe)", () => {
  const casa = casaComEstudio({ exe: ".exe" });
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /tudo no lugar/);
});

test("instalar: avisa dos efeitos sonoros só quando eles não estão instalados", () => {
  const casa = casaComEstudio();
  assert.match(instalar(casa).stdout, /Efeitos sonoros: ainda não instalados/);
  escrever(path.join(casa, ".creator-hub/efeitos/kit.json"), "{}");
  assert.doesNotMatch(instalar(casa).stdout, /Efeitos sonoros/);
});

test("instalar e estudio: nenhum dos dois apaga arquivo", () => {
  for (const script of [INSTALAR, ESTUDIO]) {
    const linhas = fs.readFileSync(script, "utf8").split("\n").filter((l) => !l.trim().startsWith("#"));
    for (const l of linhas) assert.doesNotMatch(l, /(^|[\s;&|(])(rm|rmdir|unlink)\s/, `${path.basename(script)}: ${l.trim()}`);
  }
});

// ---------------------------------------------------------------------------
// estudio.sh

test("estudio: sem o kit ou sem o Estúdio, para dizendo o que fazer", () => {
  const semKit = pastaNova();
  const r1 = estudio(semKit, ["abrir"]);
  assert.equal(r1.status, 1);
  assert.match(r1.stdout, /O kit não está instalado neste computador/);

  const semEstudio = pastaNova();
  kitDeMentira(semEstudio);
  const r2 = estudio(semEstudio, ["abrir"]);
  assert.equal(r2.status, 1);
  assert.match(r2.stdout, /Falta o Estúdio de Reels: rode bash instalar_estudio\.sh/);
});

test("estudio: comando desconhecido mostra o uso, com todos os comandos", () => {
  const r = estudio(casaComEstudio(), ["qualquer"]);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /^As ferramentas do Estúdio de Reels/);
  for (const comando of ["abrir", "esperar", "transcrever", "sem-imagem", "rodar", "conferir", "renderizar"]) assert.match(r.stdout, new RegExp(`^  ${comando} `, "m"), comando);
  assert.doesNotMatch(r.stdout, /set -e/);
});

test("estudio rodar: chama o programa do pacote com o Node ou o Python do kit, ou com o bash", () => {
  const casa = casaComEstudio();
  const cjs = estudio(casa, ["rodar", "base/eco.cjs", "um", "dois três"]);
  assert.equal(cjs.status, 0, cjs.stderr);
  assert.equal(cjs.stdout, "cjs um dois três\n");

  const py = estudio(casa, ["rodar", "base/eco.py", "a b"]);
  assert.equal(py.stdout, `py ${path.join(fs.realpathSync(casa), ".creator-hub/estudio/base/eco.py")} a b\n`);

  const motor = estudio(casa, ["rodar", "modelos/m/gerar.cjs", "/pasta do video/2-legendas"]);
  assert.equal(motor.stdout, "gerar /pasta do video/2-legendas\n");
});

test("estudio rodar: aceita o caminho inteiro, como os guias do pacote escrevem", () => {
  const casa = casaComEstudio();
  for (const forma of [`${casa}/.creator-hub/estudio/base/eco.cjs`, "~/.creator-hub/estudio/base/eco.cjs"]) {
    const r = estudio(casa, ["rodar", forma, "x"]);
    assert.equal(r.stdout, "cjs x\n", forma);
  }
});

test("estudio rodar: programa do pacote que chama python3 pelo nome usa o Python do kit", () => {
  const casa = casaComEstudio();
  const r = estudio(casa, ["rodar", "base/eco.sh", "x"]);
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(r.stdout.trim().split("\n"), ["sh x", path.join(casa, ".creator-hub/video-use/.venv/bin/python3")]);
});

test("estudio rodar: só programas .cjs, .py e .sh de dentro do Estúdio", () => {
  const casa = casaComEstudio();
  escrever(path.join(casa, "fora.cjs"), 'console.log("FORA");\n');
  const recusados = ["/etc/hosts", `${casa}/fora.cjs`, "../fora.cjs", "base/../../fora.cjs", "../../fora.cjs", "C:/Users/ana/fora.cjs", "base\\eco.cjs", "base/nao-existe.cjs", "VERSAO", "LEIA.md"];
  for (const alvo of recusados) {
    const r = estudio(casa, ["rodar", alvo]);
    assert.equal(r.status, 1, alvo);
    assert.doesNotMatch(r.stdout, /FORA/, alvo);
    assert.match(r.stdout, /O rodar só chama programas|Não existe no Estúdio/, alvo);
  }
  assert.equal(estudio(casa, ["rodar"]).status, 1);
});

// O estudio.sh pergunta à porta quem está nela. Página de mentira no próprio teste, numa porta sorteada.
function estudioEmParalelo(casa, args) {
  return new Promise((resolve) => {
    execFile("/bin/bash", [ESTUDIO, ...args], { env: { PATH: PATH_BASE, HOME: casa }, encoding: "utf8" }, (erro, stdout, stderr) => {
      resolve({ status: erro ? erro.code : 0, stdout, stderr });
    });
  });
}
async function comPortaOcupada(resposta, corpo) {
  const pedidos = [];
  const servidor = http.createServer((req, res) => {
    pedidos.push(req.url);
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(resposta);
  });
  await new Promise((r) => servidor.listen(0, "127.0.0.1", r));
  try {
    await corpo(servidor.address().port, pedidos);
  } finally {
    servidor.closeAllConnections();
    await new Promise((r) => servidor.close(r));
  }
}
async function portaLivre() {
  const servidor = http.createServer();
  await new Promise((r) => servidor.listen(0, "127.0.0.1", r));
  const { port } = servidor.address();
  await new Promise((r) => servidor.close(r));
  return port;
}

test("estudio abrir: com a porta livre, sobe a página do pacote nessa porta", async () => {
  const casa = casaComEstudio();
  const porta = await portaLivre();
  const r = await estudioEmParalelo(casa, ["abrir", "--porta", String(porta)]);
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, `servidor --porta ${porta}\n`);
});

test("estudio abrir: com o Estúdio já aberto, não sobe outro", async () => {
  const casa = casaComEstudio();
  await comPortaOcupada('{"ok":true,"claudeOuvindo":false,"naFila":0}', async (porta, pedidos) => {
    const r = await estudioEmParalelo(casa, ["abrir", "--porta", String(porta)]);
    assert.equal(r.status, 0, r.stderr);
    assert.equal(r.stdout, `O Estúdio já está aberto em http://127.0.0.1:${porta}/\n`);
    assert.deepEqual(pedidos, ["/api/saude"]);
  });
});

test("estudio abrir: porta ocupada por outro programa: não sobe e sugere a porta seguinte", async () => {
  const casa = casaComEstudio();
  for (const resposta of ['{"nome":"outro programa"}', "<html>outra página</html>"]) {
    await comPortaOcupada(resposta, async (porta) => {
      const r = await estudioEmParalelo(casa, ["abrir", "--porta", String(porta)]);
      assert.equal(r.status, 1);
      assert.match(r.stdout, new RegExp(`A porta ${porta} está ocupada por outro programa`));
      assert.match(r.stdout, new RegExp(`--porta ${porta + 1}`));
      assert.doesNotMatch(r.stdout, /servidor --porta/);
    });
  }
});

test("estudio esperar: com a página aberta, espera o pedido; sem ela, avisa", async () => {
  const casa = casaComEstudio();
  await comPortaOcupada('{"ok":true}', async (porta) => {
    const r = await estudioEmParalelo(casa, ["esperar", "--porta", String(porta)]);
    assert.equal(r.status, 0, r.stderr);
    assert.equal(r.stdout, `esperar --porta ${porta}\n`);
  });
  const livre = await portaLivre();
  const r = await estudioEmParalelo(casa, ["esperar", "--porta", String(livre)]);
  assert.equal(r.status, 2);
  assert.match(r.stdout, /O Estúdio não está aberto/);
  assert.doesNotMatch(r.stdout, /esperar --porta/);
});

test("estudio: a porta tem de ser um número", () => {
  const r = estudio(casaComEstudio(), ["abrir", "--porta", "30950; echo x"]);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /A porta tem de ser um número/);
});

// Uma pasta 2-legendas de mentira, com o programa de vídeo respondendo o que o teste quiser.
function legendasDeMentira() {
  const video = pastaNova();
  const l = path.join(video, "2-legendas");
  escrever(path.join(l, "index.html"), "<html></html>\n");
  escrever(path.join(l, "node_modules/hyperframes/dist/cli.js"), 'console.log("0 error(s), 1 warning(s)");\nprocess.exit(Number(process.env.LINT_SAI || 0));\n');
  return { video, l };
}

test("estudio conferir: página sem erro, margem segura e mistura OK", () => {
  const casa = casaComEstudio();
  const { l } = legendasDeMentira();
  const r = estudio(casa, ["conferir", l]);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /== Página \(lint\) ==\n0 error\(s\)/);
  assert.match(r.stdout, /== Margem segura ==\n3 elemento/);
  assert.match(r.stdout, /== Mistura do som ==\n2 efeitos/);
  assert.match(r.stdout, /Conferência: página sem erro, tudo dentro da margem segura e mistura OK\.\n$/);
});

test("estudio conferir: diz o que falta resolver e sai com erro", () => {
  const casa = casaComEstudio();
  const { l } = legendasDeMentira();
  const casos = [
    [{ LINT_SAI: "1" }, /falta resolver: página\./],
    [{ MEDIR: "2 FORA da margem segura" }, /falta resolver: margem segura\./],
    [{ MISTURA: "pico da mistura +1.20 dB · ESTOURA" }, /falta resolver: mistura do som\./],
    [{ LINT_SAI: "1", MEDIR: "2 FORA", MISTURA: "ESTOURA" }, /falta resolver: página, margem segura, mistura do som\./],
  ];
  for (const [env, esperado] of casos) {
    const r = estudio(casa, ["conferir", l], env);
    assert.equal(r.status, 1, JSON.stringify(env));
    assert.match(r.stdout, esperado);
  }
  const semPagina = estudio(casa, ["conferir", pastaNova()]);
  assert.equal(semPagina.status, 1);
  assert.match(semPagina.stdout, /Falta o index\.html/);
});

test("estudio renderizar: recusa sem a página, sem o corte e por cima de um vídeo que já existe", () => {
  const casa = casaComEstudio();
  const vazio = pastaNova();
  const r1 = estudio(casa, ["renderizar", vazio, path.join(vazio, "saida.mp4")]);
  assert.equal(r1.status, 1);
  assert.match(r1.stdout, /Falta o index\.html/);

  const { video } = legendasDeMentira();
  const saida = path.join(video, "Prontos/saida.mp4");
  const r2 = estudio(casa, ["renderizar", video, saida]);
  assert.equal(r2.status, 1);
  assert.match(r2.stdout, /Falta o 1-corte\/corte-info\.json/);

  escrever(path.join(video, "1-corte/corte-info.json"), "{}");
  const r3 = estudio(casa, ["renderizar", video, saida]);
  assert.equal(r3.status, 1);
  assert.match(r3.stdout, /não diz a taxa de quadros/);

  escrever(saida, "vídeo aprovado");
  const r4 = estudio(casa, ["renderizar", video, saida]);
  assert.equal(r4.status, 1);
  assert.match(r4.stdout, /Já existe .*saida\.mp4: escolha outro nome/);
  assert.equal(fs.readFileSync(saida, "utf8"), "vídeo aprovado");
});

test("estudio transcrever e sem-imagem: pedem o vídeo", () => {
  const casa = casaComEstudio();
  assert.match(estudio(casa, ["transcrever", "/nao/existe.mp4", pastaNova()]).stdout, /Não encontrei o vídeo/);
  assert.match(estudio(casa, ["transcrever"]).stdout, /Uso: bash estudio\.sh transcrever/);
  assert.match(estudio(casa, ["sem-imagem", "/nao/existe.mp4"]).stdout, /Não encontrei o vídeo/);
});

// Com o ffmpeg de verdade, quando o computador tem um.
const PATH_REAL = `${path.join(os.homedir(), ".creator-hub/bin")}:${process.env.PATH}`;
const FFMPEG = spawnSync("/bin/bash", ["-c", "command -v ffmpeg"], { encoding: "utf8", env: { PATH: PATH_REAL } }).stdout.trim();

test("estudio sem-imagem: acha o trecho de tela preta de um vídeo", { skip: !FFMPEG }, () => {
  const casa = casaComEstudio({ ffmpeg: FFMPEG });
  const pasta = pastaNova();
  const ffmpeg = (...args) => assert.equal(spawnSync(FFMPEG, ["-hide_banner", "-loglevel", "error", "-y", ...args], { encoding: "utf8" }).status, 0);
  const comPreto = path.join(pasta, "com preto.mp4");
  ffmpeg("-f", "lavfi", "-i", "color=c=black:s=180x320:d=1.2:r=30", "-f", "lavfi", "-i", "testsrc=s=180x320:d=1:r=30", "-filter_complex", "[0:v][1:v]concat=n=2:v=1[v]", "-map", "[v]", "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", comPreto);
  const r = estudio(casa, ["sem-imagem", comPreto]);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /^Tela preta de 0\.00s a 1\.20s \(1\.20s\)\.$/m);

  const semPreto = path.join(pasta, "sem-preto.mp4");
  ffmpeg("-f", "lavfi", "-i", "testsrc=s=180x320:d=1:r=30", "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", semPreto);
  assert.equal(estudio(casa, ["sem-imagem", semPreto]).stdout, "Nenhum trecho de tela preta com 0,3 s ou mais.\n");
});

// ---------------------------------------------------------------------------
// A skill e o menu

test("skill estudio: todo comando do estudio.sh citado na skill existe no script", () => {
  const script = fs.readFileSync(ESTUDIO, "utf8");
  const comandos = new Set([...script.matchAll(/^  ([a-z-]+)\)$/gm)].map((m) => m[1]));
  const skill = fs.readFileSync(SKILL, "utf8");
  const citados = [...skill.matchAll(/estudio\/estudio\.sh" (\S+)/g)].map((m) => m[1]);
  assert.ok(citados.length >= 8, `só ${citados.length} chamadas`);
  for (const c of citados) assert.ok(c === "<comando>" || comandos.has(c), c);
  for (const c of ["abrir", "esperar", "transcrever", "sem-imagem", "rodar", "conferir", "renderizar"]) assert.ok(citados.includes(c), `a skill não usa o ${c}`);
});

test("skill estudio: baixa pela ferramenta baixar_estudio e instala pelo script do kit, sem comando próprio de extração", () => {
  const skill = fs.readFileSync(SKILL, "utf8");
  assert.match(skill, /^name: estudio$/m);
  assert.match(skill, /bash "\$\{CLAUDE_PLUGIN_ROOT\}\/ferramentas\/instalar_estudio\.sh"/);
  assert.match(skill, /chame `baixar_estudio`, rode o comando que ela devolver e rode o script de novo/);
  assert.doesNotMatch(skill, /tar -x|extrai/);
  // o que a página manda a pessoa escrever na conversa
  for (const pedido of ["monta o plano do Estúdio", "segue o pedido do Estúdio", "/estudio"]) assert.ok(skill.includes(pedido), pedido);
});

test("skill estudio: a página só atende neste computador e a skill não gera nada por IA", () => {
  const skill = fs.readFileSync(SKILL, "utf8");
  assert.match(skill, /http:\/\/127\.0\.0\.1:30950\//);
  assert.match(skill, /não gera imagem, vídeo nem voz por IA/);
});

test("menu: a linha do /estudio está na fabrica", () => {
  const menu = fs.readFileSync(path.join(PLUGIN, "skills/fabrica/SKILL.md"), "utf8");
  assert.match(menu, /^\| `\/estudio` ou "abre o estúdio" \| .+ \|$/m);
});
