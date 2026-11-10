// Plix Phase 06 · Slice 3 · builds web.css for the W01–W03 + 404 mock-ups, so W01 stays under its 100 KB budget.
// Nothing is hand-copied: it tree-shakes the design system's own css/tokens.css + css/components.css down to the rules the web pages use
// (the .px-* classes below) and the --plix-* variables those rules and web-s3.css reference (followed through every theme block),
// then appends web-s3.css. Re-run after any token or component change:  node build-web-css.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const DS = path.resolve(here, '../../../../../03_Brand_Identity/shared/design-system/css');
const ALL = ['px-surface', 'px-sl', 'px-focusable', 'px-web', 'px-btn', 'px-tag', 'px-empty', 'px-field', 'px-check', 'px-banner', 'px-spinner'];
// W01 has a 100 KB page budget: its own bundle keeps only what the share page draws, and it uses two font weights (400, 600)
const W01 = ['px-surface', 'px-sl', 'px-focusable', 'px-web', 'px-btn', 'px-tag', 'px-empty'];
let KEEP = ALL;

// ---- a tiny CSS parser: top-level items are { sel, body } or { at, items } ----
function parse(css) {
  css = css.replace(/\/\*[\s\S]*?\*\//g, '');
  const out = []; let i = 0;
  while (i < css.length) {
    const open = css.indexOf('{', i); if (open < 0) break;
    const head = css.slice(i, open).trim();
    let depth = 1, j = open + 1;
    while (depth && j < css.length) { if (css[j] === '{') depth++; else if (css[j] === '}') depth--; j++; }
    const inner = css.slice(open + 1, j - 1);
    if (head.startsWith('@media') || head.startsWith('@supports')) out.push({ at: head, items: parse(inner) });
    else out.push({ sel: head, body: inner.trim() });
    i = j;
  }
  return out;
}
const classHit = (sel) => /^\[data-tag/.test(sel) || KEEP.some((k) => new RegExp(`\\.${k}(?![a-z0-9])|\\.${k}[_-]`).test(sel));
function filterRules(items) {
  const out = [];
  for (const it of items) {
    if (it.at) { const sub = filterRules(it.items); if (sub.length) out.push({ at: it.at, items: sub }); continue; }
    if (it.sel.startsWith('@keyframes')) { out.push(it); continue; }
    const sels = it.sel.split(/,(?![^(]*\))/).map((s) => s.trim()).filter(classHit);
    if (sels.length) out.push({ sel: sels.join(','), body: it.body });
  }
  return out;
}
const emit = (items) => items.map((it) => it.at ? `${it.at}{${emit(it.items)}}` : `${it.sel}{${it.body.replace(/\s+/g, ' ').replace(/\s*([;:{},])\s*/g, '$1')}}`).join('\n');
const varsIn = (s) => new Set([...s.matchAll(/var\((--plix-[a-z0-9-]+)/g)].map((m) => m[1]));

const tokItems = parse(fs.readFileSync(path.join(DS, 'tokens.css'), 'utf8'));
const compSrc = parse(fs.readFileSync(path.join(DS, 'components.css'), 'utf8'));
function build(keep, file, pages, weights) {
  KEEP = keep;
const comps = filterRules(compSrc);
let compCss = emit(comps);
// keep only keyframes that a kept rule uses
const usedAnims = new Set([...compCss.matchAll(/animation:\s*([a-z0-9-]+)/g)].map((m) => m[1]));
compCss = emit(comps.filter((it) => !it.sel?.startsWith('@keyframes') || usedAnims.has(it.sel.replace('@keyframes', '').trim())));
const pageCss = fs.readFileSync(path.join(here, 'web-s3.css'), 'utf8');
const htmlVars = pages.map((d) => { try { return fs.readFileSync(path.resolve(here, `../../../${d}/index.html`), 'utf8'); } catch { return ''; } }).join('\n');

// tokens: every block, declarations kept only when needed (transitive through var() inside token values)
const decls = (body) => body.split(';').map((d) => d.trim()).filter(Boolean).map((d) => { const k = d.indexOf(':'); return [d.slice(0, k).trim(), d.slice(k + 1).trim()]; });
const allDefs = new Map();
const walk = (items) => items.forEach((it) => it.at ? walk(it.items) : it.body && decls(it.body).forEach(([k, val]) => { if (k.startsWith('--')) allDefs.set(k, (allDefs.get(k) || '') + ' ' + val); }));
walk(tokItems);
const need = new Set([...varsIn(compCss), ...varsIn(pageCss), ...varsIn(htmlVars), '--plix-font-sans']);
for (let changed = true; changed;) { changed = false; for (const v of [...need]) for (const w of varsIn(allDefs.get(v) || '')) if (!need.has(w)) { need.add(w); changed = true; } }
const tokenBlock = (items) => items.map((it) => {
  if (it.at) { const inner = tokenBlock(it.items); return inner ? `${it.at}{${inner}}` : ''; }
  if (!it.body || /^\.plix-(?!num)/.test(it.sel)) return '';
  const keep = decls(it.body).filter(([k]) => !k.startsWith('--') || need.has(k));
  return keep.length ? `${it.sel}{${keep.map(([k, val]) => `${k}:${val}`).join(';')}}` : '';
}).filter(Boolean).join('\n');
const tokCss = tokenBlock(tokItems.filter((it) => it.at ? /prefers-color-scheme|prefers-reduced-motion/.test(it.at) : /^(:root|\[data-theme)/.test(it.sel)));

// DS v0.2.5: the app face is Inter (rsms/inter 4.1, OFL 1.1). Static text-cut subsets per weight, split so the default page stays
// under budget: "core" (Basic Latin, Latin-1, Ext-A, marks, punctuation, ₦) always; "ext" (Ext-B, IPA ɓ ɗ, Latin Ext Additional
// ẹ ọ ṣ ị ụ ṅ, marks) only when a name uses it. Both carry U+0300-036F so a letter and its tone mark shape in one face.
const CORE = 'U+0000-017F,U+0300-036F,U+2000-206F,U+20A6,U+20AC,U+2122,U+2190-2193,U+2212,U+25CC';
const EXT = 'U+0180-02FF,U+0300-036F,U+1E00-1EFF,U+25CC';
const fonts = weights.flatMap(([w, n]) => [['core', CORE], ['ext', EXT]].map(([part, range]) => `@font-face{font-family:"Inter";font-style:normal;font-weight:${w};font-display:swap;src:url("fonts/Inter-${n}-${part}.woff2") format("woff2");unicode-range:${range}}`)).join('\n');
const out = `/* plix-lint: generated · GENERATED by build-web-css.mjs from the design system's tokens.css + components.css (tree-shaken) + web-s3.css. Do not edit by hand.\n   Inter 4.1 (rsms/inter, OFL 1.1, fonts/OFL-Inter.txt), Latin core + extended subsets in fonts/. */\n${fonts}\n${tokCss}\n${compCss}\n${pageCss.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\s+/g, ' ').replace(/\s*([{};,])\s*/g, '$1')}\n`;
fs.writeFileSync(path.join(here, file), out);
console.log(`${file} ${out.length} bytes · ${need.size} variables · ${comps.length} rules`);
}
build(ALL, 'web.css', ['W02-takedown', 'W03-account-deletion', 'W-404'], [[400, 'Regular'], [600, 'SemiBold'], [700, 'Bold']]);
build(W01, 'web-w01.css', ['W01-share-preview'], [[400, 'Regular'], [600, 'SemiBold'], [700, 'Bold']]); // the default share page uses 400 + 600 only, so only those two load
