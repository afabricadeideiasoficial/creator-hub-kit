// O menu do kit (skill fabrica) responde os pedidos que o aluno faz no primeiro dia.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const fabrica = fs.readFileSync(path.join(__dirname, "..", "plugins/creator-hub/skills/fabrica/SKILL.md"), "utf8");
const descricao = fabrica.split("---")[1];

test("o menu diz onde fica o catálogo: a página de exemplos da área de membros", () => {
  assert.match(descricao, /abre o catálogo/);
  assert.match(fabrica, /## Abrir o catálogo/);
  assert.match(fabrica, /https:\/\/app\.creatorflowia\.com\/membros#exemplos/);
  assert.match(fabrica, /Copiar o comando/);
});

test("a tabela do menu traz conferir, atualizar e o caminho quando dá erro", () => {
  const tabela = fabrica.split("## O que dá para pedir")[1].split("\n## ")[0];
  assert.match(tabela, /"confere a instalação"/);
  assert.match(tabela, /"atualiza o kit"/);
  assert.match(tabela, /"deu erro"/);
});

test("atualizar: se o comando não rodar no Claude, a pessoa cola sozinha no PowerShell ou no Terminal", () => {
  const atualizar = fabrica.split("## Atualizar")[1].split("\n## ")[0];
  assert.doesNotMatch(atualizar, /Nunca mande a pessoa abrir o Terminal/);
  assert.match(atualizar, /Windows PowerShell/);
  assert.match(atualizar, /Executar como administrador/);
  assert.match(atualizar, /\nirm https:\/\/raw\.githubusercontent\.com\/afabricadeideiasoficial\/creator-hub-kit\/main\/instalador\/instalar\.ps1 \| iex\n/);
  assert.match(atualizar, /⌘ \+ espaço, escrever Terminal/);
  assert.match(atualizar, /instalar\.sh \| zsh/);
  assert.match(atualizar, /Não pede senha/);
});
