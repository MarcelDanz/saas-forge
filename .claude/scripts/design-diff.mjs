#!/usr/bin/env node
// design-diff: compare a Svelte route, rendered on the server, with its design document.
// No browser. No dev server. See .claude/conventions/design/design-diff.md.
// Usage: node .claude/scripts/design-diff.mjs --design <html> --route <svelte file> --fixture <json>
//        [--root <vite root>] [--css <file>]... [--assets <ASSETS.md>] [--allow <text>]...
import { readFileSync, existsSync } from 'node:fs';
import { createRequire } from 'node:module';
import { resolve, dirname, join, relative } from 'node:path';

const argv = process.argv.slice(2);
const opt = (name, fallback) => { const i = argv.indexOf('--' + name); return i >= 0 ? argv[i + 1] : fallback; };
const all = (name) => argv.flatMap((a, i) => (a === '--' + name ? [argv[i + 1]] : []));
const designFile = opt('design');
const routeFile = opt('route');
const fixtureFile = opt('fixture');
if (!designFile || !routeFile || !fixtureFile) {
  console.error('usage: node design-diff.mjs --design <html> --route <svelte file> --fixture <json> [--root <dir>] [--css <file>]... [--assets <ASSETS.md>] [--allow <text>]...');
  process.exit(2);
}
const repo = process.cwd();
const root = resolve(opt('root', repo));
const assetsFile = resolve(opt('assets', join(repo, 'lore/design/ASSETS.md')));
const allowed = all('allow');

// Load the project's own packages. The suite adds no dependency.
const need = (name) => {
  for (const base of [root, repo]) {
    try { return createRequire(join(base, 'package.json'))(name); } catch { /* try the next base */ }
  }
  console.error(`design-diff: install "${name}" as a dev dependency of the project (check it with npmscan first).`);
  process.exit(2);
};
const { JSDOM } = need('jsdom');
const postcss = need('postcss');
const { createServer } = need('vite');

// ---------- Render the route ----------
async function renderRoute() {
  const server = await createServer({ root, logLevel: 'silent', server: { middlewareMode: true, hmr: false, watch: null }, appType: 'custom' });
  try {
    const url = '/' + relative(root, resolve(routeFile)).split('\\').join('/');
    const mod = await server.ssrLoadModule(url);
    const { render } = await server.ssrLoadModule('svelte/server');
    const props = JSON.parse(readFileSync(fixtureFile, 'utf8'));
    const { body, head } = render(mod.default, { props });
    // Collect the compiled CSS of the component tree. The client transform has the CSS imports.
    const env = server.environments?.client;
    const seen = new Set(); const css = [];
    const walk = async (url) => {
      if (seen.has(url)) return; seen.add(url);
      if (/\.css($|\?)|type=style/.test(url)) {
        const r = await (env ? env.transformRequest(url) : server.transformRequest(url)).catch(() => null);
        // Vite returns the CSS as a JS string: const __vite__css = "...".
        const m = r?.code?.match(/const __vite__css = ("(?:[^"\\]|\\.)*")/);
        if (m) css.push(JSON.parse(m[1]));
        return;
      }
      if (!/\.(svelte|js|ts)($|\?)/.test(url) || url.includes('node_modules') || url.startsWith('/@')) return;
      const r = await (env ? env.transformRequest(url) : server.transformRequest(url)).catch(() => null);
      if (!r) return;
      const m = env ? await env.moduleGraph.getModuleByUrl(url) : await server.moduleGraph.getModuleByUrl(url);
      for (const c of m?.importedModules ?? []) await walk(c.url);
    };
    await walk(url);
    return { html: `<!doctype html><html><head>${head}</head><body>${body}</body></html>`, css };
  } finally { await server.close(); }
}

// ---------- Helpers ----------
const readCss = (file) => readFileSync(file, 'utf8');
const SKIP = new Set(['SCRIPT', 'STYLE', 'LINK', 'META', 'TITLE', 'NOSCRIPT', 'TEMPLATE']);
const norm = (s) => s.replace(/\s+/g, ' ').trim();
const ATTRS = ['alt', 'href', 'src', 'type', 'name', 'for', 'role', 'lang'];

