import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync, realpathSync, existsSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, extname, dirname, basename, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { braceEnd, cutGlued, clsLits, getAttr, directChildren, plainText, innerOf, parseColor, srgbToOklch, isTokenRule, resolveVars, firstFamily, pxOf } from './sloplint-parse.mjs';
import { rel, trunc, findings, report } from './sloplint-gates.mjs';
import { GENERIC_FAMILIES, mergedDeclsBySelector, bannedGradient } from './sloplint-checks-a.mjs';
import { EYEBROW_ANCESTOR_SKIP, EYEBROW_BLOCKY, EYEBROW_ANNOUNCE, monoIsMaterial } from './sloplint-checks-b.mjs';
import { baseSelector } from './sloplint-checks-c.mjs';

function splitTop(v) {
  const out = [];
  let depth = 0, cur = '';
  for (const ch of v) {
    if (ch === '(') depth++;
    if (ch === ')') depth--;
    if (ch === ',' && depth === 0) { out.push(cur); cur = ''; } else cur += ch;
  }
  if (cur.trim()) out.push(cur);
  return out;
}
const COLOR_RE = /#[0-9a-fA-F]{3,8}\b|oklch\([^)]*\)|rgba?\([^)]*\)|hsla?\([^)]*\)|color-mix\((?:[^()]|\([^()]*\))*\)|\b(white|black|transparent)\b/i;
const lengthPx = (x) => (x === '0' ? 0 : pxOf(x));
export function check29Glow(ctx) {
  const seen = new Set();
  const once = (key, file, line, ev, fix) => { if (seen.has(key)) return; seen.add(key); report(29, 'WARN', file, line, ev, fix); };
  for (const r of mergedDeclsBySelector(ctx)) {
    if (isTokenRule(r)) continue;
    const local = {};
    for (const d of r.decls) if (d.prop.startsWith('--')) local[d.prop] = d.value;
    const bf = r.decls.find((d) => /^(-webkit-)?backdrop-filter$/.test(d.prop) && /blur\(/i.test(d.value));
    if (bf) {
      const bgD = r.decls.filter((d) => /^background(-color)?$/.test(d.prop)).pop();
      const rv = bgD ? resolveVars(bgD.value, ctx.tokens, local).trim() : '';
      const c = parseColor(rv);
      const mixed = /color-mix\([^)]*\b(white|black|--color-(paper|ink))\b[^)]*\btransparent\b/i.test(rv);
      const nearWhite = c && c.r > 0.85 && c.g > 0.85 && c.b > 0.85;
      const nearBlack = c && c.r < 0.15 && c.g < 0.15 && c.b < 0.15;
      if ((c && c.alpha < 0.95 && (nearWhite || nearBlack)) || (!c && mixed)) {
        once('glass:' + r.selector, r.file, bf.line, `glass panel: backdrop-filter blur over a translucent ${nearBlack ? 'black' : 'white'} on ${trunc(r.selector, 36)}`, 'Solid or grained surface; elevation by lightness');
      }
    }
    for (const d of r.decls) {
      if (d.prop !== 'box-shadow') continue;
      for (const part of splitTop(resolveVars(d.value, ctx.tokens, local))) {
        const cm = COLOR_RE.exec(part);
        if (!cm) continue;
        const c = parseColor(cm[0]);
        if (!c || c.alpha <= 0.05) continue;
        const ok = c.okl || srgbToOklch(c);
        if (ok.C <= 0.04) continue;
        const lens = part.replace(cm[0], ' ').replace(/\binset\b/, ' ').trim().split(/\s+/).filter(Boolean).map(lengthPx);
        if (lens.length >= 3 && lens[0] === 0 && lens[1] === 0 && lens[2] != null && lens[2] > 20) {
          once('glow:' + r.selector, r.file, d.line, `chromatic zero-offset glow (blur ${Math.round(lens[2])}px) on ${trunc(r.selector, 36)}`, 'Shadows carry offset and blur in a neutral; colour is not depth');
          break;
        }
      }
    }
    if (/::(before|after)/.test(r.selector) && r.decls.some((d) => d.prop === 'position' && /absolute|fixed/.test(d.value))) {
      const f = r.decls.find((d) => d.prop === 'filter' && /blur\(\s*(\d+(?:\.\d+)?)px/i.test(d.value));
      const n = f ? parseFloat(/blur\(\s*(\d+(?:\.\d+)?)px/i.exec(f.value)[1]) : 0;
      if (n > 40) once('orb:' + r.selector, r.file, f.line, `blurred orb: filter blur(${n}px) on the positioned ${trunc(r.selector, 36)}`, 'Delete the wash; a surface is paper or ground, not a light show');
    }
  }
}

export function check11Lift(ctx) {
  const lifts = new Map();
  for (const r of mergedDeclsBySelector(ctx)) {
    if (!/:hover/.test(r.selector)) continue;
    const t = r.decls.find((d) => (d.prop === 'transform' && /translateY\(\s*-\s*\d/.test(resolveVars(d.value, ctx.tokens))) || (d.prop === 'translate' && /^0(px)?\s+-\d/.test(resolveVars(d.value, ctx.tokens))));
    const sh = r.decls.find((d) => d.prop === 'box-shadow');
    if (t && sh) for (const part of r.selector.split(',')) lifts.set(baseSelector(part), { r, t });
  }
  if (lifts.size < 3) return;
  const third = [...lifts.values()][2];
  report(11, 'WARN', third.r.file, third.t.line, `the hover lift (translateY plus shadow) on ${lifts.size} selectors (${trunc([...lifts.keys()].slice(0, 3).join(', '), 44)})`, 'One signal per element; the same lift on every card is the template');
}

export function check15Fade(ctx) {
  const focusProps = new Map();
  for (const r of ctx.rules) {
    if (!/:focus-visible/.test(r.selector)) continue;
    for (const part of r.selector.split(',')) {
      if (!/:focus-visible/.test(part)) continue;
      const base = baseSelector(part).replace(/^\*$/, '');
      const set = focusProps.get(base) || new Set();
      for (const d of r.decls) {
        if (d.prop === 'box-shadow') set.add('box-shadow');
        if (/^outline/.test(d.prop)) set.add('outline');
      }
      focusProps.set(base, set);
    }
  }
  if (!focusProps.size) return;
  const global = focusProps.get('') || new Set();
  for (const r of ctx.rules) {
    if (r.keyframes || /:focus|:hover|:active/.test(r.selector)) continue;
    for (const d of r.decls) {
      if (d.prop !== 'transition' && d.prop !== 'transition-property') continue;
      for (const prop of ['box-shadow', 'outline']) {
        if (!new RegExp(`(^|[\\s,])${prop}(-[a-z]+)?\\b`).test(d.value)) continue;
        const own = r.selector.split(',').some((p) => (focusProps.get(baseSelector(p)) || new Set()).has(prop));
        if (global.has(prop) || own) {
          report(15, 'FAIL', r.file, d.line, `${trunc(r.selector, 32)} transitions ${prop} while :focus-visible sets it (the ring fades in)`, 'Rings appear instantly: transition the hover property only, or draw the ring with a property that is not transitioned');
          break;
        }
      }
    }
  }
}

export function checkF7Pills(ctx) {
  const CONTROLISH = /btn|button|cta|input|select|textarea|switch|toggle|control|chip|pill|tag|badge|status/i;
  const sels = new Set();
  let where = null;
  for (const r of mergedDeclsBySelector(ctx)) {
    if (isTokenRule(r)) continue;
    const d = r.decls.filter((x) => x.prop === 'border-radius').pop();
    if (!d) continue;
    if (!/^(9999px|999px|50rem)$/.test(resolveVars(d.value, ctx.tokens).trim())) continue;
    for (const part of r.selector.split(',')) {
      const b = baseSelector(part);
      if (!b || CONTROLISH.test(b)) continue;
      sels.add(b);
      where = where || { r, d };
    }
  }
  if (sels.size >= 5) report('F7', 'WARN', where.r.file, where.d.line, `the pill radius on ${sels.size} non-control selectors (${trunc([...sels].slice(0, 4).join(', '), 48)})`, 'Pills are for controls; boxes and media take the card radius');
}

const TW_SIZE = { xs: 12, sm: 14, base: 16, lg: 18, xl: 20, '2xl': 24, '3xl': 30, '4xl': 36, '5xl': 48, '6xl': 60, '7xl': 72, '8xl': 96, '9xl': 128 };
const TW_TRACK = { tighter: -0.05, tight: -0.025, normal: 0, wide: 0.025, wider: 0.05, widest: 0.1 };
const TW_HUE = { red: 25, orange: 47, amber: 70, yellow: 86, lime: 131, green: 150, emerald: 163, teal: 183, cyan: 215, sky: 237, blue: 260, indigo: 277, violet: 293, purple: 304, fuchsia: 322, pink: 354, rose: 16 };
const TW_COLOURS = 'slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose';
const TW_PAL = new RegExp(`^(?:bg|text|border(?:-[xytrblse])?|ring(?:-offset)?|outline|decoration|divide|from|via|to|fill|stroke|shadow|accent|caret|placeholder|inset-shadow|inset-ring|drop-shadow)-(?:${TW_COLOURS})-(?:50|[1-9]00|950)(?:\\/(?:\\d{1,3}|\\[[^\\]]*\\]))?$`);
const TW_SHADE = new RegExp(`^(${TW_COLOURS})-(?:50|[1-9]00|950)(?:\\/\\S*)?$`);
const TW_ACCENT = /^text-(?:red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose)-(?:500|600|700)(?:\/\S*)?$/;
const TW_PURPLE = /^(?:purple|violet|fuchsia|indigo)$/;
const TW_BLUE = /^(?:blue|sky|cyan|indigo)$/;
const TW_PINK = /^(?:pink|rose)$/;
const TW_GREY = /^(?:slate|gray|zinc|neutral|stone)$/;
const TW_NONFILL = /^bg-(?:none|transparent|inherit|current|fixed|local|scroll|cover|contain|auto|center|top|bottom|left|right|no-repeat|repeat(?:-[\w-]+)?|(?:left|right|top|bottom)-(?:top|bottom|left|right)|clip-[\w-]+|origin-[\w-]+|blend-[\w-]+|gradient-to-[\w-]+|(?:linear|radial|conic)(?:-.*)?|size-.*|position-.*|\[(?:url|length|position|size|image|(?:repeating-)?(?:linear|radial|conic)-gradient)[^\]]*\].*)$/;
const TW_GLASS = /^bg-(?:white|black|(?:slate|gray|zinc|neutral|stone)-(?:50|100|900|950)|paper|ink|background|foreground)\/(\d{1,2}|\[(?:0?\.\d+|\d{1,2}%)\])$/;
const TW_MONO = /mono|courier|jetbrains|plex mono|geist mono|commit|fira code|space mono|dm mono|roboto mono|source code|silkscreen/i;
const TW_LOGO = /logo|brand|wordmark/i;
const TW_ROOT = { size: null, em: null, upper: false, caps: false, noLabel: false, code: false, eyeSkip: false, inOl: false, logo: false, logoSelf: false };
const TW_PARSED = new Map();

function twParse(tok) {
  let p = TW_PARSED.get(tok);
  if (p) return p;
  const variants = [];
  let depth = 0, cur = '';
  for (const ch of tok) {
    if (ch === '[' || ch === '(') depth++;
    else if ((ch === ']' || ch === ')') && depth > 0) depth--;
    if (ch === ':' && depth === 0) { variants.push(cur); cur = ''; } else cur += ch;
  }
  let base = cur;
  if (base.startsWith('!')) base = base.slice(1);
  if (base.endsWith('!')) base = base.slice(0, -1);
  const neg = base.length > 1 && base.startsWith('-');
  if (neg) base = base.slice(1);
  p = { variants: variants.map((v) => v.replace(/^(?:group|peer)-/, '').replace(/\/[\w-]+$/, '')), base, neg };
  TW_PARSED.set(tok, p);
  return p;
}

const twTokens = (ctx) => ctx.twTok || ctx.tokens;
const twValue = (tok, v) => resolveVars(v, tok).trim().replace(/^(-?)\./, '$10.');

function twSize(ctx, b) {
  const tok = twTokens(ctx);
  let m = /^text-(xs|sm|base|lg|[2-9]?xl)(?:\/\S+)?$/.exec(b);
  if (m) return TW_SIZE[m[1]];
  m = /^text-(?:\[(?:length:)?([^\]]+)\]|\((?:length:)?(--[\w-]+)\))(?:\/\S+)?$/.exec(b);
  let v = m ? (m[1] ? m[1].replace(/_/g, ' ') : `var(${m[2]})`) : null;
  if (!m) {
    m = /^text-([a-z][\w-]*?)(?:\/\S+)?$/.exec(b);
    v = m && tok[`--text-${m[1]}`];
  }
  if (!v) return null;
  const r = twValue(tok, v);
  const cl = /^clamp\(\s*([^,]+),/.exec(r);
  return pxOf(cl ? twValue(tok, cl[1]) : r);
}

function twTrack(ctx, b, neg) {
  const tok = twTokens(ctx);
  let m = /^tracking-(tighter|tight|normal|wide|wider|widest)$/.exec(b);
  let v = null;
  if (m) v = `${TW_TRACK[m[1]]}em`;
  else if ((m = /^tracking-(?:\[([^\]]+)\]|\((--[\w-]+)\))$/.exec(b))) v = m[1] ? m[1].replace(/_/g, ' ') : `var(${m[2]})`;
  else if ((m = /^tracking-([a-z][\w-]*)$/.exec(b)) && tok[`--tracking-${m[1]}`]) v = tok[`--tracking-${m[1]}`];
  if (v == null) return null;
  const r = twValue(tok, v);
  const e = /^(-?\d*\.?\d+)em$/.exec(r);
  const px = e ? null : pxOf(r);
  if (!e && px == null) return null;
  const out = e ? parseFloat(e[1]) : px;
  return e ? { em: neg ? -out : out } : { px: neg ? -out : out };
}

const twHue = (c) => {
  if (!c || c.alpha <= 0.05) return null;
  const ok = c.okl || srgbToOklch(c);
  return ok.C > 0.04 ? ok.H : null;
};
function twStop(ctx, v, tok) {
  if (/^\[?-?\d*\.?\d+%\]?$/.test(v)) return null;
  const tokens = twTokens(ctx);
  const pm = TW_SHADE.exec(v);
  if (pm) return { tok, kind: 'palette', pal: pm[1], hue: TW_GREY.test(pm[1]) ? null : TW_HUE[pm[1]] };
  if (/^(?:white|black|transparent|current|inherit)(?:\/\S*)?$/.test(v)) return { tok, kind: 'plain', hue: null };
  if (v.startsWith('(')) return { tok, kind: 'token', hue: twHue(parseColor(twValue(tokens, `var${v.replace(/\/\S*$/, '').replace(/^\((?:color:)?/, '(')}`))) };
  if (v.startsWith('[')) {
    const inner = v.slice(1, v.lastIndexOf(']')).replace(/_/g, ' ');
    return { tok, kind: /var\(/.test(inner) ? 'token' : 'literal', hue: twHue(parseColor(twValue(tokens, inner))) };
  }
  const tv = tokens[`--color-${v.replace(/\/\S*$/, '')}`];
  return { tok, kind: 'token', hue: tv ? twHue(parseColor(twValue(tokens, tv))) : null };
}

function twFamily(v) {
  if (/var\(/.test(v)) return null;
  const named = v.replace(/^family-name:/, '');
  if (named === v && !/^['"]/.test(v) && /^(?:\d|weight:|number:)/.test(v)) return null;
  const fam = firstFamily(named.replace(/_/g, ' '));
  return !fam || GENERIC_FAMILIES.has(fam) ? null : fam;
}

function twLiterals(b, tok, f) {
  for (const m of b.matchAll(/\[([^\]]+)\]/g)) {
    const v = m[1].replace(/url\([^)]*\)/gi, ' ').replace(/_/g, ' ');
    const fam = /^font-family:(.+)$/.exec(v);
    if (fam && !/var\(/.test(fam[1]) && !GENERIC_FAMILIES.has(firstFamily(fam[1]))) f.font = f.font || tok;
    for (const c of v.matchAll(TW_COLOR_LIT)) {
      const col = parseColor(c[0]);
      if (col && col.alpha > 0) f.colours.push({ tok, oklch: /^oklch/i.test(c[0]) });
    }
  }
}
const TW_COLOR_LIT = /#[0-9a-fA-F]{3,8}\b|oklch\([^)]*\)|rgba?\([^)]*\)|hsla?\([^)]*\)/g;

function twInfo(ctx, toks, tw) {
  const f = {
    upper: false, normalCase: false, caps: false, size: null, em: null, mono: false, accent: null,
    tAll: null, bounce: null, overshoot: null, hScale: null, hRotate: null, grad: false, stops: [], clip: false, clear: false,
    bblur: null, glass: null, blur: 0, blurTok: null, pos: null, fill: false, shadows: [], shadowCol: null, vh: null,
    oxHidden: null, oxClip: false, colours: [], font: null, pal: [], rounded: false, cols3: false, animate: null,
    transform: false, transition: false, caret: false, scrollbar: false, hero: false, padded: false,
  };
  let sizeV = null;
  const tracks = [];
  for (const tok of toks) {
    if (tok.includes('__')) continue;
    const p = twParse(tok);
    const b = p.base;
    if (!b) continue;
    const plain = !p.variants.length;
    for (const v of p.variants) tw.variants.add(v);
    const hover = p.variants.includes('hover');
    if (TW_PAL.test(b)) f.pal.push(b.replace(/\/.*$/, ''));
    if (b.includes('[')) twLiterals(b, tok, f);
    if (/hero/i.test(b)) f.hero = true;
    if (b === 'uppercase') { f.upper = true; continue; }
    if (b === 'normal-case') { if (plain) f.normalCase = true; continue; }
    if (b === 'small-caps' || /^\[font-variant(?:-caps)?:[^\]]*(?:small|petite)-caps/.test(b) || /^\[font-feature-settings:[^\]]*(?:smcp|c2sc)/.test(b)) { f.caps = true; continue; }
    if (b.startsWith('text-')) {
      const px = twSize(ctx, b);
      if (px != null) {
        if (plain) f.size = px; else sizeV = sizeV == null ? px : Math.min(sizeV, px);
        continue;
      }
      if (b === 'text-transparent') { f.clear = true; continue; }
      if (TW_ACCENT.test(b)) f.accent = f.accent || tok;
      continue;
    }
    if (b.startsWith('tracking-')) {
      const r = twTrack(ctx, b, p.neg);
      if (r) tracks.push({ r, plain });
      continue;
    }
    if (b === 'font-mono') { f.mono = true; continue; }
    if (b.startsWith('font-')) {
      const arb = /^font-\[(.+)\]$/.exec(b);
      const fam = arb ? twFamily(arb[1]) : null;
      if (fam) { f.font = f.font || tok; if (TW_MONO.test(fam)) f.mono = true; }
      const named = !arb && /^font-([a-z][\w-]*)$/.exec(b);
      const tv = named && twTokens(ctx)[`--font-${named[1]}`];
      if (tv && /mono|courier|code/i.test(firstFamily(resolveVars(tv, twTokens(ctx))))) f.mono = true;
      continue;
    }
    if (b === 'transition-all' || /^transition-\[[^\]]*\b(?:all|width|height|top|left|right|bottom|inset)\b/.test(b) || /^\[transition(?:-property)?:[^\]]*\b(?:all|width|height|top|left)\b/.test(b)) {
      f.tAll = f.tAll || tok; f.transition = true;
      continue;
    }
    if (/^transition(?:-transform)?$/.test(b)) { f.transition = true; if (b !== 'transition') f.transform = true; continue; }
    if (b.startsWith('animate-')) {
      if (b !== 'animate-none') f.animate = f.animate || tok;
      if (b === 'animate-bounce') f.bounce = f.bounce || tok;
      continue;
    }
    const ez = /^ease-\[cubic-bezier\(([^)]*)\)\]$/.exec(b);
    if (ez) {
      const n = ez[1].split(/[,_\s]+/).filter(Boolean).map(Number);
      if (n.length === 4 && [n[1], n[3]].some((y) => y > 1.05 || y < -0.05)) f.overshoot = f.overshoot || tok;
      continue;
    }
    if (/^(?:scale|translate|rotate|skew)-/.test(b)) {
      f.transform = true;
      if (hover && /^scale-/.test(b) && !/^scale-(?:[xy]-)?100$/.test(b)) f.hScale = f.hScale || tok;
      if (hover && /^rotate-/.test(b) && b !== 'rotate-0') f.hRotate = f.hRotate || tok;
      continue;
    }
    if (/^bg-(?:gradient-to-|linear-|radial|conic)|^bg-\[(?:repeating-)?(?:linear|radial|conic)-gradient/.test(b) || /^\[background(?:-image)?:[^\]]*gradient\(/.test(b)) f.grad = true;
    const st = /^(?:from|via|to)-(.+)$/.exec(b);
    if (st) { const s = twStop(ctx, st[1], tok); if (s) f.stops.push(s); continue; }
    if (b === 'bg-clip-text' || /^\[(?:-webkit-)?background-clip:text\]$/.test(b)) { f.clip = true; continue; }
    if (b === '[-webkit-text-fill-color:transparent]') { f.clear = true; continue; }
    if (/^backdrop-blur(?:-|$)/.test(b) || /^\[(?:-webkit-)?backdrop-filter:[^\]]*blur/.test(b)) { f.bblur = f.bblur || tok; continue; }
    const bl = /^blur-(?:(2xl|3xl)|\[(\d*\.?\d+)(px|rem)\])$/.exec(b);
    if (bl) {
      const px = bl[1] ? (bl[1] === '2xl' ? 40 : 64) : parseFloat(bl[2]) * (bl[3] === 'rem' ? 16 : 1);
      if (px > f.blur) { f.blur = px; f.blurTok = tok; }
      continue;
    }
    if (b === 'absolute' || b === 'fixed') { f.pos = f.pos || b; continue; }
    if (b.startsWith('bg-')) {
      const gm = TW_GLASS.exec(b);
      if (gm) {
        const v = gm[1].replace(/^\[|\]$/g, '');
        const a = v.endsWith('%') ? parseFloat(v) / 100 : v.includes('.') ? parseFloat(v) : parseFloat(v) / 100;
        if (a < 0.95) f.glass = f.glass || tok;
      }
      if (!TW_NONFILL.test(b)) f.fill = true;
      continue;
    }
    if (b.startsWith('shadow-')) {
      const sm = /^shadow-\[(.+)\]$/.exec(b);
      if (sm) f.shadows.push({ v: sm[1], tok });
      else if (!/^shadow-(?:2xs|xs|sm|md|lg|xl|2xl|inner|none)$/.test(b)) f.shadowCol = f.shadowCol || b.slice(7);
      continue;
    }
    if (/^(?:min-)?h-(?:screen|\[[^\]]*\d\s*vh[^\]]*\])$/.test(b)) { f.vh = f.vh || tok; continue; }
    if (b === 'overflow-x-hidden') { f.oxHidden = f.oxHidden || tok; continue; }
    if (b === 'overflow-x-clip' || b === 'overflow-clip') { f.oxClip = true; continue; }
    if (/^rounded(?:-|$)/.test(b)) { if (b !== 'rounded-none') f.rounded = true; continue; }
    if (b === 'grid-cols-3') { f.cols3 = true; continue; }
    if (/^p[xytrblse]?-/.test(b)) { f.padded = true; continue; }
    if (b.startsWith('caret-')) { f.caret = true; continue; }
    if (b.startsWith('scrollbar') || b.startsWith('[scrollbar-')) f.scrollbar = true;
  }
  if (f.size == null) f.size = sizeV;
  let emV = null;
  for (const { r, plain } of tracks) {
    const em = r.em != null ? r.em : r.px / (f.size || 16);
    if (plain) f.em = em; else emV = emV == null ? em : Math.max(emV, em);
  }
  if (f.em == null) f.em = emV;
  return f;
}

const TW_CLASS_ATTR = /(?:^|\s)(class|className|:class|v-bind:class|x-bind:class|class:list)\s*=\s*/g;
function twInterp(val) {
  const parts = [];
  let i = 0, seg = '', after = false;
  while (i < val.length) {
    if (val[i] === '{') {
      parts.push(cutGlued(seg, after, true));
      const e = braceEnd(val, i);
      parts.push(clsLits(val.slice(i + 1, e)).join(' '));
      i = e + 1; seg = ''; after = true;
      continue;
    }
    seg += val[i++];
  }
  parts.push(cutGlued(seg, after, false));
  return parts.join(' ').split(/\s+/).filter(Boolean);
}
function twTokensOf(doc, t) {
  if (doc.classAt) return doc.classAt.get(t.pos) || [];
  const tag = (doc.raw || doc.src).slice(t.pos, t.end);
  if (!tag.includes('class')) return [];
  const out = [];
  for (const m of tag.matchAll(TW_CLASS_ATTR)) {
    const i = m.index + m[0].length;
    const q = tag[i];
    let val, dyn = m[1] !== 'class' && m[1] !== 'className';
    if (q === '"' || q === "'") { const e = tag.indexOf(q, i + 1); val = tag.slice(i + 1, e < 0 ? tag.length : e); }
    else if (q === '{') { val = tag.slice(i + 1, braceEnd(tag, i)); dyn = true; }
    else val = (/^[^\s>]*/.exec(tag.slice(i)) || [''])[0];
    if (dyn) out.push(...clsLits(val));
    else if (val.includes('{')) out.push(...twInterp(val));
    else out.push(...val.split(/\s+/));
  }
  for (const d of tag.matchAll(/(?:^|\s)class:(?!list\b)([\w-]+)/g)) out.push(d[1]);
  return out.filter(Boolean);
}

function twFrame(parent, t, f, toks) {
  const logo = toks.some((x) => TW_LOGO.test(x)) || TW_LOGO.test(getAttr(t.attrs, 'aria-label') || '');
  return {
    size: f && f.size != null ? f.size : parent.size,
    em: f && f.em != null ? f.em : parent.em,
    upper: f ? f.upper || (!f.normalCase && parent.upper) : parent.upper,
    caps: (f && f.caps) || parent.caps,
    noLabel: parent.noLabel || /^(?:svg|pre|code|abbr|kbd|samp)$/.test(t.name),
    code: parent.code || /^(?:pre|code|kbd|samp)$/.test(t.name),
    eyeSkip: parent.eyeSkip || EYEBROW_ANCESTOR_SKIP.test(t.name),
    inOl: parent.inOl || t.name === 'ol',
    logo: parent.logo || (t.name === 'a' && logo),
    logoSelf: logo,
  };
}

export function twGroup(ctx) {
  if (ctx._tw) return ctx._tw;
  const tw = { items: [], variants: new Set(), caret: false, scrollbar: false, motion: null, upperDisplay: false };
  ctx._tw = tw;
  const add = (it) => {
    const f = it.info;
    tw.items.push(it);
    if (f.caret) tw.caret = true;
    if (f.scrollbar) tw.scrollbar = true;
    if (!tw.motion && (f.animate || (f.transition && f.transform))) tw.motion = it;
    if (/^h[12]$/.test(it.name) && f.upper) tw.upperDisplay = true;
  };
  for (const doc of ctx.docs) {
    const stack = [];
    for (let i = 0; i < doc.tags.length; i++) {
      const t = doc.tags[i];
      if (t.close) { stack.pop(); continue; }
      const parent = stack.length ? stack[stack.length - 1] : TW_ROOT;
      const toks = twTokensOf(doc, t);
      const info = toks.length ? twInfo(ctx, toks, tw) : null;
      const frame = twFrame(parent, t, info, toks);
      if (info) add({ doc, idx: i, name: t.name, attrs: t.attrs, line: t.line, toks, info, frame });
      if (!t.selfClosing) stack.push(frame);
    }
    for (let c = 0; c < doc.comps.length; c++) {
      const t = doc.comps[c];
      if (t.close) continue;
      const toks = twTokensOf(doc, t);
      if (!toks.length) continue;
      const info = twInfo(ctx, toks, tw);
      add({ doc, idx: -1, comp: c, name: t.name, attrs: t.attrs, line: t.line, toks, info, frame: twFrame(TW_ROOT, t, info, toks) });
    }
    for (const v of doc.virtuals || []) {
      const info = twInfo(ctx, v.toks, tw);
      add({ doc, idx: -1, virtual: true, name: v.name, attrs: '', line: doc.lineOf(v.pos), toks: v.toks, info, frame: twFrame(TW_ROOT, { name: v.name, attrs: '' }, info, v.toks) });
    }
  }
  return tw;
}

export function twWhere(it) {
  return it.virtual ? `${it.name}() class string` : `<${it.name} class="${trunc(it.toks.join(' '), 32)}">`;
}

export function compInner(doc, c) {
  const open = doc.comps[c];
  if (open.selfClosing) return '';
  let depth = 1;
  for (let i = c + 1; i < doc.comps.length; i++) {
    const t = doc.comps[i];
    if (t.name !== open.name || t.selfClosing) continue;
    if (!t.close) depth++;
    else if (--depth === 0) return doc.src.slice(open.end, t.pos);
  }
  return '';
}

export function twPlain(doc, html) {
  let s = html;
  if (doc.kind !== 'html' && doc.kind !== 'jsx') for (let k = 0; k < 3 && /\{[^{}]*\}/.test(s); k++) s = s.replace(/\{[^{}]*\}/g, ' ');
  return plainText(s);
}

function twText(it) {
  if (it.text == null) {
    let inner = '';
    if (it.idx >= 0) inner = innerOf(it.doc, it.idx)?.inner || '';
    else if (it.comp != null) inner = compInner(it.doc, it.comp);
    it.text = twPlain(it.doc, inner);
  }
  return it.text;
}

function closeIndex(doc, idx) {
  if (doc.tags[idx].selfClosing) return idx;
  let depth = 1;
  for (let i = idx + 1; i < doc.tags.length; i++) {
    const t = doc.tags[i];
    if (t.selfClosing) continue;
    if (!t.close) depth++;
    else if (--depth === 0) return i;
  }
  return doc.tags.length - 1;
}

export function twGradient(ctx, f) {
  if (!f.stops.length || (!f.grad && f.stops.length < 2)) return null;
  const names = f.stops.filter((s) => s.pal).map((s) => s.pal);
  let banned = null;
  for (const a of names) {
    if (!TW_PURPLE.test(a)) continue;
    if (names.some((x) => x !== a && TW_BLUE.test(x))) { banned = 'purple-to-blue'; break; }
    if (names.some((x) => x !== a && TW_PINK.test(x))) { banned = 'purple-to-pink'; break; }
  }
  if (!banned) banned = bannedGradient(f.stops.map((s) => s.hue).filter((h) => h != null), { tokens: twTokens(ctx) });
  return { banned, text: f.clip && f.clear, list: f.stops.map((s) => s.tok).join(' ') };
}

function twGlow(ctx, f) {
  const tokens = twTokens(ctx);
  for (const s of f.shadows) {
    for (const part of splitTop(resolveVars(s.v.replace(/_/g, ' '), tokens))) {
      const cm = COLOR_RE.exec(part);
      const lens = (cm ? part.replace(cm[0], ' ') : part).replace(/\binset\b/, ' ').trim().split(/\s+/).filter(Boolean).map(lengthPx);
      if (lens.length < 3 || lens[0] !== 0 || lens[1] !== 0 || lens[2] == null || lens[2] < 8) continue;
      let chroma = 0;
      if (cm) {
        const c = parseColor(cm[0]);
        if (c && c.alpha > 0.05) chroma = (c.okl || srgbToOklch(c)).C;
      } else if (f.shadowCol) {
        const name = f.shadowCol.replace(/\/\S*$/, '');
        const pm = TW_SHADE.exec(name);
        const tv = tokens[`--color-${name}`];
        chroma = pm ? (TW_GREY.test(pm[1]) ? 0 : 0.2) : tv ? (twHue(parseColor(resolveVars(tv, tokens).trim())) != null ? 0.2 : 0) : 0;
      }
      if (chroma > 0.04) return `glow: ${s.tok}${cm ? '' : ` with shadow-${f.shadowCol}`}`;
    }
  }
  return null;
}

function twDataText(s) {
  const t = s.trim();
  const letters = (t.match(/[A-Za-z]/g) || []).length;
  const digits = (t.match(/\d/g) || []).length;
  if (digits >= letters) return true;
  if (/^v?\d+(?:\.\d+)+/.test(t) || /[⌘⌥⇧⌃⎋↵]|^(?:ctrl|cmd|alt|shift|option)\s*[+-]/i.test(t)) return true;
  if (/[{}();=<>]|^\$\s|^(?:npm|npx|pnpm|yarn|bun|git|curl|cd|ls|brew|pip|docker|node) |^--?[a-z]|[\w-]+\.[a-z][a-z0-9]{0,3}$|^[#.]?[a-z]+(?:[-_][a-z0-9]+)+$|^[a-z]+[A-Z]\w*$|^\/[\w/.-]*$|^https?:/.test(t)) return true;
  return digits > 0 && /^(?:\d{1,2}:\d{2}|(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+\d)/i.test(t);
}

function tw67(it, tw) {
  const f = it.info, fr = it.frame;
  if (!(f.upper || f.caps || (f.em != null && f.em > 0.03))) return null;
  if (fr.logo || fr.logoSelf || fr.noLabel) return null;
  const size = fr.size, em = fr.em;
  if ((size != null && size >= 24) || (size == null && /^h[1-6]$/.test(it.name))) return null;
  const caps = fr.upper || fr.caps;
  const small = size != null && size <= 15;
  const tracked = em != null && em > 0.03;
  const control = /^(?:button|input)$/.test(it.name) || /(?:button|btn|cta)$/i.test(it.name) || (it.name === 'a' && f.fill && f.padded) || /role\s*=\s*["']?button/i.test(it.attrs);
  if (tw.upperDisplay && control && (em == null || em <= 0.04)) return null;
  if (!((caps && (small || tracked)) || (tracked && small))) return null;
  return { what: fr.caps ? 'small caps' : fr.upper ? 'uppercase' : 'letter-spaced', size, em: tracked ? Math.round(em * 1000) / 1000 : null };
}

function tw54(it) {
  const f = it.info, fr = it.frame, doc = it.doc;
  if (it.idx < 0 || !/^(?:p|span|div|small)$/.test(it.name) || fr.eyeSkip) return null;
  if (!(f.upper || (f.em != null && f.em > 0.03) || f.accent)) return null;
  if (fr.size == null || fr.size > 14) return null;
  const t = doc.tags[it.idx];
  if (/role\s*=\s*["']?status|aria-live|aria-current|aria-hidden\s*=\s*["']?true/i.test(t.attrs)) return null;
  const c = closeIndex(doc, it.idx);
  const nx = doc.tags[c + 1];
  if (!nx || nx.close || !/^h[1-3]$/.test(nx.name)) return null;
  const inner = c > it.idx ? doc.src.slice(t.end, doc.tags[c].pos) : '';
  if (EYEBROW_BLOCKY.test(inner) || /<br\b|<time\b/i.test(inner)) return null;
  const href = /<a\b[^>]*\shref\s*=\s*["']([^"']*)["']/i.exec(inner);
  if (href && !/^#?$/.test(href[1].trim())) return null;
  const text = twPlain(doc, inner);
  const signal =[f.upper ? 'uppercase' : null, f.em != null && f.em > 0.03 ? `tracked ${Math.round(f.em * 1000) / 1000}em` : null, f.accent].filter(Boolean).join(', ');
  if (!text) return doc.kind !== 'html' && c > it.idx && (doc.raw || '').slice(t.end, doc.tags[c].pos).includes('{') ? { text: '', next: nx.name, signal } : null;
  const words = text.split(/[\s·/|\u2014\u2013]+/).filter(Boolean);
  if (words.length > 7 || text.length > 56 || /[\w/-]+\.[a-z]{1,4}$/i.test(text)) return null;
  const stripped = text.replace(/^\s*(?:no\.?\s*)?\d{1,3}(?:\s*[·./\u2014\u2013-]\s*|\s+|$)/i, '').trim();
  if ((stripped.match(/\d/g) || []).length >= 2) return null;
  if (fr.inOl && stripped && !EYEBROW_ANNOUNCE.test(stripped)) return null;
  return { text, next: nx.name, signal };
}

function twTiles(it, byIdx) {
  const doc = it.doc;
  let tiles = 0;
  for (const k of directChildren(doc, it.idx)) {
    if (!/<h3\b/i.test(k.html)) continue;
    const end = closeIndex(doc, k.idx);
    for (let j = k.idx + 1; j < end; j++) {
      const t = doc.tags[j];
      if (t.close) continue;
      if (/^h[1-6]$/.test(t.name)) break;
      const ti = byIdx.get(j);
      if (!ti || !ti.info.rounded || !ti.info.fill) continue;
      const inner = innerOf(doc, j);
      if (inner && /<svg\b|<[A-Z][\w.]*Icon\b|<Icon\b|<i\b[^>]*class/.test(inner.inner) && !twPlain(doc, inner.inner)) { tiles++; break; }
    }
  }
  return tiles;
}

export function checkTailwind(ctx) {
  const tw = twGroup(ctx);
  if (!tw.items.length) return;
  const had = (gate, doc, line) => findings.some((x) => x.gate === gate && x.file === rel(doc.file) && x.line === line);
  const monoOk = monoIsMaterial({ tokens: twTokens(ctx) });
  const byDoc = new Map();
  for (const it of tw.items) {
    if (!byDoc.has(it.doc)) byDoc.set(it.doc, []);
    byDoc.get(it.doc).push(it);
    const { doc, info: f } = it;
    const at = (gate, grade, ev, fix) => report(gate, grade, doc.file, it.line, ev, fix);
    const where = twWhere(it);
    if (f.tAll) at('10a', 'FAIL', `${f.tAll} on ${where}`, 'Name the properties: transition-colors, transition-opacity or transition-transform');
    if (f.bounce || f.overshoot) at(12, 'FAIL', `${f.bounce ? 'bounce' : 'overshoot easing'} ${f.bounce || f.overshoot} on ${where}`, 'Exponential ease-out on UI state; no bounce or overshoot');
    const g = twGradient(ctx, f);
    if (g && g.banned) at('2a', 'FAIL', `${g.banned} gradient${g.text ? ' text' : ''} (${g.list}) on ${where}`, 'One anchor hue, solid ink');
    else if (g && g.text) at('2b', 'FAIL', `gradient text (${g.list}) on ${where}`, 'Solid ink; weight or a display face. Guard: a single-hue ramp from two tokens with 40 and 41 passing');
    const g29 = f.bblur && f.glass ? `glass: ${f.bblur} over ${f.glass}`
      : f.blur >= 40 && f.pos && (f.fill || f.grad || f.stops.length) ? `blurred orb: ${f.blurTok} on a filled ${f.pos} element`
        : twGlow(ctx, f);
    if (g29) at(29, 'WARN', `${g29} on ${where}`, 'Solid or grained surface; elevation by lightness, shadows with offset and blur');
    if (f.colours.length || f.font) {
      const what = [f.colours.length ? `colour literal ${f.colours[0].tok}` : null, f.font ? `font-family literal ${f.font}` : null].filter(Boolean).join(' and ');
      at(48, f.font || f.colours.some((c) => !c.oklch) ? 'FAIL' : 'WARN', `${what} in a class on ${where}`, 'Lift the value into the token block (@theme or :root) and use its utility name');
    }
    if ((f.hScale || f.hRotate) && /^(?:img|picture|image)$/i.test(it.name)) at(11, 'WARN', `${f.hScale || f.hRotate} on ${where}: the image moves on hover`, 'Imagery sits still; give the container the feedback');
    const t67 = tw67(it, tw);
    if (t67 && !had('67', doc, it.line)) {
      const text = it.virtual ? '' : twText(it);
      at(67, 'FAIL', `${text ? `"${trunc(text, 24)}" ` : ''}${t67.what}${t67.size != null ? ` at ${t67.size}px` : ''}${t67.em != null ? ` tracked ${t67.em}em` : ''} on ${where}`, 'Sentence case in the body face, a step smaller, untracked: drop uppercase and the tracking-* class');
    }
    const e54 = tw54(it);
    if (e54 && !had('54', doc, it.line)) {
      at(54, 'FAIL', `eyebrow ${e54.text ? `"${trunc(e54.text, 24)}" ` : ''}before <${e54.next}> (${e54.signal} at ${it.frame.size}px)`, 'Cut it; open the section another way (craft.md, Opening a section)');
    }
    if (!monoOk && f.mono && !it.virtual && !it.frame.code && !/^(?:code|pre|kbd|samp|time|var)$/.test(it.name) && it.frame.size != null && it.frame.size <= 14) {
      const text = twText(it);
      if (/[A-Za-z]/.test(text) && !twDataText(text)) at(64, 'FAIL', `font-mono on "${trunc(text, 24)}" at ${it.frame.size}px (${where})`, 'Labels in the body face at a smaller size and normal case; font-mono only for code and figures');
    }
  }
  for (const [doc, list] of byDoc) {
    const pal = new Map();
    let palAt = null;
    for (const it of list) for (const p of it.info.pal) if (!pal.has(p)) { pal.set(p, it); if (pal.size === 5) palAt = it; }
    if (palAt) report(74, 'WARN', doc.file, palAt.line, `default palette instead of theme tokens: ${pal.size} distinct palette classes (${[...pal.keys()].slice(0, 4).join(' ')})`, 'Extend the Tailwind theme with the UI Craft tokens and use those names');
    const scaled = list.filter((it) => it.info.hScale);
    if (scaled.length >= 3) report(11, 'WARN', doc.file, scaled[2].line, `hover scale on ${scaled.length} elements in this file (${scaled.slice(0, 3).map((it) => it.info.hScale).join(', ')})`, 'One hover signal per element; not every card grows');
    const first = new Set(['section', 'header'].map((n) => doc.tags.findIndex((t) => !t.close && t.name === n)).filter((x) => x >= 0));
    const byIdx = new Map();
    for (const it of list) if (it.idx >= 0) byIdx.set(it.idx, it);
    for (const it of list) {
      if (it.info.vh && !it.virtual && (first.has(it.idx) || it.info.hero)) report('6a', 'FAIL', doc.file, it.line, `hero sized in vh: ${it.info.vh} on ${twWhere(it)}`, 'min-h-dvh or min-h-svh');
      if (it.info.cols3 && it.idx >= 0) {
        const n = twTiles(it, byIdx);
        if (n >= 3) report(3, 'WARN', doc.file, it.line, `icon-tile row: ${n} children of ${twWhere(it)} open on an icon in a rounded filled tile above an h3`, 'Vary column widths or drop the icon tiles');
      }
    }
  }
}
