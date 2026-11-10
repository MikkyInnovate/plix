#!/usr/bin/env node
// Plix design-system lint. Fails (exit 1) when a screen, component or brand asset steps outside tokens.json.
// Usage: node shared/design-system/lint.mjs <file|dir> [...]   (HTML, CSS, SVG, Dart)
// Rules:
//   colour   no hex / rgb() / hsl() / named colours in CSS, style="", or fill/stroke attributes. Use var(--plix-*).
//   font     no font-family other than var(--plix-font-sans) (app, Inter) or var(--plix-font-brand) (Plix Sans, brand moments); no quoted font names in `font:` shorthands.
//   var      every var(--plix-*) must exist in css/tokens.css or css/components.css (or be declared in the file).
//   dart     no Color(0x…), no Colors.* except Colors.transparent, no fontFamily string literals, no HugeIcon stroke other than PlixIcon.stroke.
//   copy     (HTML text) no exclamation marks; none of the banned words in voice-and-tone §5.
// Escape hatch: put `lint-ok: <reason>` in a comment on the same line. Generated files are skipped.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const DS = path.dirname(fileURLToPath(import.meta.url));
const declared = new Set();
for (const f of ['css/tokens.css', 'css/components.css']) {
  for (const m of fs.readFileSync(path.join(DS, f), 'utf8').matchAll(/(--plix-[\w-]+)\s*:/g)) declared.add(m[1]);
}
const SKIP = /(\.g\.dart|tokens\.css|fonts\.css|sheet-data\.js|node_modules|\/_refs\/|\/fonts\/)$|\/node_modules\//;
const EXT = /\.(html?|css|svg|dart)$/i;
const NAMED = 'white|black|red|green|blue|yellow|orange|purple|pink|gray|grey|silver|maroon|navy|teal|olive|lime|aqua|fuchsia|magenta|cyan|brown|gold|violet|indigo';
const BANNED = ['unlock', 'unlocked', 'locked', 'premium', 'upgrade', 'free trial', 'streak', 'streaks', 'daily goal', "don't lose", 'smart', 'magic', 'auto-generated',
  'marketplace', 'buy', 'sell', 'price', 'upload', 'uploads', 'followers', 'likes', 'level up', 'leaked', 'winners', 'losers', 'fell behind', 'oops', 'whoops', 'uh-oh'];

const files = [];
const walk = (p) => {
  const st = fs.statSync(p);
  if (st.isDirectory()) { for (const f of fs.readdirSync(p)) walk(path.join(p, f)); return; }
  // a built bundle opts out with `plix-lint: generated` on its first line (e.g. the tree-shaken web CSS made by build-web-css.mjs)
  if (EXT.test(p) && !SKIP.test(p) && !/plix-lint: generated/.test(fs.readFileSync(p, 'utf8').split('\n', 1)[0])) files.push(p);
};
const args = process.argv.slice(2);
if (!args.length) { console.error('usage: lint.mjs <file|dir> [...]'); process.exit(2); }
args.forEach((a) => walk(path.resolve(a)));

const problems = [];
const add = (file, line, rule, msg) => problems.push({ file: path.relative(process.cwd(), file), line, rule, msg });
const lineOf = (src, idx) => src.slice(0, idx).split('\n').length;
const okLine = (src, idx) => /lint-ok:/.test(src.split('\n')[lineOf(src, idx) - 1] || '');

