import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync, realpathSync, existsSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, extname, dirname, basename, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { stripComments, getAttr, hasAttr, plainText, innerOf, parseColor, srgbToOklch, isTokenRule, resolveVars, famKey, firstFamily, pxOf } from './sloplint-parse.mjs';
import { rel, trunc, report } from './sloplint-gates.mjs';
import { maskedProse, baseSelector } from './sloplint-checks-c.mjs';
import { twGroup } from './sloplint-checks-d.mjs';
import { library } from './sloplint-checks-e.mjs';

function selectorIsInteractive(sel) {
  return /(^|[\s,>+~(])(a|button|input|select|textarea|summary)\b|\.(btn|button|cta|link|tab|chip|control)/i.test(sel);
}
export const HEADING_SEL = /(^|[\s,>+~(])h[1-6]\b|__title|__display|__headline|hero__(title|display|headline|h\d)|wordmark|masthead|display/i;
export const GENERIC_FAMILIES = new Set(['serif', 'sans-serif', 'monospace', 'cursive', 'fantasy', 'system-ui', 'ui-monospace', 'ui-serif', 'ui-sans-serif', 'ui-rounded', 'math', 'emoji', 'fangsong', 'inherit', 'initial', 'unset']);

export function mergedDeclsBySelector(ctx) {
  if (ctx._merged) return ctx._merged;
  const map = new Map();
  for (const r of ctx.rules) {
    if (r.keyframes || r.selector === '@font-face') continue;
    const key = r.selector + '@@' + (r.media || '');
    if (!map.has(key)) map.set(key, { selector: r.selector, media: r.media, decls: [], file: r.file, line: r.line });
    map.get(key).decls.push(...r.decls);
  }
  ctx._merged = [...map.values()];
  return ctx._merged;
}

function styleIndex(ctx) {
  if (ctx._styleIdx) return ctx._styleIdx;
  const entries = [];
  for (const r of ctx.rules) {
    if (r.keyframes || r.selector === '@font-face') continue;
    if (r.media && /max-width/i.test(r.media)) continue;
    for (const part of r.selector.split(',')) {
      const compound = part.trim().split(/[\s>+~]+/).filter(Boolean).pop();
      if (!compound) continue;
      const cleaned = compound.replace(/::?[a-z-]+(\([^)]*\))?/gi, '').replace(/\[[^\]]*\]/g, '');
      const classes = (cleaned.match(/\.[a-zA-Z_][\w-]*/g) || []).map((c) => c.slice(1));
      const tagM = /^([a-zA-Z][\w-]*)/.exec(cleaned);
      const tag = tagM ? tagM[1].toLowerCase() : null;
      if (!classes.length && !tag) continue;
      entries.push({ classes, tag, decls: r.decls, state: /:(hover|active|focus|focus-visible|focus-within|disabled|checked|visited|target)\b|::?(before|after|marker|placeholder|selection|backdrop)\b/i.test(compound) });
    }
  }
  ctx._styleIdx = entries;
  return entries;
}

export function styleFor(ctx, classAttr, tagName, restingOnly = false) {
  const have = new Set(String(classAttr || '').split(/\s+/).filter(Boolean));
  const decls = [];
  for (const e of styleIndex(ctx)) {
    if (restingOnly && e.state) continue;
    if (e.tag && e.tag !== tagName) continue;
    if (!e.classes.every((c) => have.has(c))) continue;
    decls.push(...e.decls);
  }
  return decls;
}

export function declValue(ctx, decls, prop) {
  let v = null;
  for (const d of decls) if (d.prop === prop) v = d.value;
  return v == null ? null : resolveVars(v, ctx.tokens);
}

