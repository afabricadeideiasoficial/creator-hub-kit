// O Carrossel Animado no kit: o instalar_carrossel.sh (confere o que o comando da ferramenta baixar_carrossel baixou) e o
// carrossel.sh (novo, gerar e gravar). Casa, kit e pacote de mentira num diretório temporário; nada vem da rede.
// O motor de verdade (gerar.cjs, visuais, separar.cjs) vem no pacote e é testado no repositório dele.
// Uso: node --test teste/*.test.cjs
const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { test } = require("node:test");

const RAIZ = path.join(__dirname, "..");
const PLUGIN = path.join(RAIZ, "plugins/creator-hub");
const INSTALAR = path.join(PLUGIN, "ferramentas/carrossel/instalar_carrossel.sh");
const CARROSSEL = path.join(PLUGIN, "ferramentas/carrossel/carrossel.sh");
const PATH_BASE = "/usr/bin:/bin";
const VERSAO = "carrossel-animado teste1 (2026-12-17)";

const pastaNova = () => fs.mkdtempSync(path.join(os.tmpdir(), "carrossel-"));
function escrever(arquivo, texto, modo) {
  fs.mkdirSync(path.dirname(arquivo), { recursive: true });
  fs.writeFileSync(arquivo, texto, modo ? { mode: modo } : undefined);
}

// O pacote que o servidor entrega, de mentira: os scripts do motor só dizem o que receberam.
function pacote({ versao = VERSAO, semMotor = false, gerar = 'console.log("gerar " + process.argv.slice(2).join(" "));' } = {}) {
  const p = pastaNova();
  if (versao) escrever(path.join(p, "VERSAO"), versao + "\n");
  escrever(path.join(p, "GUIA.md"), "# guia\n");
  escrever(path.join(p, "carrossel.json"), '{ "id": "exemplo" }\n');
  escrever(path.join(p, "visuais/escuro.cjs"), "module.exports = {};\n");
  escrever(path.join(p, "assets/fontes/Fonte.ttf"), "fonte");
  if (!semMotor) {
    escrever(path.join(p, "gerar.cjs"), `${gerar}\nrequire("fs").writeFileSync("index.html", "<html></html>");\nrequire("fs").writeFileSync("laminas.json", JSON.stringify({ laminas: [{ n: 1 }, { n: 2 }] }));\n`);
    escrever(path.join(p, "medir_margens.cjs"), 'console.log(process.env.MARGENS || "todas as lâminas dentro da margem segura (2 lâminas, visual escuro)");\nif (process.env.MARGENS) process.exit(1);\n');
    escrever(path.join(p, "fotos.cjs"), 'console.log("3 fotos em snapshots/");\n');
    escrever(path.join(p, "separar.cjs"), 'const fs = require("fs"); const [video, saida] = process.argv.slice(2);\nif (!fs.existsSync(video)) process.exit(1);\nfs.mkdirSync(saida, { recursive: true });\nfor (const n of (process.env.LAMINAS || "01,02").split(",")) { fs.writeFileSync(saida + "/lamina-" + n + ".mp4", "v"); fs.writeFileSync(saida + "/lamina-" + n + ".png", "i"); }\n');
  }
  const destino = path.join(pastaNova(), "carrossel-animado.tar.gz");
  const r = spawnSync("/usr/bin/tar", ["-czf", destino, "-C", p, "."], { encoding: "utf8", env: { PATH: PATH_BASE, COPYFILE_DISABLE: "1" } });
  assert.equal(r.status, 0, r.stderr);
  return destino;
}

// A casa de quem compra, de mentira: o Node de verdade em ~/.creator-hub/bin e um programa de vídeo que só responde.
function casaComOKit({ lint = "0 error(s), 9 warning(s)" } = {}) {
  const casa = pastaNova();
  fs.mkdirSync(path.join(casa, ".creator-hub/bin"), { recursive: true });
  fs.symlinkSync(process.execPath, path.join(casa, ".creator-hub/bin/node"));
  escrever(path.join(casa, ".creator-hub/pacotes/node_modules/hyperframes/package.json"), "{}");
  escrever(path.join(casa, ".creator-hub/pacotes/node_modules/hyperframes/dist/cli.js"),
    `const a = process.argv.slice(2);\nif (a[0] === "lint") console.log(${JSON.stringify("◇  " + lint)});\nif (a[0] === "render") require("fs").writeFileSync(a[a.indexOf("-o") + 1], "video");\n`);
  return casa;
}
// O comando que a ferramenta baixar_carrossel devolve, com cp no lugar do curl: só baixa o pacote.
function baixar(casa, arquivo) {
  const r = spawnSync("/bin/bash", ["-c", 'mkdir -p ~/.creator-hub && cp "$PACOTE" ~/.creator-hub/carrossel-animado.tar.gz'], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, PACOTE: arquivo } });
  assert.equal(r.status, 0, r.stderr);
}
const instalar = (casa) => spawnSync("/bin/bash", [INSTALAR], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa } });
const carrossel = (casa, args, env = {}) => spawnSync("/bin/bash", [CARROSSEL, ...args], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, ...env } });
const instalado = (casa) => path.join(casa, ".creator-hub/carrossel-animado");
function casaInstalada(opcoesDoPacote, opcoesDaCasa) {
  const casa = casaComOKit(opcoesDaCasa);
  baixar(casa, pacote(opcoesDoPacote));
  assert.equal(instalar(casa).status, 0);
  return casa;
}

