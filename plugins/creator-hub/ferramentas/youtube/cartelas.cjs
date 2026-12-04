// Desenha as cartelas do vídeo de YouTube (deitado, 1920×1080) e monta a prévia.
// Uso: node cartelas.cjs <pasta-2-legendas>
//   lê cartelas.json e video.json da pasta e escreve:
//   - cartelas/NN.png: cada cartela num PNG transparente do tamanho do vídeo, na cor e nas fontes da marca;
//   - cartelas/folha.jpg: cada cartela sobre o quadro do vídeo em que ela entra, para conferir se cobre o rosto;
//   - index.html: a prévia (vídeo + cartelas), que abre no previa.sh;
//   - capitulos.txt: os capítulos para a descrição do YouTube.
// O render final não passa pelo navegador: o renderizar.sh desta pasta sobrepõe os PNGs com o ffmpeg.
const fs = require("fs");
const path = require("path");
const os = require("os");
const { pathToFileURL } = require("url");
const { spawnSync } = require("child_process");

const L = path.resolve(process.argv[2] ?? ".");
const W = 1920;
const H = 1080;
const MARGEM = 64; // distância das cartelas até a borda da tela
const BAIXO = 72; // acima da barra do YouTube, que aparece quando a pessoa passa o mouse
const ALTURA_MAX = 560; // mais que isso cobre metade da tela

const lerJson = (arquivo, nome) => {
  try {
    return JSON.parse(fs.readFileSync(path.join(L, arquivo), "utf8"));
  } catch (erro) {
    console.error(erro.code === "ENOENT" ? `Falta o ${nome}: ${path.join(L, arquivo)}` : `O ${nome} não é um JSON válido: ${erro.message}`);
    process.exit(1);
  }
};

const video = lerJson("video.json", "video.json");
const pedido = lerJson("cartelas.json", "cartelas.json");
const DUR = Number(video.dur);
const marca = video.marca ?? {};

// ---------- Conferência do cartelas.json ----------

const TIPOS = {
  capitulo: { campos: { titulo: 42, parte: 36 }, obrigatorios: ["titulo"], dur: [3, 6], padrao: 4 },
  lista: { campos: { rotulo: 42 }, obrigatorios: ["rotulo", "itens"], itens: [2, 5, 56], dur: [4, 20] },
  passos: { campos: { rotulo: 42 }, obrigatorios: ["rotulo", "itens"], itens: [2, 5, 56], dur: [4, 20] },
  dica: { campos: { rotulo: 42, texto: 150 }, obrigatorios: ["rotulo", "texto"], dur: [4, 14] },
  atencao: { campos: { rotulo: 42, texto: 150 }, obrigatorios: ["rotulo", "texto"], dur: [4, 14] },
  comando: { campos: { rotulo: 42, texto: 160, nota: 60 }, obrigatorios: ["rotulo", "texto"], dur: [4, 20] },
  link: { campos: { rotulo: 42, texto: 60, nota: 60 }, obrigatorios: ["rotulo", "texto"], dur: [4, 14] },
};

const relogio = (s) => {
  const t = Math.max(0, Math.floor(s));
  const h = Math.floor(t / 3600);
  const m = Math.floor((t % 3600) / 60);
  const ss = String(t % 60).padStart(2, "0");
  return h ? `${h}:${String(m).padStart(2, "0")}:${ss}` : `${m}:${ss}`;
};

const erros = [];
const lista = Array.isArray(pedido.cartelas) ? pedido.cartelas : null;
if (!lista) erros.push('O cartelas.json precisa de uma lista "cartelas".');
const ladoPadrao = pedido.lado ?? "esquerda";
if (!["esquerda", "direita"].includes(ladoPadrao)) erros.push('"lado" vale "esquerda" ou "direita".');