export function fontPxOf(ctx, decls) {
  const v = declValue(ctx, decls, 'font-size');
  if (!v) return null;
  const clamped = /clamp\(\s*([^,]+),/.exec(v);
  return pxOf(clamped ? clamped[1].trim() : v);
}

export function trackingEmOf(ctx, decls, fontPx) {
  const v = declValue(ctx, decls, 'letter-spacing');
  if (!v) return null;
  const m = /^(-?\d*\.?\d+)em$/.exec(v.trim());
  if (m) return parseFloat(m[1]);
  const px = pxOf(v);
  if (px == null || !fontPx) return null;
  return px / fontPx;
}

export function check1(ctx) {
  const banned = new Set(['inter', 'roboto', 'open sans', 'poppins', 'lato', 'system-ui', '-apple-system', 'arial', 'helvetica', 'helvetica neue', 'segoe ui']);
  const seen = new Set();
  const flag = (fam, file, line, where) => {
    if ([...banned].some((b) => famKey(b) === famKey(fam)) && !seen.has(fam + where)) {
      seen.add(fam + where);
      report(1, 'FAIL', file, line, `display font "${fam}" (${where})`, 'Pick a display face from the typography catalog');
    }
  };
  for (const [prop, val] of Object.entries(ctx.tokens)) {
    if (/^--font-(display|heading|title|hero)/.test(prop)) {
      const tr = ctx.rules.find((r) => isTokenRule(r) && r.decls.some((d) => d.prop === prop));
      flag(firstFamily(resolveVars(val, ctx.tokens)), tr ? tr.file : ctx.rules[0]?.file || '?', tr ? tr.decls.find((d) => d.prop === prop)?.line : 1, prop);
    }
  }
  for (const r of ctx.rules) {
    if (isTokenRule(r) || !HEADING_SEL.test(r.selector)) continue;
    for (const d of r.decls) {
      if (d.prop === 'font-family') flag(firstFamily(resolveVars(d.value, ctx.tokens)), r.file, d.line, r.selector);
    }
  }
}

const hueIn = (h, lo, hi) => (lo <= hi ? h >= lo && h <= hi : h >= lo || h <= hi);
export function gradientHues(value, ctx) {
  const resolved = resolveVars(value, ctx.tokens);
  const stops = [];
  const colRe = /#[0-9a-fA-F]{3,8}\b|oklch\([^)]*\)|rgba?\([^)]*\)|hsla?\([^)]*\)/g;
  let cm;
  while ((cm = colRe.exec(resolved))) {
    const c = parseColor(cm[0]);
    if (c && c.alpha > 0.05) {
      const ok = c.okl || srgbToOklch(c);
      if (ok.C > 0.04) stops.push(ok.H);
    }
  }
  return stops;
}
function paperIsDark(ctx) {
  const p = parseColor(resolveVars(ctx.tokens['--color-paper'] || '', ctx.tokens));
  return !!p && (p.okl || srgbToOklch(p)).L < 0.4;
}
export function bannedGradient(stops, ctx) {
  const purple = stops.some((h) => hueIn(h, 265, 330));
  const blue = stops.some((h) => hueIn(h, 200, 264));
  const pink = stops.some((h) => hueIn(h, 331, 25));
  const cyan = stops.some((h) => hueIn(h, 170, 230));
  if (purple && blue) return 'purple-to-blue';
  if (purple && pink) return 'purple-to-pink';
  if (cyan && paperIsDark(ctx)) return 'cyan-on-dark';
  return null;
}
export function gradientTextRules(ctx) {
  const out = [];
  for (const r of mergedDeclsBySelector(ctx)) {
    const clip = r.decls.find((d) => /background-clip/.test(d.prop) && /\btext\b/i.test(d.value));
    if (!clip) continue;
    const grad = r.decls.find((d) => /^background(-image)?$/.test(d.prop) && /gradient\(/i.test(d.value));
    const transparent = r.decls.find((d) => (d.prop === 'color' || d.prop === '-webkit-text-fill-color') && /transparent/i.test(d.value));
    if (grad || transparent) out.push({ r, clip, grad });
  }
  return out;
}
function withoutPatterns(value) {
  let out = '', i = 0;
  const re = /repeating-(?:linear|radial|conic)-gradient\(/gi;
  let m;
  while ((m = re.exec(value))) {
    out += value.slice(i, m.index);
    let depth = 1, k = m.index + m[0].length;
    while (k < value.length && depth > 0) { if (value[k] === '(') depth++; else if (value[k] === ')') depth--; k++; }
    i = k; re.lastIndex = k;
  }
  return out + value.slice(i);
}

export function check2(ctx) {
  const textRules = new Set();
  for (const { r, clip, grad } of gradientTextRules(ctx)) {
    textRules.add(r.selector);
    const banned = grad ? bannedGradient(gradientHues(grad.value, ctx), ctx) : null;
    if (banned) report('2a', 'FAIL', r.file, clip.line, `${banned} gradient text on ${r.selector}`, 'One anchor hue, solid ink');
    else report('2b', 'FAIL', r.file, clip.line, `gradient text on ${r.selector}`, 'Solid ink; weight or a display face. Guard: a single-hue ramp from two tokens with 40 and 41 passing');
  }
  for (const r of ctx.rules) {
    if (textRules.has(r.selector)) continue;
    for (const d of r.decls) {
      if (!/gradient\(/i.test(d.value)) continue;
      const washes = withoutPatterns(d.value);
      if (!/gradient\(/i.test(washes)) continue;
      const banned = bannedGradient(gradientHues(washes, ctx), ctx);
      if (banned) report('2a', 'FAIL', r.file, d.line, `${banned} gradient on ${r.selector}`, 'One anchor hue; drop the gradient');
    }
  }
}

export function check3(ctx) {
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (d.prop !== 'grid-template-columns') continue;
      const v = resolveVars(d.value, ctx.tokens).trim();
      if (/^repeat\(\s*3\s*,\s*(minmax\(\s*0(px)?\s*,\s*1fr\s*\)|1fr)\s*\)$/.test(v)
        || /^(1fr|minmax\(\s*0(px)?\s*,\s*1fr\s*\))(\s+(1fr|minmax\(\s*0(px)?\s*,\s*1fr\s*\))){2}$/.test(v)) {

        const classes = (r.selector.match(/\.[a-zA-Z][\w-]*/g) || []).map((c) => c.slice(1));
        let iconTiles = !ctx.docs.length && !classes.length;
        for (const doc of ctx.docs) {
          for (let i = 0; i < doc.tags.length; i++) {
            const t = doc.tags[i];
            if (t.close || t.selfClosing) continue;
            const cls = getAttr(t.attrs, 'class') || '';
            if (!classes.some((c) => cls.split(/\s+/).includes(c))) continue;
            const inner = innerOf(doc, i);
            if (inner && (/class\s*=\s*["'][^"']*icon/i.test(inner.inner) || /<svg\b/i.test(inner.inner)) && /<h[2-6]\b/i.test(inner.inner)) {
              iconTiles = true;
            }
          }
        }
        if (iconTiles) {
          report(3, 'WARN', r.file, d.line, `3 equal icon-tile columns on ${r.selector}`, 'Vary column widths or drop the icon tiles');
        }
      }
    }
  }
}

export function check4(ctx) {

  const cardWord = /(^|-)card(--[\w-]+)?$/i;
  const containerish = /(grid|list|rail|row|wrap|deck|group|stack|container|section|scroller|track)/i;
  for (const doc of ctx.docs) {
    const stack = [];
    for (const t of doc.tags) {
      if (t.close) {
        for (let i = stack.length - 1; i >= 0; i--) {
          if (stack[i].name === t.name) { stack.splice(i); break; }
        }
        continue;
      }
      if (t.selfClosing) continue;
      const cls = getAttr(t.attrs, 'class') || '';
      const isCard = cls.split(/\s+/).some((c) => { const base = c.split('--')[0]; return base && cardWord.test(base) && !containerish.test(base); });
      if (isCard && stack.some((s) => s.isCard)) {
        report(4, 'FAIL', doc.file, t.line, `card nested in card: class="${trunc(cls, 40)}"`, 'Keep one containment layer');
      }
      stack.push({ name: t.name, isCard });
    }
  }
}

export function check3Stripe(ctx) {
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (!/^border-(left|right|inline-start|inline-end)$/.test(d.prop)) continue;
      const m = /(\d+(?:\.\d+)?)px/.exec(d.value);
      if (m && parseFloat(m[1]) >= 3 && !/transparent|none/i.test(d.value)) {
        report(3, 'WARN', r.file, d.line, `side stripe ${d.prop}: ${trunc(d.value, 32)} on ${r.selector}`, 'Hairline all round, none, or an accent square');
      }
    }
  }
}

function heroClasses(ctx) {
  const out = new Set();
  for (const doc of ctx.docs) {
    const h1 = doc.tags.findIndex((t) => !t.close && t.name === 'h1');
    if (h1 < 0) continue;
    for (let i = h1 - 1; i >= 0; i--) {
      const t = doc.tags[i];
      if (t.close || !/^(section|header)$/.test(t.name)) continue;
      for (const c of (getAttr(t.attrs, 'class') || '').split(/\s+/)) if (c) out.add(c);
      break;
    }
  }
  return out;
}
export function check6a(ctx) {
  const heroCls = heroClasses(ctx);
  const isHero = (sel) => /hero/i.test(sel) || [...heroCls].some((c) => sel.includes('.' + c));
  const seen = new Set();
  for (const r of ctx.rules) {
    if (r.keyframes || isTokenRule(r) || !isHero(r.selector)) continue;
    for (const d of r.decls) {
      if (!/^(min-)?height$/.test(d.prop)) continue;
      const v = resolveVars(d.value, ctx.tokens);
      if (!/\d\s*vh\b/i.test(v) || seen.has(r.selector)) continue;
      seen.add(r.selector);
      report('6a', 'FAIL', r.file, d.line, `hero sized in vh: ${d.prop}: ${trunc(v, 24)} on ${r.selector}`, 'dvh or svh');
    }
  }
}

export function check7(ctx) {
  const props = /^(color|background|background-color|border-color|outline-color)$|^--color-/;
  for (const r of ctx.rules) {
    if (r.selector === '@font-face') continue;
    for (const d of r.decls) {
      if (!props.test(d.prop)) continue;
      const resolved = resolveVars(d.value, ctx.tokens).trim();
      const c = parseColor(resolved);
      if (!c || c.alpha < 1) continue;
      const isWhite = c.r > 0.999 && c.g > 0.999 && c.b > 0.999;
      const isBlack = c.r < 0.001 && c.g < 0.001 && c.b < 0.001;
      if (isWhite && ctx.genre === 'modern-minimal') continue;
      if (isWhite || isBlack) {

        const viaToken = d.prop.startsWith('--') || /var\(/.test(d.value);
        report(viaToken ? '7b' : '7a', 'FAIL', r.file, d.line, `pure ${isBlack ? '#000' : '#fff'}: ${d.prop}: ${trunc(d.value, 28)} (${r.selector})`, 'Tint the base toward the anchor hue');
      }
    }
  }
}

export function check10(ctx) {
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (d.prop === 'transition' && /(^|,)\s*all[\s,]|^all$|^all\s/.test(d.value.trim())) {
        report('10a', 'FAIL', r.file, d.line, `transition: all on ${r.selector}`, 'List the transitioned properties explicitly');
      }
      if (d.prop === 'transition-property' && /\ball\b/.test(d.value)) {
        report('10a', 'FAIL', r.file, d.line, `transition-property: all on ${r.selector}`, 'List the transitioned properties explicitly');
      }
    }
  }
}

export function check11(ctx) {
  const byScale = new Map();
  for (const r of ctx.rules) {
    if (!/:hover/.test(r.selector)) continue;
    for (const d of r.decls) {
      if (d.prop !== 'transform') continue;
      const m = /scale\(\s*([\d.]+)\s*\)/.exec(d.value);
      if (m && parseFloat(m[1]) !== 1) {
        const k = m[1];
        if (!byScale.has(k)) byScale.set(k, []);
        byScale.get(k).push({ sel: r.selector, file: r.file, line: d.line });
      }
    }
  }
  for (const [k, list] of byScale) {
    const distinct = new Set(list.map((x) => x.sel));
    if (distinct.size >= 2) {
      report(11, 'WARN', list[0].file, list[0].line, `hover scale(${k}) on ${distinct.size} selectors`, 'One hover signal per element');
    }
  }
  for (const r of ctx.rules) {
    if (!/:hover/.test(r.selector) || !/(^|[\s>+~,])(img|picture|figure|video)\b|__(img|image|photo|thumb|cover)\b|\.(img|image|photo|thumb|cover)\b/i.test(r.selector)) continue;
    const t = r.decls.find((d) => d.prop === 'transform' && /scale|rotate/.test(d.value));
    if (t) report(11, 'WARN', r.file, t.line, `image transforms on hover (${r.selector})`, 'Imagery sits still; give the container the feedback');
  }
}

export function check12(ctx) {
  const uiSel = /:hover|:active|:focus|\b(btn|button|modal|dialog|tooltip|dropdown|menu|popover|toast|tab|input|select|switch|toggle|accordion)\b/i;
  const playful = ctx.genre === 'playful' || /genre:\s*playful/.test(ctx.stampText || '');
  const declared = playful && /--ease-spring/.test(Object.keys(ctx.tokens).join(' '));
  const springHome = (r) => /primary|cta|press|character|mascot|hero__btn|btn--solid|btn--main/i.test(r.selector);
  const springSels = new Set();
  for (const r of ctx.rules) {
    if (!uiSel.test(r.selector)) continue;
    for (const d of r.decls) {
      if (!/transition|animation/.test(d.prop)) continue;
      if (declared && /var\(--ease-spring\)/.test(d.value) && springHome(r) && (springSels.add(baseSelector(r.selector).split(':')[0]), springSels.size <= 2)) continue;
      const re = /cubic-bezier\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*,\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)/g;
      let m;
      while ((m = re.exec(resolveVars(d.value, ctx.tokens)))) {
        const y1 = parseFloat(m[2]), y2 = parseFloat(m[4]);
        if (y1 > 1.05 || y2 > 1.05 || y1 < -0.05 || y2 < -0.05) {
          report(12, 'FAIL', r.file, d.line, `overshoot easing ${m[0]} on ${r.selector}`, 'Use exponential ease-out on UI state changes');
        }
      }
    }
  }
}

export function check10Motion(ctx) {
  const hardRe = /(?<![\w-])(width|height|top|left|right|bottom|inset(?:-[a-z-]+)?|flex-basis|grid-template-columns)(?![\w-])/;
  const softRe = /(?<![\w-])(margin(?:-[a-z]+)?|padding(?:-[a-z]+)?)(?![\w-])/;
  const a11ySel = /skip|sr-only|visually-hidden/i;
  for (const r of ctx.rules) {
    if (a11ySel.test(r.selector)) continue;
    if (r.keyframes) {
      for (const d of r.decls) {
        if (/^(min|max)-/.test(d.prop)) continue;
        if (hardRe.test(d.prop)) {
          report('10a', 'FAIL', r.file, d.line, `@keyframes ${r.keyframes} animates ${d.prop}`, 'Animate transform or opacity instead');
        } else if (softRe.test(d.prop)) {
          report('10b', 'WARN', r.file, d.line, `@keyframes ${r.keyframes} animates ${d.prop}`, 'Animate transform or opacity instead');
        }
      }
      continue;
    }
    for (const d of r.decls) {
      if (d.prop === 'transition' || d.prop === 'transition-property') {
        const hard = hardRe.exec(d.value);
        const soft = softRe.exec(d.value);
        if (hard) {
          report('10a', 'FAIL', r.file, d.line, `transitioning ${hard[1]} on ${r.selector}`, 'Animate transform or opacity instead');
        } else if (soft) {
          report('10b', 'WARN', r.file, d.line, `transitioning ${soft[1]} on ${r.selector}`, 'Animate transform or opacity instead');
        }
      }
    }
  }
}

export function check15(ctx) {
  for (const r of ctx.rules) {
    if (!/:focus(-visible|-within)?\b/.test(r.selector)) continue;
    const withinOnly = !/:focus(-visible)?(?![\w-])/.test(r.selector);
    for (const d of r.decls) {
      if (d.prop === 'transition' && (withinOnly ? /outline|box-shadow|\ball\b/ : /outline|box-shadow|opacity|\ball\b/).test(d.value)) {
        report(15, 'FAIL', r.file, d.line, `focus ring transition on ${r.selector}`, 'Remove the transition; rings appear instantly');
      }
    }
  }
}

export function check17(ctx) {
  const tips = ctx.rules.filter((r) => /tooltip|tip\b/i.test(r.selector));
  const delayed = (r) => r.decls.find((d) => /^transition(-delay)?$/.test(d.prop) && /(\d{3,})ms|([1-9][\d.]*)s\b/.test(d.value));
  const hover = tips.filter((r) => /:hover/.test(r.selector)).map(delayed).find(Boolean);
  const focus = tips.filter((r) => /:focus/.test(r.selector)).map(delayed).find(Boolean);
  if (hover && focus) {
    report(17, 'WARN', tips[0].file, focus.line, 'tooltip focus delay matches hover delay', 'Hover delay 800-1000ms; focus delay 0');
  }
}

export function check18(ctx) {
  const autoish = /carousel|marquee|ticker|rotate|slider|scroll|auto/i;
  const paused = ctx.rules.some((r) => /:hover|:focus|\[data-loop\]/.test(r.selector) && r.decls.some((d) => d.prop === 'animation-play-state' && /paused/.test(d.value)));
  for (const r of ctx.rules) {
    if (r.keyframes || !autoish.test(r.selector)) continue;
    for (const d of r.decls) {
      if (/^animation(-iteration-count)?$/.test(d.prop) && /\binfinite\b/.test(d.value) && !paused) {
        report(18, 'WARN', r.file, d.line, `infinite animation on ${r.selector} with no pause state`, 'Pause on hover and focus');
      }
    }
  }
}

export function check19(ctx) {
  for (const doc of ctx.docs) {
    const t = maskedProse(doc);
    const patterns = [
      [/\b(jane doe|john smith|john doe|example user)\b/i, 'placeholder name'],
      [/\bAcme\b/, 'startup cliche name'],
      [/\bNexus\b/, 'startup cliche name'],
    ];
    const title = (/<title\b[^>]*>([^<]*)<\/title>/i.exec(doc.src) || [])[1] || '';
    for (const [re, label] of patterns) {
      const m = re.exec(t);
      if (!m) continue;
      if (label === 'startup cliche name' && (re.test(title) || (t.match(new RegExp(re.source, 'g')) || []).length >= 3)) continue;
      report(19, 'FAIL', doc.file, doc.lineOf(m.index), `${label}: "${m[0]}"`, 'Use plausible audience-fitting names');
    }
  }
}

export function check20(ctx) {
  if (ctx.tokensOnly) return;
  const stamped = (src) => {
    const lines = src.split('\n').map((l) => l.trim()).filter(Boolean);
    let i = 0;
    while (i < lines.length && /^@charset\b/i.test(lines[i])) i++;
    return i < lines.length && /^\/\*\s*UI Craft/.test(lines[i]);
  };
  let ok = false;
  const cssSources = [];
  for (const f of ctx.cssFiles) cssSources.push(f.raw);
  for (const doc of ctx.docs) for (const s of doc.styles) cssSources.push(s.css);
  for (const s of cssSources) if (stamped(s)) { ok = true; break; }
  const pageCss = ctx.cssFiles.length || ctx.docs.some((d) => d.kind === 'html' && d.styles.length);
  if (!ok && cssSources.length && pageCss) {
    const where = ctx.cssFiles[0]?.file || ctx.docs[0]?.file;
    report(20, 'FAIL', where, 1, 'no UI Craft stamp on the first non-empty line of any CSS', 'The stamp comment is line 1 of the CSS; only @charset may precede it');
  }
}

export function check22(ctx) {
  if (ctx.genre === 'modern-minimal') return;
  const MASK_PROPS = /(^|-)mask(-image|-composite|-mode)?$|^filter$|^backdrop-filter$/;
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (MASK_PROPS.test(d.prop)) continue;
      const re = /oklch\(\s*([\d.]+%?)\s+([\d.]+)\s+[\d.]+(?:deg)?\s*(?:\/\s*([\d.]+%?))?\s*\)/g;
      let m;
      while ((m = re.exec(d.value))) {
        const chroma = parseFloat(m[2]);
        const alpha = m[3] ? (m[3].endsWith('%') ? parseFloat(m[3]) / 100 : parseFloat(m[3])) : 1;
        if (chroma === 0 && alpha >= 1) {
          report(22, 'FAIL', r.file, d.line, `zero-chroma ${m[0]} (${d.prop} on ${r.selector})`, 'Give neutrals at least 0.005 chroma');
        }
      }
    }
  }
}