test("instalar: sem o pacote, diz para chamar a ferramenta e não cria nada", () => {
  const casa = casaComOKit();
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /Falta o Carrossel Animado: chame a ferramenta baixar_carrossel/);
  assert.ok(!fs.existsSync(instalado(casa)));
});

test("instalar: com o pacote, instala e diz a versão; de novo, não refaz", () => {
  const casa = casaComOKit();
  baixar(casa, pacote());
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /Carrossel Animado instalado \(versão carrossel-animado teste1 \(2026-12-17\)\)\./);
  for (const arquivo of ["VERSAO", "GUIA.md", "gerar.cjs", "carrossel.json", "visuais/escuro.cjs", "assets/fontes/Fonte.ttf"]) assert.ok(fs.existsSync(path.join(instalado(casa), arquivo)), arquivo);
  escrever(path.join(instalado(casa), "marca-de-teste"), "x");
  const de_novo = instalar(casa);
  assert.match(de_novo.stdout, /Carrossel Animado já instalado/);
  assert.ok(fs.existsSync(path.join(instalado(casa), "marca-de-teste")), "não refez");
});

test("instalar: pacote novo troca a instalação inteira", () => {
  const casa = casaInstalada();
  escrever(path.join(instalado(casa), "sobra-da-versao-velha"), "x");
  const novo = pacote({ versao: "carrossel-animado teste2 (2026-12-18)" });
  baixar(casa, novo);
  const agora = new Date(Date.now() + 5000);
  fs.utimesSync(path.join(casa, ".creator-hub/carrossel-animado.tar.gz"), agora, agora);
  assert.match(instalar(casa).stdout, /instalado \(versão carrossel-animado teste2/);
  assert.ok(!fs.existsSync(path.join(instalado(casa), "sobra-da-versao-velha")));
});

test("instalar: pacote incompleto não troca a instalação que funciona", () => {
  const casa = casaInstalada();
  baixar(casa, pacote({ semMotor: true, versao: "carrossel-animado quebrado" }));
  const agora = new Date(Date.now() + 5000);
  fs.utimesSync(path.join(casa, ".creator-hub/carrossel-animado.tar.gz"), agora, agora);
  const r = instalar(casa);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /veio incompleto: chame baixar_carrossel de novo/);
  assert.equal(fs.readFileSync(path.join(instalado(casa), "VERSAO"), "utf8").trim(), VERSAO);
});

test("carrossel.sh: sem o kit ou sem o pacote, explica o que falta", () => {
  const semKit = pastaNova();
  assert.match(carrossel(semKit, ["novo", path.join(semKit, "c")]).stdout, /O kit não está instalado neste computador/);
  const semPacote = casaComOKit();
  const r = carrossel(semPacote, ["novo", path.join(semPacote, "c")]);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /Falta o Carrossel Animado: chame a ferramenta baixar_carrossel/);
});

test("carrossel.sh: sem comando, mostra como usar", () => {
  const r = carrossel(casaInstalada(), []);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /novo <pasta-do-carrossel>/);
  assert.match(r.stdout, /gravar <pasta-do-carrossel> <pasta-de-saida>/);
});

test("novo: cria o projeto com o motor, o exemplo, a pasta de fotos e o programa de vídeo do kit", () => {
  const casa = casaInstalada();
  const pasta = path.join(casa, "Edicoes/Doce da Lu/Dezembro/carrossel-bolo");
  const r = carrossel(casa, ["novo", pasta]);
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /Projeto criado em .*carrossel-bolo/);
  for (const arquivo of ["gerar.cjs", "carrossel.json", "visuais/escuro.cjs", "assets/fontes/Fonte.ttf", "package.json", "fotos"]) assert.ok(fs.existsSync(path.join(pasta, arquivo)), arquivo);
  for (const arquivo of ["VERSAO", ".instalado", "GUIA.md"]) assert.ok(!fs.existsSync(path.join(pasta, arquivo)), arquivo);
  assert.equal(fs.realpathSync(path.join(pasta, "node_modules")), fs.realpathSync(path.join(casa, ".creator-hub/pacotes/node_modules")));
});

