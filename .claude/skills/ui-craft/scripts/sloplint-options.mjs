import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync, realpathSync, existsSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, extname, dirname, basename, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const GENRES = ['editorial', 'modern-minimal', 'atmospheric', 'playful'];
const args = process.argv.slice(2);
export const opts = { genre: null, scope: 'page', json: false, render: false, tier: null, stage: 'page', before: false, kept: false, urls: [], paths: [] };
for (let i = 0; i < args.length; i++) {
  const a = args[i];
  if (a === '--genre') { opts.genre = args[++i]; }
  else if (a === '--scope') { opts.scope = args[++i]; }
  else if (a === '--json') { opts.json = true; }
  else if (a === '--render') { opts.render = true; }
  else if (a === '--before') { opts.before = true; }
  else if (a === '--kept') { opts.kept = true; }
  else if (a === '--tier') { opts.tier = args[++i]; }
  else if (a === '--stage') { opts.stage = args[++i]; }
  else if (a === '--url') { opts.urls.push(args[++i]); opts.render = true; }
  else if (a === '--help' || a === '-h') { usage(); process.exit(0); }
  else if (a.startsWith('--')) { console.error(`unknown flag ${a}`); usage(); process.exit(2); }
  else opts.paths.push(a);
}
function usage() {
  console.error('usage: node sloplint.mjs <file-or-dir ...> [--genre editorial|modern-minimal|atmospheric|playful] [--scope page|component|app] [--stage hero|page] [--json] [--render] [--url http://localhost:3000] [--tier floor] [--before | --kept]');
  console.error('--before records what the target says and does (reports/before.json, screenshots in reports/before); --kept checks a redesign against that record');
  console.error('reads .html and .css, plus .jsx .tsx .vue .svelte .astro (Tailwind class strings, cn/clsx/cva calls); skips node_modules, dist, build, coverage and dot folders');
}
if (!opts.paths.length && !opts.urls.length) { usage(); process.exit(2); }
if (!['hero', 'page'].includes(opts.stage)) { console.error('--stage must be hero or page'); process.exit(2); }
if (opts.urls.some((u) => !/^https?:\/\//.test(u || ''))) { console.error('--url takes an http or https address'); process.exit(2); }
if (opts.genre && !GENRES.includes(opts.genre)) {
  console.error(`--genre must be one of: ${GENRES.join(', ')}`); process.exit(2);
}
if (!['page', 'component', 'app'].includes(opts.scope)) {
  console.error('--scope must be page, component or app'); process.exit(2);
}
if (opts.before && opts.kept) { console.error('--before records and --kept compares; pass one'); process.exit(2); }