export function check23(ctx) {
  if (ctx.posture === 'drenched') return;
  const ACC = /var\(\s*--color-accent(?:-2)?\s*[,)]/;
  const SURFACE = /(^|[\s,>~+])(body|html|main|section|header|footer|aside)(\b|$)|\bhero\b|__hero|banner|\bstrip\b|\bband\b/i;
  const big = (r) => r.decls.some((d) =>
    (/^(min-)?height$/.test(d.prop) && (parseFloat((/([\d.]+)\s*(vh|dvh|svh)/.exec(d.value) || [])[1] || 0) >= 40 || (pxOf(d.value) ?? 0) >= 320)) ||
    (d.prop === 'inset' && /^0(px)?(\s|$)/.test(d.value.trim())));
  for (const r of ctx.rules) {
    if (isTokenRule(r) || r.keyframes) continue;
    for (const d of r.decls) {
      if (!/^background(-color|-image)?$/.test(d.prop) || !ACC.test(d.value)) continue;
      if (/\/\s*0?\.[0-2]\d*/.test(d.value)) continue;
      if (ctx.genre === 'atmospheric' && /radial-gradient/i.test(d.value)) continue;
      if (SURFACE.test(r.selector) || big(r)) {
        report(23, 'WARN', r.file, d.line,
          `accent background on viewport-scale rule "${trunc(r.selector, 44)}"`,
          'Accent stays <= 5% of a viewport; large fills belong to paper/field tokens or a declared posture in the stamp');
      }
    }
    const col = r.decls.find((d) => d.prop === 'color' && ACC.test(d.value));
    const fsDecl = r.decls.find((d) => d.prop === 'font-size');
    if (col && fsDecl) {
      const rv = resolveVars(fsDecl.value, ctx.tokens);
      const clampMax = /,\s*([^,()]+)\)\s*$/.exec(rv);
      const maxPx = pxOf(rv) ?? (clampMax ? pxOf(clampMax[1].trim()) : null);
      if ((maxPx != null && maxPx >= 48) || /--text-display\b/.test(fsDecl.value)) {
        report(23, 'WARN', r.file, col.line,
          `display-size text set in accent on "${trunc(r.selector, 44)}"`,
          'Accent marks emphasis; set display type in ink and keep accent for small signals');
      }
    }
  }
}

