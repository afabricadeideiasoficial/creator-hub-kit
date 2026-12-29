// A Linha Editorial no kit: o instalar_linha.sh (confere o que o comando da ferramenta baixar_linha_editorial baixou) e o
// linha.sh (conferir e gerar). Casa, kit e pacote de mentira num diretório temporário; nada vem da rede.
// O conferidor e o gerador de verdade (conferir.cjs, gerar.cjs) vêm no pacote e são testados no repositório deles.
// Uso: node --test teste/*.test.cjs
const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { test } = require("node:test");

const RAIZ = path.join(__dirname, "..");
const PLUGIN = path.join(RAIZ, "plugins/creator-hub");
const INSTALAR = path.join(PLUGIN, "ferramentas/linha/instalar_linha.sh");
const LINHA = path.join(PLUGIN, "ferramentas/linha/linha.sh");
const PATH_BASE = "/usr/bin:/bin";
const VERSAO = "linha-editorial teste1 (2026-12-29)";

const pastaNova = () => fs.mkdtempSync(path.join(os.tmpdir(), "linha-"));
function escrever(arquivo, texto) {
  fs.mkdirSync(path.dirname(arquivo), { recursive: true });
  fs.writeFileSync(arquivo, texto);
}

// O pacote que o servidor entrega, de mentira: os scripts só dizem o que receberam e saem com o código pedido.
function pacote({ versao = VERSAO, semGerador = false, semGuia = false } = {}) {
  const p = pastaNova();
  if (versao) escrever(path.join(p, "VERSAO"), versao + "\n");
  if (!semGuia) escrever(path.join(p, "GUIA.md"), "# guia\n");
  escrever(path.join(p, "exemplo/linha.json"), '{ "dias": [] }\n');
  escrever(path.join(p, "assets/fontes/Fonte.ttf"), "fonte");
  const script = (nome) => `console.log("${nome} " + process.argv[2] + " | " + (process.env.LINHA_NODE_MODULES || "sem pacotes"));\nprocess.exit(Number(process.env.SAIDA || 0));\n`;
  escrever(path.join(p, "conferir.cjs"), script("conferir"));
  if (!semGerador) escrever(path.join(p, "gerar.cjs"), script("gerar"));
  const destino = path.join(pastaNova(), "linha-editorial.tar.gz");
  const r = spawnSync("/usr/bin/tar", ["-czf", destino, "-C", p, "."], { encoding: "utf8", env: { PATH: PATH_BASE, COPYFILE_DISABLE: "1" } });
  assert.equal(r.status, 0, r.stderr);
  return destino;
}

// A casa de quem compra, de mentira: só o Node de verdade em ~/.creator-hub/bin.
function casaComOKit() {
  const casa = pastaNova();
  fs.mkdirSync(path.join(casa, ".creator-hub/bin"), { recursive: true });
  fs.symlinkSync(process.execPath, path.join(casa, ".creator-hub/bin/node"));
  return casa;
}
// O comando que a ferramenta baixar_linha_editorial devolve, com cp no lugar do curl: só baixa o pacote.
function baixar(casa, arquivo) {
  const r = spawnSync("/bin/bash", ["-c", 'mkdir -p ~/.creator-hub && cp "$PACOTE" ~/.creator-hub/linha-editorial.tar.gz'], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, PACOTE: arquivo } });
  assert.equal(r.status, 0, r.stderr);
}
const instalar = (casa) => spawnSync("/bin/bash", [INSTALAR], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa } });
const linha = (casa, args, env = {}) => spawnSync("/bin/bash", [LINHA, ...args], { encoding: "utf8", env: { PATH: PATH_BASE, HOME: casa, ...env } });
const instalado = (casa) => path.join(casa, ".creator-hub/linha-editorial");
function casaInstalada(opcoes) {
  const casa = casaComOKit();
  baixar(casa, pacote(opcoes));
  assert.equal(instalar(casa).status, 0);
  return casa;
}
function pastaDoMes(casa, { comLinha = true } = {}) {
  const pasta = path.join(casa, "Edicoes/Doce da Lu/linha-editorial/2027-02");
  fs.mkdirSync(pasta, { recursive: true });
  if (comLinha) escrever(path.join(pasta, "linha.json"), "{}\n");
  return pasta;
}