test("novo: numa pasta que já tem carrossel, atualiza o motor e mantém o carrossel.json da pessoa", () => {
  const casa = casaInstalada();
  const pasta = path.join(casa, "Edicoes/c");
  carrossel(casa, ["novo", pasta]);
  fs.writeFileSync(path.join(pasta, "carrossel.json"), '{ "id": "o-meu" }\n');
  fs.writeFileSync(path.join(pasta, "gerar.cjs"), "// velho\n");
  const r = carrossel(casa, ["novo", pasta]);
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /Motor atualizado .*o carrossel\.json que já estava lá foi mantido/);
  assert.equal(fs.readFileSync(path.join(pasta, "carrossel.json"), "utf8"), '{ "id": "o-meu" }\n');
  assert.doesNotMatch(fs.readFileSync(path.join(pasta, "gerar.cjs"), "utf8"), /velho/);
});

test("gerar: monta, confere a página, as margens e tira as fotos", () => {
  const casa = casaInstalada();
  const pasta = path.join(casa, "Edicoes/c");
  carrossel(casa, ["novo", pasta]);
  const r = carrossel(casa, ["gerar", pasta]);
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /^gerar $/m);
  assert.match(r.stdout, /todas as lâminas dentro da margem segura/);
  assert.match(r.stdout, /3 fotos em snapshots/);
  assert.match(r.stdout, /Folha com todas as lâminas: .*snapshots\/contact-sheet\.jpg/);
  assert.match(r.stdout, /Conferido: sem erro na página e todas as lâminas dentro da margem/);
  assert.match(carrossel(casa, ["gerar", pasta, "limpo"]).stdout, /^gerar --visual limpo$/m);
});

test("gerar: lâmina fora da margem ou erro na página param com o que falta resolver, mas as fotos saem", () => {
  const casa = casaInstalada();
  const pasta = path.join(casa, "Edicoes/c");
  carrossel(casa, ["novo", pasta]);
  const fora = carrossel(casa, ["gerar", pasta], { MARGENS: "FORA DA MARGEM (1):" });
  assert.equal(fora.status, 1);
  assert.match(fora.stdout, /3 fotos em snapshots/);
  assert.match(fora.stdout, /Falta resolver: margens\. Ajuste o carrossel\.json e gere de novo\./);

  const comErro = casaInstalada({}, { lint: "2 error(s), 9 warning(s)" });
  const outra = path.join(comErro, "Edicoes/c");
  carrossel(comErro, ["novo", outra]);
  const r = carrossel(comErro, ["gerar", outra]);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /Falta resolver: página\./);
});

test("gerar: numa pasta que não é carrossel, manda criar antes", () => {
  const casa = casaInstalada();
  const r = carrossel(casa, ["gerar", casa]);
  assert.equal(r.status, 1);
  assert.match(r.stdout, /ainda não é um carrossel: rode bash carrossel\.sh novo/);
});

function projetoGerado(casa) {
  const pasta = path.join(casa, "Edicoes/c");
  carrossel(casa, ["novo", pasta]);
  assert.equal(carrossel(casa, ["gerar", pasta]).status, 0);
  return pasta;
}

test("gravar: entrega um vídeo e uma imagem por lâmina na pasta de saída", () => {
  const casa = casaInstalada();
  const pasta = projetoGerado(casa);
  const saida = path.join(casa, "Edicoes/Prontos/bolo");
  const r = carrossel(casa, ["gravar", pasta, saida]);
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.deepEqual(fs.readdirSync(saida).sort(), ["lamina-01.mp4", "lamina-01.png", "lamina-02.mp4", "lamina-02.png"]);
  assert.match(r.stdout, /Carrossel pronto em .*bolo: 2 vídeos .* Falta escrever o legenda\.txt nessa pasta\./);
});