export function check24(ctx) {
  const props = /^(padding|margin|gap|row-gap|column-gap)(-[a-z]+)?$/;
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (!props.test(d.prop)) continue;
      const re = /(-?\d+(?:\.\d+)?)px/g;
      let m;
      while ((m = re.exec(d.value))) {
        const v = Math.abs(parseFloat(m[1]));
        if (v > 2 && (v % 4 !== 0 || !Number.isInteger(v))) {
          report('24b', 'FAIL', r.file, d.line, `${d.prop}: ${trunc(d.value, 28)} (off the 4px scale) on ${r.selector}`, 'Use the 4px spacing scale');
        }
      }
    }
  }
}

export function check24a(ctx) {
  const spaceVals = new Map();
  for (const [k, v] of Object.entries(ctx.tokens)) {
    if (!/^--space-/.test(k)) continue;
    const px = pxOf(resolveVars(v, ctx.tokens));
    if (px != null && px > 0) spaceVals.set(px, k);
  }
  if (!spaceVals.size) return;
  const props = /^(padding|margin|gap|row-gap|column-gap)(-[a-z]+)?$/;
  const counts = new Map();
  for (const r of ctx.rules) {
    if (r.keyframes || isTokenRule(r)) continue;
    for (const d of r.decls) {
      if (!props.test(d.prop)) continue;
      const raw = d.value.replace(/var\([^)]*\)/g, ' ');
      for (const m of raw.matchAll(/(?<![\w.-])(-?\d+(?:\.\d+)?)(px|rem)\b/g)) {
        const px = Math.abs(pxOf(m[1] + m[2]) ?? 0);
        if (!px || !spaceVals.has(px)) continue;
        const n = (counts.get(r.file) || 0) + 1;
        counts.set(r.file, n);
        if (n <= 8) report('24a', 'FAIL', r.file, d.line, `${d.prop}: ${trunc(d.value, 28)} on ${trunc(r.selector, 32)} where ${spaceVals.get(px)} exists`, `Use var(${spaceVals.get(px)})`);
        break;
      }
    }
  }
  for (const [file, n] of counts) if (n > 8) report('24a', 'FAIL', file, 1, `+${n - 8} more raw spacing lengths with a matching --space-* token in this file`, 'Use the tokens');
}