function designDoc() {
  const html = readFileSync(designFile, 'utf8');
  const dom = new JSDOM(html);
  const css = [];
  for (const link of dom.window.document.querySelectorAll('link[rel="stylesheet"]')) {
    const f = resolve(dirname(designFile), link.getAttribute('href'));
    if (existsSync(f)) css.push(readCss(f));
  }
  dom.window.document.querySelectorAll('style').forEach((s) => css.push(s.textContent));
  return { doc: dom.window.document, css };
}

const elementChildren = (el) => [...el.children].filter((c) => !SKIP.has(c.tagName));
const directText = (el) => norm([...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join(' '));
const label = (el) => {
  const parts = []; for (let n = el; n && n.tagName && n.tagName !== 'BODY'; n = n.parentElement) {
    const same = n.parentElement ? [...n.parentElement.children].filter((c) => c.tagName === n.tagName) : [n];
    parts.unshift(`${n.tagName.toLowerCase()}${same.length > 1 ? `[${same.indexOf(n) + 1}]` : ''}`);
  }
  return parts.join(' > ') || 'body';
};

// ---------- DOM compare ----------
function compareDom(d, r, out) {
  // A picture slot (data-slot) and a live region (data-live) are skipped: only the marker must exist.
  for (const attr of ['data-slot', 'data-live']) {
    const slot = d.getAttribute(attr);
    if (slot !== null) {
      if (r.getAttribute(attr) !== slot) out.push(`DOM ${label(r)}: missing ${attr}="${slot}"`);
      return;
    }
  }
  if (d.tagName !== r.tagName) { out.push(`DOM ${label(d)}: tag <${d.tagName.toLowerCase()}> in the design, <${r.tagName.toLowerCase()}> in the component`); return; }
  for (const a of [...ATTRS, ...[...d.attributes].map((x) => x.name).filter((n) => n.startsWith('aria-') || n === 'data-copy')]) {
    const dv = d.getAttribute(a); const rv = r.getAttribute(a);
    if (dv !== null && dv !== rv) out.push(`DOM ${label(d)}: ${a}="${dv}" in the design, ${rv === null ? 'missing' : `"${rv}"`} in the component`);
  }
  const dt = directText(d); const rt = directText(r);
  if (dt !== rt) out.push(`TEXT ${label(d)}: "${dt.slice(0, 60)}" in the design, "${rt.slice(0, 60)}" in the component`);
  const dc = elementChildren(d); const rc = elementChildren(r);
  if (dc.length !== rc.length) out.push(`DOM ${label(d)}: ${dc.length} child elements in the design, ${rc.length} in the component`);
  for (let i = 0; i < Math.min(dc.length, rc.length); i++) compareDom(dc[i], rc[i], out);
}

// ---------- CSS compare ----------
function parseRules(cssList) {
  const rules = []; let order = 0;
  const visit = (node, important) => {
    node.each((n) => {
      if (n.type === 'rule') {
        if (/(^|[^\\])::|:(hover|focus|active|focus-visible|focus-within|disabled|checked|visited|before|after|first-line|first-letter|placeholder|selection)/.test(n.selector)) return;
        const decls = []; n.each((x) => { if (x.type === 'decl') decls.push({ prop: x.prop, value: x.value, important: x.important }); });
        for (const sel of n.selectors) rules.push({ sel: sel.trim(), decls, order: order++, spec: specificity(sel) });
      } else if (n.type === 'atrule' && /^(layer|supports)$/.test(n.name) && n.nodes) visit(n);
    });
  };
  for (const css of cssList) { try { visit(postcss.parse(css)); } catch { /* skip bad CSS */ } }
  return rules;
}
const specificity = (s) => {
  const ids = (s.match(/#[\w-]+/g) || []).length;
  const cls = (s.match(/\.[\w-]+|\[[^\]]+\]|:(?!:)[\w-]+(\([^)]*\))?/g) || []).filter((x) => !/^:(is|where|not)/.test(x)).length;
  const types = (s.replace(/#[\w-]+|\.[\w-]+|\[[^\]]+\]|:[\w-]+(\([^)]*\))?/g, ' ').match(/(^|[\s>+~])[a-z][\w-]*/gi) || []).length;
  return ids * 10000 + cls * 100 + types;
};
function rootVars(rules) {
  const vars = {};
  for (const r of rules) if (/^(:root|html)$/.test(r.sel)) for (const d of r.decls) if (d.prop.startsWith('--')) vars[d.prop] = d.value;
  return vars;
}
const resolveVars = (value, vars, depth = 0) => (depth > 8 ? value : value.replace(/var\(\s*(--[\w-]+)\s*(?:,\s*([^)]+))?\)/g, (_, name, fb) => (vars[name] !== undefined ? resolveVars(vars[name], vars, depth + 1) : fb ?? `var(${name})`)));
const normValue = (v) => norm(v).toLowerCase().replace(/\s*,\s*/g, ',').replace(/"/g, "'");
function cascade(el, rules, vars) {
  const winners = {};
  for (const r of rules) {
    let hit = false; try { hit = el.matches(r.sel); } catch { hit = false; }
    if (!hit) continue;
    for (const d of r.decls) {
      if (d.prop.startsWith('--')) continue;
      const rank = [d.important ? 1 : 0, r.spec, r.order];
      const old = winners[d.prop];
      if (!old || rank[0] > old.rank[0] || (rank[0] === old.rank[0] && (rank[1] > old.rank[1] || (rank[1] === old.rank[1] && rank[2] > old.rank[2])))) winners[d.prop] = { rank, value: normValue(resolveVars(d.value, vars)) };
    }
  }
  return winners;
}
function compareCss(d, r, dRules, rRules, dVars, rVars, out) {
  if (d.getAttribute('data-slot') !== null || d.getAttribute('data-live') !== null || d.tagName !== r.tagName) return;
  const dw = cascade(d, dRules, dVars); const rw = cascade(r, rRules, rVars);
  for (const [prop, { value }] of Object.entries(dw)) {
    if (rw[prop]?.value !== value) out.push(`CSS ${label(d)}: ${prop}: ${value} in the design, ${rw[prop] ? rw[prop].value : 'missing'} in the component`);
  }
  const dc = elementChildren(d); const rc = elementChildren(r);
  for (let i = 0; i < Math.min(dc.length, rc.length); i++) compareCss(dc[i], rc[i], dRules, rRules, dVars, rVars, out);
}

// ---------- Assets ----------
function checkAssets(doc, out) {
  const srcs = new Set();
  doc.querySelectorAll('img[src], source[src], video[poster]').forEach((e) => srcs.add(e.getAttribute('src') ?? e.getAttribute('poster')));
  doc.querySelectorAll('[srcset]').forEach((e) => e.getAttribute('srcset').split(/,\s+/).forEach((s) => srcs.add(s.trim().split(/\s+/)[0])));
  const list = existsSync(assetsFile) ? readFileSync(assetsFile, 'utf8') : '';
  for (const src of srcs) {
    if (!src || !src.startsWith('/assets/')) continue;
    let name = src.slice('/assets/'.length).replace(/[?#].*$/, '');
    try { name = decodeURIComponent(name); } catch { /* keep the raw name */ }
    const row = list.split('\n').find((l) => l.startsWith('|') && l.split('|').some((c) => { const v = c.trim().replace(/`/g, '').replace(/^\.?\//, ''); return v.endsWith('/assets/' + name) || v === 'assets/' + name || v === name; }));
    if (!row) { out.push(`ASSET ${src}: no row in ASSETS.md`); continue; }
    const cells = row.split('|').map((c) => c.trim().replace(/`/g, ''));
    const [path, format, size, status] = [cells[2], cells[3], cells[4], cells[5]];
    if (!path || !existsSync(resolve(repo, path))) { out.push(`ASSET ${src}: file ${path} does not exist`); continue; }
    const ext = path.split('.').pop().toLowerCase();
    const norm = (e) => (e === 'jpeg' ? 'jpg' : e);
    if (format && norm(ext) !== norm(format.toLowerCase())) out.push(`ASSET ${src}: format is ${ext}, ASSETS.md asks for ${format}`);
    if ((status ?? '').toLowerCase() !== 'delivered') continue; // a stand-in holds the slot. Only the real file must have the size.
    const want = /^(\d+)\s*[x×]\s*(\d+)/i.exec(size ?? '');
    if (size && !want) { out.push(`ASSET ${src}: the size cell "${size}" is not "<width>x<height>". Write it in that form.`); continue; }
    const have = want && imageSize(readFileSync(resolve(repo, path)), ext);
    if (want && !have && ['png', 'jpg', 'jpeg', 'webp'].includes(ext)) { out.push(`ASSET ${src}: the file is not a valid ${ext} image (the header cannot be read)`); continue; }
    if (want && have && (have.width < +want[1] || have.height < +want[2])) {
      out.push(`ASSET ${src}: size is ${have.width}x${have.height}, ASSETS.md asks for ${want[1]}x${want[2]}`);
    }
  }
}

// Read the pixel size from the file header. Returns null for a format that has no size here (svg, others).
function imageSize(b, ext) {
  if (ext === 'png' && b.length > 24 && b.readUInt32BE(0) === 0x89504e47) return { width: b.readUInt32BE(16), height: b.readUInt32BE(20) };
  if (ext === 'webp' && b.length > 30 && b.toString('ascii', 0, 4) === 'RIFF') {
    const kind = b.toString('ascii', 12, 16);
    if (kind === 'VP8X') return { width: 1 + b.readUIntLE(24, 3), height: 1 + b.readUIntLE(27, 3) };
    if (kind === 'VP8 ') return { width: b.readUInt16LE(26) & 0x3fff, height: b.readUInt16LE(28) & 0x3fff };
    if (kind === 'VP8L') { const v = b.readUInt32LE(21); return { width: (v & 0x3fff) + 1, height: ((v >> 14) & 0x3fff) + 1 }; }
  }
  if ((ext === 'jpg' || ext === 'jpeg') && b[0] === 0xff && b[1] === 0xd8) {
    for (let i = 2; i + 9 < b.length; ) {
      if (b[i] !== 0xff) { i++; continue; }
      const marker = b[i + 1];
      if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) return { height: b.readUInt16BE(i + 5), width: b.readUInt16BE(i + 7) };
      i += 2 + b.readUInt16BE(i + 2);
    }
  }
  return null;
}

// ---------- Run ----------
const { doc: dDoc, css: dCss } = designDoc();
const rendered = await renderRoute();
const rDom = new JSDOM(rendered.html);
const extra = all('css').map((f) => readCss(resolve(f)));
const rCss = [...extra, ...rendered.css];
const dRules = parseRules(dCss); const rRules = parseRules(rCss);
const dVars = rootVars(dRules); const rVars = rootVars(rRules);

const out = [];
compareDom(dDoc.body, rDom.window.document.body, out);
compareCss(dDoc.body, rDom.window.document.body, dRules, rRules, dVars, rVars, out);
checkAssets(dDoc, out);
const tokenFiles = ['lore/design/tokens.css', 'packages/ui/tokens.css'].map((f) => join(repo, f));
if (tokenFiles.every((f) => existsSync(f)) && readFileSync(tokenFiles[0], 'utf8') !== readFileSync(tokenFiles[1], 'utf8')) {
  out.push('TOKENS packages/ui/tokens.css differs from lore/design/tokens.css. Copy the design file.');
}

const left = out.filter((line) => !allowed.some((a) => line.includes(a)));
if (left.length === 0) { console.log('design-diff: no difference.'); process.exit(0); }
console.log(`design-diff: ${left.length} difference(s):`);
for (const line of left) console.log('  ' + line);
process.exit(1);