test("instalar: sem o pacote, diz para chamar a ferramenta e não cria nada", () => {
  const casa = casaComOKit();
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /Falta a Linha Editorial: chame a ferramenta baixar_linha_editorial/);
  assert.ok(!fs.existsSync(instalado(casa)));
});

test("instalar: com o pacote, instala e diz a versão; de novo, não refaz", () => {
  const casa = casaComOKit();
  baixar(casa, pacote());
  const r = instalar(casa);
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /Linha Editorial instalada \(versão linha-editorial teste1 \(2026-12-29\)\)\./);
  for (const arquivo of ["VERSAO", "GUIA.md", "conferir.cjs", "gerar.cjs", "exemplo/linha.json", "assets/fontes/Fonte.ttf"]) assert.ok(fs.existsSync(path.join(instalado(casa), arquivo)), arquivo);
  escrever(path.join(instalado(casa), "marca-de-teste"), "x");
  assert.match(instalar(casa).stdout, /Linha Editorial já instalada/);
  assert.ok(fs.existsSync(path.join(instalado(casa), "marca-de-teste")), "não refez");
});

test("instalar: pacote novo troca a instalação inteira", () => {
  const casa = casaInstalada();
  escrever(path.join(instalado(casa), "sobra-da-versao-velha"), "x");
  baixar(casa, pacote({ versao: "linha-editorial teste2 (2026-12-30)" }));
  const agora = new Date(Date.now() + 5000);
  fs.utimesSync(path.join(casa, ".creator-hub/linha-editorial.tar.gz"), agora, agora);
  assert.match(instalar(casa).stdout, /instalada \(versão linha-editorial teste2/);
  assert.ok(!fs.existsSync(path.join(instalado(casa), "sobra-da-versao-velha")));
});

for (const [nome, opcoes] of [["sem o gerador", { semGerador: true }], ["sem o guia", { semGuia: true }], ["sem a versão", { versao: "" }]]) {
  test(`instalar: pacote incompleto (${nome}) não troca a instalação que funciona`, () => {
    const casa = casaInstalada();
    baixar(casa, pacote({ versao: "linha-editorial quebrada", ...opcoes }));
    const agora = new Date(Date.now() + 5000);
    fs.utimesSync(path.join(casa, ".creator-hub/linha-editorial.tar.gz"), agora, agora);
    const r = instalar(casa);
    assert.equal(r.status, 1);
    assert.match(r.stdout, /veio incompleto: chame baixar_linha_editorial de novo/);
    assert.equal(fs.readFileSync(path.join(instalado(casa), "VERSAO"), "utf8").trim(), VERSAO);
  });
}

test("linha.sh: sem o kit ou sem o pacote, explica o que falta", () => {
  const semKit = pastaNova();
  const r1 = linha(semKit, ["gerar", semKit]);
  assert.equal(r1.status, 1);
  assert.match(r1.stdout, /O kit não está instalado neste computador/);
  const semPacote = casaComOKit();
  const r2 = linha(semPacote, ["gerar", semPacote]);
  assert.equal(r2.status, 1);
  assert.match(r2.stdout, /Falta a Linha Editorial: chame a ferramenta baixar_linha_editorial/);
});

test("linha.sh: sem comando, ou com comando que não existe, mostra como usar", () => {
  const casa = casaInstalada();
  for (const args of [[], ["apagar", casa]]) {
    const r = linha(casa, args);
    assert.equal(r.status, 1);
    assert.match(r.stdout, /Uso: bash linha\.sh <conferir\|gerar> <pasta-da-linha>/);
  }
});

test("linha.sh: pasta que não existe ou sem o linha.json, diz o que falta e não roda nada", () => {
  const casa = casaInstalada();
  const r1 = linha(casa, ["gerar", path.join(casa, "nao-existe")]);
  assert.equal(r1.status, 1);
  assert.match(r1.stdout, /Não encontrei a pasta/);
  const r2 = linha(casa, ["conferir", pastaDoMes(casa, { comLinha: false })]);
  assert.equal(r2.status, 1);
  assert.match(r2.stdout, /Falta o linha\.json/);
  assert.doesNotMatch(r2.stdout, /^conferir /m);
});

for (const comando of ["conferir", "gerar"]) {
  test(`linha.sh ${comando}: roda o script do pacote na pasta do mês, com o navegador do kit à mão`, () => {
    const casa = casaInstalada();
    const pasta = pastaDoMes(casa);
    const r = linha(casa, [comando, pasta]);
    assert.equal(r.status, 0, r.stderr + r.stdout);
    const [, recebida, pacotes] = r.stdout.trim().match(new RegExp(`^${comando} (.*) \\| (.*)$`));
    assert.equal(fs.realpathSync(recebida), fs.realpathSync(pasta));
    assert.match(pacotes, /\.creator-hub\/pacotes\/node_modules$/);
  });

  test(`linha.sh ${comando}: quando o script aponta erro, o comando falha junto`, () => {
    const casa = casaInstalada();
    const r = linha(casa, [comando, pastaDoMes(casa)], { SAIDA: "1" });
    assert.equal(r.status, 1);
  });
}

test("linha.sh: pasta com espaço e acento no nome", () => {
  const casa = casaInstalada();
  const pasta = path.join(casa, "Edicoes/Clínica São José/linha-editorial/2027-02");
  escrever(path.join(pasta, "linha.json"), "{}\n");
  const r = linha(casa, ["gerar", pasta]);
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /Clínica São José/);
});