const cartelas = (lista ?? []).map((c, i) => {
  const n = i + 1;
  const onde = `Cartela ${n}`;
  const regra = TIPOS[c?.tipo];
  if (!regra) {
    erros.push(`${onde}: tipo "${c?.tipo}" não existe. Use ${Object.keys(TIPOS).join(", ")}.`);
    return null;
  }
  for (const campo of regra.obrigatorios) if (c[campo] === undefined || c[campo] === "") erros.push(`${onde} (${c.tipo}): faltou "${campo}".`);
  for (const [campo, max] of Object.entries(regra.campos)) {
    if (c[campo] !== undefined && typeof c[campo] !== "string") erros.push(`${onde}: "${campo}" é um texto.`);
    else if (c[campo] && c[campo].length > max) erros.push(`${onde}: "${campo}" tem ${c[campo].length} letras; o máximo é ${max}. Encurte com palavras da fala.`);
  }
  if (regra.itens) {
    const [min, max, letras] = regra.itens;
    if (!Array.isArray(c.itens) || c.itens.length < min || c.itens.length > max) erros.push(`${onde}: "itens" precisa de ${min} a ${max} linhas.`);
    else c.itens.forEach((item, k) => {
      if (typeof item !== "string" || !item.trim()) erros.push(`${onde}: o item ${k + 1} está vazio.`);
      else if (item.length > letras) erros.push(`${onde}: o item ${k + 1} tem ${item.length} letras; o máximo é ${letras}.`);
    });
  }
  const ini = Number(c.ini);
  const fim = c.fim === undefined && regra.padrao ? ini + regra.padrao : Number(c.fim);
  if (!Number.isFinite(ini) || ini < 0) erros.push(`${onde}: "ini" precisa ser o segundo em que ela entra, do palavras.txt.`);
  else if (!Number.isFinite(fim)) erros.push(`${onde}: faltou "fim".`);
  else {
    const d = fim - ini;
    if (d < regra.dur[0] || d > regra.dur[1]) erros.push(`${onde} (${c.tipo}, ${relogio(ini)}): fica ${d.toFixed(1)} s na tela; o certo é de ${regra.dur[0]} a ${regra.dur[1]} s.`);
    if (fim > DUR) erros.push(`${onde}: termina em ${fim.toFixed(2)} s, depois do fim do vídeo (${DUR.toFixed(2)} s).`);
  }
  const lado = c.lado ?? ladoPadrao;
  if (!["esquerda", "direita"].includes(lado)) erros.push(`${onde}: "lado" vale "esquerda" ou "direita".`);
  return { ...c, n, ini, fim, lado };
});

const validos = cartelas.filter(Boolean).sort((a, b) => a.ini - b.ini);
for (let i = 1; i < validos.length; i++) {
  const a = validos[i - 1];
  const b = validos[i];
  if (b.ini < a.fim + 0.3) erros.push(`Cartelas ${a.n} e ${b.n}: a ${b.n} entra (${relogio(b.ini)}) antes de a ${a.n} sair. Deixe pelo menos 0,3 s entre elas.`);
}

if (erros.length) {
  console.log("O cartelas.json precisa de ajuste:");
  for (const e of erros) console.log(`- ${e}`);
  process.exit(1);
}

// ---------- Cores e fontes da marca ----------