test("gravar: não grava sem gerar, com o texto mudado depois de gerar, nem por cima de um carrossel entregue", () => {
  const casa = casaInstalada();
  const semGerar = path.join(casa, "Edicoes/vazio");
  carrossel(casa, ["novo", semGerar]);
  assert.match(carrossel(casa, ["gravar", semGerar, path.join(casa, "s1")]).stdout, /Falta gerar: rode bash carrossel\.sh gerar/);

  const pasta = projetoGerado(casa);
  const depois = new Date(Date.now() + 5000);
  fs.utimesSync(path.join(pasta, "carrossel.json"), depois, depois);
  const mudou = carrossel(casa, ["gravar", pasta, path.join(casa, "s2")]);
  assert.equal(mudou.status, 1);
  assert.match(mudou.stdout, /O carrossel\.json mudou depois da última vez que você gerou/);
  assert.ok(!fs.existsSync(path.join(casa, "s2")));

  const antes = new Date(Date.now() - 60000);
  fs.utimesSync(path.join(pasta, "carrossel.json"), antes, antes);
  const saida = path.join(casa, "s3");
  escrever(path.join(saida, "lamina-01.mp4"), "aprovado");
  const porCima = carrossel(casa, ["gravar", pasta, saida]);
  assert.equal(porCima.status, 1);
  assert.match(porCima.stdout, /Já existe um carrossel em .*escolha outra pasta/);
  assert.equal(fs.readFileSync(path.join(saida, "lamina-01.mp4"), "utf8"), "aprovado");
});

test("gravar: fora da margem não grava; gravação pela metade é avisada", () => {
  const casa = casaInstalada();
  const pasta = projetoGerado(casa);
  const fora = carrossel(casa, ["gravar", pasta, path.join(casa, "s1")], { MARGENS: "FORA DA MARGEM (1):" });
  assert.equal(fora.status, 1);
  assert.match(fora.stdout, /Há lâminas fora da margem segura/);
  assert.ok(!fs.existsSync(path.join(pasta, "renders/carrossel.mp4")));

  const metade = carrossel(casa, ["gravar", pasta, path.join(casa, "s2")], { LAMINAS: "01" });
  assert.equal(metade.status, 1);
  assert.match(metade.stdout, /Eram 2 lâminas e saíram 1 vídeos/);
});

// As regras de permissão da pasta inicial: a ferramenta e o comando que ela devolve não abrem janela.
const { permissions } = JSON.parse(fs.readFileSync(path.join(RAIZ, "instalador/pasta-inicial/.claude/settings.json"), "utf8"));
const padrao = (r) => new RegExp(`^${r.slice(5, -1).replace(/[.+?^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*")}$`);
const libera = (comando) => permissions.allow.filter((r) => r.startsWith("Bash(") && !r.endsWith(":*)")).some((r) => padrao(r).test(comando));

test("regras do carrossel: a ferramenta baixar_carrossel e o comando que ela devolve têm regra", () => {
  assert.ok(permissions.allow.includes("mcp__plugin_creator-hub_fabrica__baixar_carrossel"));
  assert.ok(libera('curl -sS --fail --create-dirs -o ~/.creator-hub/carrossel-animado.tar.gz "https://kit.creatorflowia.com/BaixarCarrossel?pedido=3f2a9c1e77aa4c0d9b1e000000000000"'));
});

test("regras do carrossel: outro endereço ou outro arquivo continuam pedindo permissão", () => {
  for (const comando of [
    'curl -sS --fail --create-dirs -o ~/.creator-hub/carrossel-animado.tar.gz "https://outro.com/BaixarCarrossel?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.creator-hub/carrossel-animado.tar.gz "http://kit.creatorflowia.com/BaixarCarrossel?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.zshrc "https://kit.creatorflowia.com/BaixarCarrossel?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.creator-hub/carrossel-animado.tar.gz "https://kit.creatorflowia.com/OutraCoisa?pedido=1"',
  ]) assert.ok(!libera(comando), comando);
});

test("skill e menu: o /carrossel instala pelo script, lê o guia do pacote e aparece no menu como vendido à parte", () => {
  const skill = fs.readFileSync(path.join(PLUGIN, "skills/carrossel/SKILL.md"), "utf8");
  assert.match(skill, /^name: carrossel$/m);
  assert.match(skill, /bash "\$\{CLAUDE_PLUGIN_ROOT\}\/ferramentas\/carrossel\/instalar_carrossel\.sh"/);
  assert.match(skill, /chame `baixar_carrossel`/);
  assert.match(skill, /~\/\.creator-hub\/carrossel-animado\/GUIA\.md/);
  for (const comando of ["novo", "gerar", "gravar"]) assert.match(skill, new RegExp(`ferramentas/carrossel/carrossel\\.sh" ${comando} `));
  assert.match(skill, /Carrossel Animado não está liberado, mostre a mensagem e pare/);
  const menu = fs.readFileSync(path.join(PLUGIN, "skills/fabrica/SKILL.md"), "utf8");
  assert.match(menu, /^\| `\/carrossel` .*\(vendido à parte\) \|$/m);
});