// As regras de permissão da pasta inicial: a ferramenta e o comando que ela devolve não abrem janela.
const { permissions } = JSON.parse(fs.readFileSync(path.join(RAIZ, "instalador/pasta-inicial/.claude/settings.json"), "utf8"));
const padrao = (r) => new RegExp(`^${r.slice(5, -1).replace(/[.+?^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*")}$`);
const libera = (comando) => permissions.allow.filter((r) => r.startsWith("Bash(") && !r.endsWith(":*)")).some((r) => padrao(r).test(comando));

test("regras da linha: a ferramenta baixar_linha_editorial e o comando que ela devolve têm regra", () => {
  assert.ok(permissions.allow.includes("mcp__plugin_creator-hub_fabrica__baixar_linha_editorial"));
  assert.ok(libera('curl -sS --fail --create-dirs -o ~/.creator-hub/linha-editorial.tar.gz "https://kit.creatorflowia.com/BaixarLinhaEditorial?pedido=3f2a9c1e77aa4c0d9b1e000000000000"'));
});

test("regras da linha: outro endereço ou outro arquivo continuam pedindo permissão", () => {
  for (const comando of [
    'curl -sS --fail --create-dirs -o ~/.creator-hub/linha-editorial.tar.gz "https://outro.com/BaixarLinhaEditorial?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.creator-hub/linha-editorial.tar.gz "http://kit.creatorflowia.com/BaixarLinhaEditorial?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.zshrc "https://kit.creatorflowia.com/BaixarLinhaEditorial?pedido=1"',
    'curl -sS --fail --create-dirs -o ~/.creator-hub/linha-editorial.tar.gz "https://kit.creatorflowia.com/OutraCoisa?pedido=1"',
  ]) assert.ok(!libera(comando), comando);
});

test("skill e menu: o /linha-editorial instala pelo script, lê o guia do pacote, mostra o mês antes e aparece no menu como vendida à parte", () => {
  const skill = fs.readFileSync(path.join(PLUGIN, "skills/linha-editorial/SKILL.md"), "utf8");
  assert.match(skill, /^name: linha-editorial$/m);
  assert.match(skill, /bash "\$\{CLAUDE_PLUGIN_ROOT\}\/ferramentas\/linha\/instalar_linha\.sh"/);
  assert.match(skill, /chame `baixar_linha_editorial`/);
  assert.match(skill, /~\/\.creator-hub\/linha-editorial\/GUIA\.md/);
  for (const comando of ["conferir", "gerar"]) assert.match(skill, new RegExp(`ferramentas/linha/linha\\.sh" ${comando} `));
  assert.match(skill, /Linha Editorial não está liberada, mostre a mensagem e pare/);
  assert.match(skill, /antes de escrever os posts/);
  assert.match(skill, /quantas vezes quiser/);
  const menu = fs.readFileSync(path.join(PLUGIN, "skills/fabrica/SKILL.md"), "utf8");
  assert.match(menu, /^\| `\/linha-editorial` .*\(vendida à parte\) \|$/m);
});

test("skill: nada da empresa nem de cliente dentro do que vai para quem compra", () => {
  const skill = fs.readFileSync(path.join(PLUGIN, "skills/linha-editorial/SKILL.md"), "utf8");
  assert.doesNotMatch(skill, /modelo-linha-editorial|fabrica-edicoes/);
});