const hex = (cor) => {
  const m = /^#?([0-9a-f]{6})$/i.exec(cor ?? "");
  return m ? [0, 2, 4].map((i) => parseInt(m[1].slice(i, i + 2), 16)) : null;
};
const destaqueHex = ((marca.gradienteDestaque ?? "").match(/#[0-9a-fA-F]{6}/) ?? [marca.corMarcacao ?? "#E8697A"])[0];
const destaque = hex(destaqueHex) ?? [232, 105, 122];
const mistura = (cor, alvo, f) => cor.map((v, i) => Math.round(v + (alvo[i] - v) * f));
const luz = ([r, g, b]) => (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
// Texto na cor da marca sobre o fundo escuro da cartela: cor escura demais clareia até dar para ler.
const corDoTexto = luz(destaque) < 0.45 ? mistura(destaque, [255, 255, 255], 0.45) : destaque;
const rgb = (c) => `rgb(${c.join(",")})`;
const rgba = (c, a) => `rgba(${c.join(",")},${a})`;

// A fonte vai dentro da página: montada na memória, a página não lê arquivos do disco.
const arquivoDaFonte = (arquivo) => `data:font/${/\.otf$/i.test(arquivo) ? "otf" : "ttf"};base64,${fs.readFileSync(path.resolve(L, arquivo)).toString("base64")}`;
const faces = (marca.fontesExtras ?? [])
  .filter((f) => f?.familia && f?.arquivo && fs.existsSync(path.resolve(L, f.arquivo)))
  .map((f) => `@font-face { font-family: "${f.familia}"; src: url("${arquivoDaFonte(f.arquivo)}") format("${f.formato ?? "truetype"}"); font-weight: 100 900; }`);
for (const [familia, arquivo, peso] of [["CartelaPoppins", "assets/fonts/Poppins-Medium.ttf", "100 549"], ["CartelaPoppins", "assets/fonts/Poppins-SemiBold.ttf", "550 649"], ["CartelaPoppins", "assets/fonts/Poppins-Bold.ttf", "650 900"]])
  if (fs.existsSync(path.join(L, arquivo))) faces.push(`@font-face { font-family: "${familia}"; src: url("${arquivoDaFonte(arquivo)}") format("truetype"); font-weight: ${peso}; }`);
// A fonte da marca vem primeiro; a Poppins do kit entra no lugar de Arial quando o arquivo da marca falta.
const pilha = (css) => {
  const primeira = String(css ?? "").split(",")[0].trim();
  return `${primeira && !/^(arial|helvetica|sans-serif)$/i.test(primeira.replace(/"/g, "")) ? `${primeira}, ` : ""}"CartelaPoppins", Arial, sans-serif`;
};
const fonteTitulo = pilha(marca.fonteTitulo);
const fonteTexto = pilha(marca.fonteTexto);

const ICONES = {
  lista: '<path d="M9 6h11M9 12h11M9 18h11M4 6h.5M4 12h.5M4 18h.5"/>',
  passos: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  dica: '<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-4 10.5c.7.7 1 1.5 1 2.5h6c0-1 .3-1.8 1-2.5A6 6 0 0 0 12 3z"/>',
  atencao: '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.5"/>',
  comando: '<path d="M8 8h11v11H8z"/><path d="M5 15V5h10"/>',
  link: '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"/><path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
};

const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

function corpo(c) {
  const lado = c.lado === "direita" ? "dir" : "esq";
  if (c.tipo === "capitulo")
    return `<div class="cap ${lado}">${c.parte ? `<div class="parte">${esc(c.parte)}</div>` : ""}<div class="titulo">${esc(c.titulo)}</div></div>`;
  let h = `<div class="cartela ${c.tipo} ${lado}"><div class="rot"><i><svg viewBox="0 0 24 24">${ICONES[c.tipo]}</svg></i><span>${esc(c.rotulo)}</span></div>`;
  if (c.tipo === "comando") h += `<div class="cmd">${esc(c.texto)}</div>`;
  else if (c.tipo === "link") h += `<div class="link">${esc(c.texto)}</div>`;
  else if (c.texto) h += `<div class="txt">${esc(c.texto)}</div>`;
  if (c.itens) h += `<ul class="${c.tipo === "passos" ? "num" : ""}">${c.itens.map((item, k) => `<li>${c.tipo === "passos" ? `<b>${k + 1}</b>` : "<s></s>"}<span>${esc(item)}</span></li>`).join("")}</ul>`;
  if (c.nota) h += `<div class="nota">${esc(c.nota)}</div>`;
  return `${h}</div>`;
}

const CSS = `
${faces.join("\n")}
html, body { margin: 0; width: ${W}px; height: ${H}px; background: transparent; overflow: hidden; }
.cap, .cartela { position: absolute; bottom: ${BAIXO}px; box-sizing: border-box; color: #f5f5f7; -webkit-font-smoothing: antialiased;
  background: rgba(14, 14, 18, 0.94); box-shadow: 0 18px 50px rgba(0,0,0,.55), inset 0 0 0 1.5px ${rgba(destaque, 0.38)}; }
.esq { left: ${MARGEM}px; } .dir { right: ${MARGEM}px; }
.cap { max-width: 1000px; padding: 22px 32px 26px; border-radius: 20px; }
.cap .parte { font-family: ${fonteTitulo}; font-weight: 700; font-size: 21px; letter-spacing: .12em; text-transform: uppercase; color: ${rgb(corDoTexto)}; margin-bottom: 8px; }
.cap .titulo { font-family: ${fonteTitulo}; font-weight: 700; font-size: 48px; line-height: 1.14; letter-spacing: -.01em; color: #fff; }
.cartela { max-width: 880px; padding: 26px 34px 30px; border-radius: 22px; font-family: ${fonteTexto}; font-weight: 500; }
.cartela::before { content: ""; position: absolute; left: 0; top: 24px; bottom: 24px; width: 5px; border-radius: 0 4px 4px 0; background: ${rgb(destaque)}; }
.rot { display: flex; align-items: center; gap: 14px; font-family: ${fonteTitulo}; font-weight: 700; font-size: 30px; line-height: 1.2; color: #fff; }
.rot i { flex: none; display: grid; place-items: center; width: 44px; height: 44px; border-radius: 13px; background: linear-gradient(135deg, ${rgb(destaque)}, ${rgb(mistura(destaque, [0, 0, 0], 0.35))}); }
.rot svg { width: 24px; height: 24px; fill: none; stroke: ${luz(destaque) > 0.7 ? "#111" : "#fff"}; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }
.atencao .rot i { background: linear-gradient(135deg, #f59e0b, #ef4444); } .atencao .rot svg { stroke: #fff; }
.txt { margin-top: 14px; font-size: 27px; line-height: 1.38; color: #e7e7ec; }
ul { margin: 16px 0 0; padding: 0; list-style: none; }
li { display: flex; align-items: baseline; gap: 14px; font-size: 27px; line-height: 1.32; color: #ececf1; margin-top: 10px; }
li s { flex: none; width: 10px; height: 10px; border-radius: 50%; background: ${rgb(corDoTexto)}; transform: translateY(-3px); }
li b { flex: none; display: inline-grid; place-items: center; min-width: 34px; height: 34px; border-radius: 10px; font-family: ${fonteTitulo}; font-weight: 700; font-size: 20px; color: #fff; background: ${rgba(destaque, 0.5)}; transform: translateY(-2px); }
.cmd { margin-top: 18px; padding: 16px 22px; border-radius: 12px; background: rgba(0,0,0,.5); border: 1px solid rgba(255,255,255,.08); font: 600 25px/1.42 Menlo, Consolas, "Courier New", monospace; color: ${rgb(corDoTexto)}; white-space: pre-wrap; word-break: break-all; }
.link { margin-top: 14px; font-family: ${fonteTitulo}; font-weight: 700; font-size: 32px; color: ${rgb(corDoTexto)}; word-break: break-all; }
.nota { margin-top: 14px; font-size: 21px; color: #a9a9b4; }
`;

// ---------- Desenho ----------

const SAIDA = path.join(L, "cartelas");
fs.mkdirSync(SAIDA, { recursive: true });
for (const f of fs.readdirSync(SAIDA)) if (/^\d+\.png$/.test(f) || f === "folha.jpg") fs.rmSync(path.join(SAIDA, f));
const QUADROS = path.join(SAIDA, "quadros");
fs.mkdirSync(QUADROS, { recursive: true });

const nome = (c) => `${String(c.n).padStart(2, "0")}.png`;

function quadroDoVideo(c) {
  const t = Math.min(c.ini + 1, (c.ini + c.fim) / 2).toFixed(2);
  const destino = path.join(QUADROS, `${String(c.n).padStart(2, "0")}.jpg`);
  const r = spawnSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", "-ss", t, "-i", path.join(L, "assets/video.mp4"), "-frames:v", "1", "-vf", `scale=${W}:${H}:force_original_aspect_ratio=decrease,pad=${W}:${H}:(ow-iw)/2:(oh-ih)/2`, "-q:v", "4", destino]);
  return r.status === 0 && fs.existsSync(destino) ? destino : null;
}

(async () => {
  let puppeteer;
  try {
    puppeteer = require(path.join(L, "node_modules/puppeteer"));
  } catch {
    console.error("Não achei o programa de desenho (node_modules/puppeteer) nesta pasta: rode o preparar do YouTube de novo.");
    process.exit(1);
  }
  const navegador = await puppeteer.launch({ headless: true, args: ["--allow-file-access-from-files"] });
  try {
    const pagina = await navegador.newPage();
    await pagina.setViewport({ width: W, height: H, deviceScaleFactor: 1 });
    const altos = [];
    for (const c of validos) {
      await pagina.setContent(`<!doctype html><html><head><meta charset="utf-8"><style>${CSS}</style></head><body>${corpo(c)}</body></html>`, { waitUntil: "load" });
      await pagina.evaluate(() => document.fonts.ready);
      if (c === validos[0]) {
        const carregadas = await pagina.evaluate(() => [...document.fonts].filter((f) => f.status === "loaded").length);
        if (faces.length && !carregadas) console.log("Aviso: as fontes da marca não carregaram; as cartelas saíram em Arial.");
      }
      const caixa = await pagina.evaluate(() => {
        const r = document.body.firstElementChild.getBoundingClientRect();
        return { top: r.top, height: r.height, width: r.width };
      });
      if (caixa.height > ALTURA_MAX) altos.push(`Cartela ${c.n} (${relogio(c.ini)}): ficou com ${Math.round(caixa.height)} px de altura, mais que metade da tela. Tire itens ou encurte o texto.`);
      await pagina.screenshot({ path: path.join(SAIDA, nome(c)), omitBackground: true });
    }
    if (altos.length) {
      console.log("O cartelas.json precisa de ajuste:");
      for (const e of altos) console.log(`- ${e}`);
      process.exit(1);
    }

    // A folha: cada cartela sobre o quadro do vídeo em que ela entra.
    const celulas = validos.map((c) => {
      const quadro = quadroDoVideo(c);
      const fundo = quadro ? `<img class="q" src="${pathToFileURL(quadro).href}">` : "";
      return `<div class="cel">${fundo}<img class="c" src="${pathToFileURL(path.join(SAIDA, nome(c))).href}"><div class="et">${c.n} · ${relogio(c.ini)} · ${c.tipo}</div></div>`;
    });
    const colunas = 3;
    const largura = 640;
    const altura = 360;
    const linhas = Math.max(1, Math.ceil(celulas.length / colunas));
    const folha = await navegador.newPage();
    await folha.setViewport({ width: colunas * largura, height: linhas * (altura + 34), deviceScaleFactor: 1 });
    // Página aberta de um arquivo: montada na memória (about:blank), o Chrome não carrega as imagens do disco.
    const temporaria = fs.mkdtempSync(path.join(os.tmpdir(), "cartelas-"));
    const paginaDaFolha = path.join(temporaria, "folha.html");
    fs.writeFileSync(paginaDaFolha, `<!doctype html><html><head><meta charset="utf-8"><style>
      body { margin: 0; background: #111; display: grid; grid-template-columns: repeat(${colunas}, ${largura}px); font: 600 18px Arial, sans-serif; color: #ddd; }
      .cel { position: relative; width: ${largura}px; height: ${altura + 34}px; }
      .cel img { position: absolute; left: 0; top: 0; width: ${largura}px; height: ${altura}px; }
      .q { background: #333; } .et { position: absolute; left: 10px; bottom: 7px; }
    </style></head><body>${celulas.join("")}</body></html>`);
    await folha.goto(pathToFileURL(paginaDaFolha).href, { waitUntil: "load" });
    const faltando = await folha.evaluate(() => [...document.images].filter((i) => !i.complete || !i.naturalWidth).length);
    await folha.screenshot({ path: path.join(SAIDA, "folha.jpg"), type: "jpeg", quality: 80, fullPage: true });
    fs.rmSync(temporaria, { recursive: true, force: true });
    if (faltando) console.log(`Aviso: ${faltando} imagens não apareceram na folha; confira as cartelas pela prévia.`);
  } finally {
    await navegador.close();
  }

  // ---------- A prévia (comp do HyperFrames) ----------
  const FIM = (DUR + 0.4).toFixed(3);
  const id = String(video.id ?? "youtube").replace(/[^a-zA-Z0-9_-]/g, "-");
  const musica = marca.musica?.arquivo && fs.existsSync(path.join(L, marca.musica.arquivo))
    ? `\n  <audio id="musica" src="${marca.musica.arquivo}" data-start="0" data-duration="${DUR.toFixed(3)}" data-track-index="11" data-volume="0.1"></audio>`
    : "";
  const imagens = validos
    .map((c) => `  <img id="cartela-${c.n}" class="clip cartela" src="cartelas/${nome(c)}" data-start="${c.ini.toFixed(3)}" data-duration="${(c.fim - c.ini).toFixed(3)}" data-track-index="2" data-name="Cartela: ${esc(c.titulo ?? c.rotulo)}" alt="">`)
    .join("\n");
  const html = `<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=${W}, height=${H}" />
<script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
<style>
  body { margin: 0; background: #000; }
  #root { position: relative; width: ${W}px; height: ${H}px; overflow: hidden; background: #000; }
  #a-roll { position: absolute; left: 0; top: 0; width: ${W}px; height: ${H}px; object-fit: contain; }
  .cartela { position: absolute; left: 0; top: 0; width: ${W}px; height: ${H}px; }
</style>
</head>
<body>
<!-- Gerado pelo cartelas.cjs a partir do cartelas.json. Para mudar uma cartela, mude o cartelas.json e rode de novo. -->
<div id="root" data-composition-id="${id}" data-start="0" data-width="${W}" data-height="${H}" data-duration="${DUR.toFixed(3)}">
  <video id="a-roll" class="clip" src="assets/video.mp4" data-start="0" data-duration="${FIM}" data-track-index="0" muted playsinline></video>
  <audio id="a-roll-audio" src="assets/video.mp4" data-start="0" data-duration="${FIM}" data-track-index="10" data-volume="1"></audio>${musica}
${imagens}
</div>
<script>
  window.__timelines = window.__timelines || {};
  const tl = gsap.timeline({ paused: true });
  for (const el of document.querySelectorAll(".cartela")) {
    const ini = Number(el.dataset.start);
    const fim = ini + Number(el.dataset.duration);
    tl.fromTo(el, { opacity: 0, y: 16 }, { opacity: 1, y: 0, duration: 0.35, ease: "power2.out" }, ini);
    tl.to(el, { opacity: 0, duration: 0.3, ease: "power1.in" }, fim - 0.3);
  }
  window.__timelines["${id}"] = tl;
</script>
</body>
</html>
`;
  fs.writeFileSync(path.join(L, "index.html"), html);
  fs.writeFileSync(path.join(L, "cartelas", "tempos.json"), JSON.stringify(validos.map((c) => ({ arquivo: `cartelas/${nome(c)}`, ini: c.ini, fim: c.fim })), null, 1));

  // ---------- Capítulos para a descrição ----------
  const caps = validos.filter((c) => c.tipo === "capitulo");
  const linhas = caps.map((c) => [c.ini, c.titulo]);
  if (!linhas.length || linhas[0][0] > 1) linhas.unshift([0, pedido.primeiroCapitulo ?? "Introdução"]);
  linhas[0][0] = 0;
  const avisos = [];
  if (linhas.length < 3) avisos.push("O YouTube só mostra os capítulos com pelo menos 3: marque mais mudanças de assunto com cartela de capítulo.");
  for (let i = 1; i < linhas.length; i++)
    if (linhas[i][0] - linhas[i - 1][0] < 10) avisos.push(`O capítulo "${linhas[i][1]}" começa menos de 10 s depois do anterior: o YouTube recusa capítulo tão curto.`);
  fs.writeFileSync(path.join(L, "capitulos.txt"), `${linhas.map(([t, titulo]) => `${relogio(t)} ${titulo}`).join("\n")}\n`);

  const porTipo = {};
  for (const c of validos) porTipo[c.tipo] = (porTipo[c.tipo] ?? 0) + 1;
  console.log(`${validos.length} cartelas em ${relogio(DUR)} de vídeo: ${Object.entries(porTipo).map(([t, n]) => `${n} ${t}`).join(", ")}.`);
  console.log(`Folha para conferir: ${path.join(SAIDA, "folha.jpg")}`);
  console.log(`Capítulos (${linhas.length}): ${path.join(L, "capitulos.txt")}`);
  for (const a of avisos) console.log(`Aviso: ${a}`);
})().catch((erro) => {
  console.error(`Não consegui desenhar as cartelas: ${erro.message}`);
  process.exit(1);
});