function shortProse(ctx, sel) {
  const cls = [...sel.matchAll(/\.([\w-]+)/g)].map((m) => m[1]).pop();
  if (!cls) return false;
  const texts = [];
  for (const doc of ctx.docs) for (const m of doc.src.matchAll(new RegExp(`<(\\w+)[^>]*class="[^"]*\\b${cls}\\b[^"]*"[^>]*>([\\s\\S]*?)</\\1>`, 'g'))) {
    for (const p of (/^p$/i.test(m[1]) ? [m[2]] : m[2].match(/<p\b[^>]*>[\s\S]*?<\/p>/g) || [])) texts.push(p.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim());
  }
  return texts.length > 0 && texts.every((t) => t.length <= 200 && (t.match(/[.!?](?:\s|$)/g) || []).length <= 2);
}

export function check25(ctx) {
  const proseish = /(^|[\s,>+~(])p\b|lede|prose|copy|__body|__text|__desc|paragraph/i;
  for (const r of ctx.rules) {
    if (!proseish.test(r.selector) || HEADING_SEL.test(r.selector)) continue;
    for (const d of r.decls) {
      if (d.prop !== 'max-width') continue;
      const m = /^([\d.]+)ch$/.exec(resolveVars(d.value, ctx.tokens).trim());
      if (m) {
        const ch = parseFloat(m[1]);
        const floor = /lede|hero|caption|figcaption|__line|__sub|subhead|tagline/i.test(r.selector) || shortProse(ctx, r.selector) ? 28 : 45;
        if (ch < floor || ch > 75) {
          report(25, 'WARN', r.file, d.line, `measure ${ch}ch on ${r.selector} (${floor}-75ch range)`, 'Set prose measure between 45 and 75ch; a one-sentence lede or caption from 28ch');
        }
      }
    }
  }
}

export function check26(ctx) {
  const hasInteractive = ctx.docs.some((doc) => /<(a|button|input|select|textarea)\b|role\s*=\s*["']button/i.test(doc.src))
    || ctx.rules.some((r) => selectorIsInteractive(r.selector));
  if (!hasInteractive) return;
  const has = (pseudo) => ctx.rules.some((r) => r.selector.includes(pseudo));
  const tv = twGroup(ctx).variants;
  const shared = ctx.shared || {};
  const once = (key) => !shared.once || (!shared.once.has(key) && !!shared.once.add(key));
  const file = ctx.cssFiles[0]?.file || ctx.docs[0]?.file || '?';
  if (!has(':focus-visible') && !has(':focus') && !shared.focus && ![...tv].some((v) => /^focus(?:-visible|-within)?$/.test(v)) && once('26a')) {
    report('26a', 'FAIL', file, 1, 'no :focus-visible styling anywhere', 'A focus ring at 3:1 or better, instant');
  }
  if (!has(':active') && !shared.active && !tv.has('active') && once('26b:active')) {
    report('26b', 'FAIL', file, 1, 'no :active styling anywhere', 'All eight states; guard: not a form control, no aria-disabled anywhere');
  }
  const hasFormish = ctx.docs.some((doc) => /<(button|input|select|textarea)\b/i.test(doc.src));
  if (hasFormish && !has(':disabled') && !shared.disabled && !tv.has('disabled') && !tv.has('aria-disabled') && !ctx.rules.some((r) => /\[disabled\]|aria-disabled/.test(r.selector)) && once('26b:disabled')) {
    report('26b', 'FAIL', file, 1, 'no :disabled styling anywhere', 'All eight states; guard: not a form control, no aria-disabled anywhere');
  }
}

export function check27(ctx) {
  const tw = twGroup(ctx);
  const moves = (r) => r.decls.some((d) => /^(transform|translate|scale|rotate)$/.test(d.prop) && !/^none\b/.test(d.value.trim()));
  const hasMotion = ctx.rules.some((r) => r.keyframes)
    || ctx.rules.some((r) => r.decls.some((d) => /^transition/.test(d.prop) && /transform/.test(d.value)))
    || (ctx.rules.some((r) => r.decls.some((d) => /^transition/.test(d.prop) && /(^|[\s,])all\b/.test(d.value))) && ctx.rules.some((r) => /:(hover|active|focus)/.test(r.selector) && moves(r)));
  if (!hasMotion && !tw.motion) return;
  const hasPRM = ctx.rules.some((r) => r.media && /prefers-reduced-motion/i.test(r.media))
    || ctx.cssFiles.some((f) => /prefers-reduced-motion/i.test(stripComments(f.raw)))
    || ctx.docs.some((doc) => doc.styles.some((s) => /prefers-reduced-motion/i.test(stripComments(s.css))))
    || tw.variants.has('motion-reduce') || tw.variants.has('motion-safe') || !!ctx.shared?.prm;
  if (!hasPRM && ctx.shared) {
    if (ctx.shared.once.has('27')) return;
    ctx.shared.once.add('27');
  }
  if (!hasPRM && !hasMotion) {
    const m = tw.motion;
    report(27, 'FAIL', m.doc.file, m.line, `motion utilities (${m.info.animate || 'a transition on a transform'}) with no motion-reduce: or motion-safe: variant anywhere`, 'Add motion-reduce: fallbacks, or put the motion behind motion-safe:');
  } else if (!hasPRM) {
    const kf = ctx.rules.find((r) => r.keyframes);
    const file = kf ? kf.file : (ctx.cssFiles[0]?.file || ctx.docs[0]?.file || '?');
    report(27, 'FAIL', file, kf ? kf.line : 1, 'motion present, no prefers-reduced-motion block', 'Add a prefers-reduced-motion fallback');
  }
}

export function check28(ctx) {
  for (const doc of ctx.docs) {
    let firstMedia = true, seenH1 = false, heroPassed = false;
    for (const t of doc.tags) {
      if (t.close) { if (seenH1 && (t.name === 'section' || t.name === 'header')) heroPassed = true; continue; }
      if (t.name === 'h1') seenH1 = true;
      if (t.name === 'video') {
        if (hasAttr(t.attrs, 'autoplay') && !hasAttr(t.attrs, 'muted')) {
          report('28a', 'FAIL', doc.file, t.line, 'autoplay video without muted', 'autoplay muted loop playsinline, with poster');
        }
        if (!getAttr(t.attrs, 'poster')) {
          report('28b', 'FAIL', doc.file, t.line, 'video without poster', 'Add a poster frame; guard: below the fold and not the LCP');
        }
        if ((getAttr(t.attrs, 'loading') || '').toLowerCase() === 'lazy' && firstMedia) {
          report('28a', 'WARN', doc.file, t.line, 'lazy-loaded hero video', 'Never lazy on the LCP video; preload its poster with fetchpriority=high');
        }
        firstMedia = false;
      }
      if (t.name === 'img') {
        if (firstMedia && !heroPassed && (getAttr(t.attrs, 'loading') || '').toLowerCase() === 'lazy') {
          report('28a', 'WARN', doc.file, t.line, 'lazy-loaded first image (likely LCP)', 'fetchpriority=high on the LCP element');
        }
        firstMedia = false;
      }
    }
  }
}

export function check30(ctx) {
  const EMOJI = /(?![©®™‼⁉←-⇿])\p{Extended_Pictographic}/u;
  const GLYPH = /(?![©®™‼⁉←-⇿✓-✖])(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}️)/u;
  for (const doc of ctx.docs) {
    const lines = new Set();
    let n = 0;
    const flag = (line, what) => { if (lines.has(line) || n >= 8) return; lines.add(line); n++; report('30a', 'FAIL', doc.file, line, what, 'One icon library, a custom SVG, or the word alone'); };
    for (let i = 0; i < doc.tags.length; i++) {
      const t = doc.tags[i];
      if (t.close || t.selfClosing) continue;
      const cls = getAttr(t.attrs, 'class') || '';
      const iconish = /icon|card|step|tier|feature|value|prop|badge/i.test(cls);
      const inner = innerOf(doc, i);
      if (!inner) continue;
      const content = inner.inner.replace(/<[^>]*>/g, '').trim();
      if (content && content.length <= 4 && EMOJI.test(content) && (iconish || !/<[a-z]/.test(inner.inner))) {
        lines.add(doc.lineOf(t.end + inner.inner.search(EMOJI)));
        report('30a', 'FAIL', doc.file, t.line, `emoji icon "${content}" in <${t.name} class="${trunc(cls, 28)}">`, 'One icon library or custom SVG');
        continue;
      }
      if (!/^(h[1-6]|button|a|label|th|summary|option|legend|dt)$/.test(t.name) || /<(p|div|ul|ol|table|section)\b/i.test(inner.inner)) continue;
      const text = plainText(inner.inner);
      const at = inner.inner.search(GLYPH);
      if (!text || at < 0) continue;
      const line = doc.lineOf(t.end + at);
      flag(line, `emoji in <${t.name}> "${trunc(text, 32)}"`);
    }
    const raw = doc.raw || doc.src;
    const body = doc.kind === 'html' ? doc.masked : raw;
    const lineAt = (text, pos) => text.slice(0, pos).split('\n').length;
    for (const m of body.matchAll(/>\s*((?:\p{Emoji_Presentation}|\p{Extended_Pictographic}️)[^<>{}\n]{0,40})/gu)) flag(lineAt(body, m.index + m[0].length - m[1].length), `text opens with an emoji: "${trunc(m[1].trim(), 32)}"`);
    for (const m of raw.matchAll(/placeholder\s*=\s*["']([^"']*)["']/g)) if (GLYPH.test(m[1])) flag(lineAt(raw, m.index), `emoji in a placeholder "${trunc(m[1], 28)}"`);
    if (doc.kind !== 'html') for (const m of raw.matchAll(/(["'`])\s*((?:(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}️?)‍?){1,3})\s*\1/gu)) flag(lineAt(raw, m.index), `emoji passed as an icon: ${m[2]}`);
  }
  const libs = new Map([
    ['material', /material-icons|material-symbols/i],
    ['heroicons', /heroicon/i],
    ['lucide', /lucide/i],
    ['phosphor', /phosphor|\bph-(?:bold|fill|light|duotone|[a-z]+-[a-z]+)/i],
    ['font-awesome', /font-?awesome|\bfa-(solid|regular|brands|light)\b/i],
    ['feather', /feather-icons|\bfeather\b/i],
    ['tabler', /tabler-icons/i],
    ['bootstrap-icons', /bootstrap-icons|\bbi-[a-z]/i],
  ]);
  const found = new Set();
  const hay = ctx.docs.map((d) => d.src).join('\n') + ctx.cssFiles.map((f) => f.raw).join('\n');
  for (const [name, re] of libs) if (re.test(hay)) found.add(name);
  if (found.size >= 2) {
    report('30b', 'WARN', ctx.docs[0]?.file || ctx.cssFiles[0]?.file, 1, `icon libraries mixed: ${[...found].join(' + ')}`, 'One icon library per page; guard: the second is a brand mark in at most two slots');
  }
}

export function check33(ctx) {
  const labeledAttrs = (a) => hasAttr(a, 'aria-hidden') || getAttr(a, 'aria-label') != null
    || getAttr(a, 'aria-labelledby') != null
    || ['img', 'presentation', 'none'].includes((getAttr(a, 'role') || '').toLowerCase());
  for (const doc of ctx.docs) {
    const stack = [];
    for (const t of doc.tags) {
      if (t.close) {
        for (let i = stack.length - 1; i >= 0; i--) {
          if (stack[i].name === t.name) { stack.splice(i); break; }
        }
        continue;
      }
      if (t.name === 'svg' || t.name === 'canvas') {
        const ancestorLabeled = stack.some((s) => s.labeled);
        const titled = t.name === 'svg' && !t.selfClosing && /<title\b[^>]*>\s*\S/i.test(innerOf(doc, doc.tags.indexOf(t))?.inner || '');
        if (!labeledAttrs(t.attrs) && !ancestorLabeled && !titled) {
          report(33, 'FAIL', doc.file, t.line, `<${t.name}> without aria-hidden or aria-label`, 'Add aria-hidden or an aria-label');
        }
      }
      if (!t.selfClosing) stack.push({ name: t.name, labeled: labeledAttrs(t.attrs) });
    }
  }
}

export function check34(ctx) {
  const clipped = new Set();
  let hidden = null;
  for (const r of ctx.rules) {
    if (!/(^|[\s,])(html|body)\b/.test(r.selector)) continue;
    const targets = r.selector.split(',').map((p) => (/^\s*(html|body)\s*$/.exec(p) || [])[1]).filter(Boolean);
    for (const d of r.decls) {
      if (d.prop === 'overflow-x' || d.prop === 'overflow') {
        if (/\bclip\b/.test(d.value)) for (const t of targets) clipped.add(t);
        else if (/\bhidden\b/.test(d.value)) hidden = { file: r.file, line: d.line, sel: r.selector };
      }
    }
  }
  const hiddenUtil = [];
  for (const it of twGroup(ctx).items) {
    if (it.idx < 0 || !/^(html|body)$/.test(it.name)) continue;
    if (it.info.oxClip) clipped.add(it.name);
    if (it.info.oxHidden) hiddenUtil.push(it);
  }
  for (const it of hiddenUtil) report(34, 'FAIL', it.doc.file, it.line, `${it.info.oxHidden} on <${it.name}> (breaks sticky)`, 'overflow-x-clip on both html and body, never hidden');
  const shell = (d) => d.kind === 'html' && !d.styles.length && /<script\b[^>]*type\s*=\s*["']module["'][^>]*\bsrc\s*=\s*["'][^"']+\.(?:tsx?|jsx?|mjs|vue|svelte)["']/i.test(d.raw || d.src) && ![...(d.raw || d.src).matchAll(/<link\b[^>]*>/gi)].some((m) => /rel\s*=\s*["']stylesheet/i.test(m[0]) && !/href\s*=\s*["']https?:/i.test(m[0]));
  const pageish = ctx.docs.some((d) => (d.kind === 'html' && !shell(d)) || (d.kind !== 'html' && d.tags.some((t) => !t.close && (t.name === 'html' || t.name === 'body'))));
  const file = ctx.cssFiles[0]?.file || ctx.docs[0]?.file;
  const both = clipped.has('html') && clipped.has('body');
  if (!both && hidden) {
    report(34, 'FAIL', hidden.file, hidden.line, `overflow-x: hidden on ${hidden.sel} (breaks sticky)`, 'Use overflow-x: clip on both html and body, never hidden');
  } else if (!both && file && ctx.docs.length && pageish && !hiddenUtil.length) {
    const where = clipped.size ? `overflow-x: clip on ${[...clipped][0]} only` : 'no overflow-x: clip on html and body';
    report(34, 'FAIL', file, 1, where, 'overflow-x: clip on both html and body');
  }
  for (const r of ctx.rules) {
    for (const d of r.decls) {
      if (/^(width|min-width)$/.test(d.prop) && /(^|[^\w.-])100vw\b/.test(d.value)) {
        report(34, 'FAIL', r.file, d.line, `${d.prop}: ${trunc(d.value, 28)} on ${r.selector} (scrollbar overflow)`, 'width: 100% with container padding');
      }
    }
  }
}