function lintCss(file, src, offset = 0, whole = src) {
  const local = new Set([...src.matchAll(/(--[\w-]+)\s*:/g)].map((m) => m[1]));
  const clean = src.replace(/\/\*[\s\S]*?\*\//g, (c) => ' '.repeat(c.length));
  for (const m of clean.matchAll(/#[0-9a-fA-F]{3,8}\b/g)) {
    const before = clean.slice(Math.max(0, m.index - 1), m.index);
    if (/[\w-]/.test(before)) continue; // id selectors like a#x
    if (/^\s*[{,]/.test(clean.slice(m.index + m[0].length)) || /[,{}]\s*$/.test(clean.slice(0, m.index).split('\n').pop())) continue; // selector #id
    if (!okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'colour', `hard-coded ${m[0]}: use a --plix-* role`);
  }
  for (const m of clean.matchAll(/\b(rgba?|hsla?|oklch|lab|lch)\(/g)) if (!okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'colour', `${m[1]}(): use a --plix-* role`);
  for (const m of clean.matchAll(new RegExp(`(?:^|[;{\\s])(?:color|background(?:-color)?|fill|stroke|border(?:-\\w+)?-color|outline-color)\\s*:\\s*(${NAMED})\\b`, 'gi')))
    if (!okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'colour', `named colour "${m[1]}"`);
  for (const m of clean.matchAll(/font-family\s*:\s*([^;}"]*(?:"[^"]*"[^;}]*)*)/g))
    if (!/var\(--plix-font-(sans|brand)\)|inherit/.test(m[1]) && !okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'font', `font-family "${m[1].trim()}": use var(--plix-font-sans)`);
  for (const m of clean.matchAll(/(?:^|[;{\s])font\s*:[^;}]*["'][^"']+["']/g))
    if (!okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'font', 'quoted font name in font shorthand: use var(--plix-font-sans)');
  for (const m of clean.matchAll(/var\((--plix-[\w-]+)/g))
    if (!declared.has(m[1]) && !local.has(m[1]) && !okLine(whole, offset + m.index)) add(file, lineOf(whole, offset + m.index), 'var', `${m[1]} is not a token`);
}

function lintHtml(file, src) {
  for (const m of src.matchAll(/<style[^>]*>([\s\S]*?)<\/style>/gi)) lintCss(file, m[1], m.index + m[0].indexOf(m[1]), src);
  for (const m of src.matchAll(/\sstyle="([^"]*)"/gi)) lintCss(file, m[1], m.index, src);
  for (const m of src.matchAll(/\s(fill|stroke|stop-color|color)="(#[0-9a-fA-F]{3,8}|rgb[^"]*|(?:white|black))"/gi))
    if (!okLine(src, m.index)) add(file, lineOf(src, m.index), 'colour', `${m[1]}="${m[2]}" in markup: use currentColor + a token`);
  for (const m of src.matchAll(/fonts\.googleapis\.com|use\.typekit|fonts\.bunny/gi))
    if (!okLine(src, m.index)) add(file, lineOf(src, m.index), 'font', 'external font service: load css/fonts.css (Inter and Plix Sans are self-hosted)');
  if (/\.html?$/i.test(file)) {
    const text = src.replace(/<script[\s\S]*?<\/script>|<style[\s\S]*?<\/style>|<!--[\s\S]*?-->/gi, (c) => ' '.repeat(c.length))
      .replace(/<[^>]+>/g, (c) => ' '.repeat(c.length));
    for (const m of text.matchAll(/!/g)) if (!okLine(src, m.index)) add(file, lineOf(src, m.index), 'copy', 'exclamation mark in copy (voice-and-tone §3)');
    for (const w of BANNED) {
      const re = new RegExp(`\\b${w.replace(/[-']/g, (c) => '\\' + c)}\\b`, 'gi');
      for (const m of text.matchAll(re)) if (!okLine(src, m.index)) add(file, lineOf(src, m.index), 'copy', `banned word "${m[0]}" (voice-and-tone §5)`);
    }
    for (const m of text.matchAll(/\bAI\b/g)) if (!okLine(src, m.index)) add(file, lineOf(src, m.index), 'copy', 'banned word "AI"');
  }
}

function lintDart(file, src) {
  const rules = [
    [/Color\(0x[0-9a-fA-F]+\)/g, 'colour', 'Color(0x…) literal: use Theme.of(context).colorScheme or PlixTheme.of(context)'],
    [/Colors\.(?!transparent\b)\w+/g, 'colour', 'Colors.* literal: use a theme role'],
    [/fontFamily:\s*['"]/g, 'font', 'fontFamily string: use PlixType / the theme'],
    [/strokeWidth:\s*(?!PlixIcon\.stroke)[\d.]+/g, 'icon', 'icon stroke literal: use PlixIcon.stroke (1.75)'],
  ];
  for (const [re, rule, msg] of rules) for (const m of src.matchAll(re)) if (!okLine(src, m.index)) add(file, lineOf(src, m.index), rule, `${m[0]}: ${msg}`);
}

for (const f of files) {
  const src = fs.readFileSync(f, 'utf8');
  if (/\.css$/i.test(f)) lintCss(f, src);
  else if (/\.dart$/i.test(f)) lintDart(f, src);
  else lintHtml(f, src);
}
if (problems.length) {
  for (const p of problems) console.log(`${p.file}:${p.line}  [${p.rule}]  ${p.msg}`);
  console.log(`\n${problems.length} problem(s) in ${new Set(problems.map((p) => p.file)).size} file(s). Fix the file, never the check; a missing token goes to shared/TOKEN-REQUESTS.md.`);
  process.exit(1);
}
console.log(`plix lint: ${files.length} file(s) clean`);
