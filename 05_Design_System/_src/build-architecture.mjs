#!/usr/bin/env node
// Builds the generated parts of App_Architecture.md and the data block of navigation-map.html
// from architecture-data.mjs. Run: node 05_Design_System/_src/build-architecture.mjs
// Fails (exit 1) on a dangling edge, a missing PRD screen ID, an unknown component key or a missing illustration file.
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { fileURLToPath } from 'node:url';
import { VERSION, COMPONENTS, KINDS, LANES, NODES, GROUPS } from './architecture-data.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const DS5 = path.resolve(HERE, '..');
const ROOT = path.resolve(DS5, '..');
const ART = path.join(ROOT, '05b_Illustration/svg');
const PH_JS = path.join(ROOT, '06_Mobile_App/UI_Screens/_shared/icons.js');
const MD = path.join(DS5, 'App_Architecture.md');
const HTML = path.join(DS5, 'navigation-map.html');

// ---------- validate ----------
const errors = [];
const byId = new Map(NODES.map((n) => [n.id, n]));
if (byId.size !== NODES.length) errors.push('duplicate node id');
const PRD_IDS = ['S01', 'S02', 'S03', 'S04', 'S05', 'S06', 'S10', 'S11', 'S12', 'S13', 'S14', 'S15', 'S16', 'S17', 'S20', 'S21', 'S22',
  'S30', 'S31', 'S32', 'S33', 'S34', 'S40', 'S41', 'S42', 'S43', 'S50', 'S51', 'S60', 'S61', 'S62', 'S63', 'A01', 'A02', 'A03', 'A04', 'W01', 'W02', 'W03'];
for (const id of PRD_IDS) if (!byId.has(id)) errors.push(`PRD screen ${id} missing`);
for (const n of NODES) {
  if (!LANES[n.lane]) errors.push(`${n.id}: unknown lane ${n.lane}`);
  if (!KINDS[n.kind]) errors.push(`${n.id}: unknown kind ${n.kind}`);
  if (n.parent && !byId.has(n.parent)) errors.push(`${n.id}: unknown parent ${n.parent}`);
  for (const [t] of n.to) if (!byId.has(t)) errors.push(`${n.id} → ${t}: no such node`);
  for (const c of n.comps) if (!COMPONENTS[c]) errors.push(`${n.id}: unknown component ${c}`);
  for (const a of n.art) {
    if (/\s/.test(a)) continue; // a folder reference such as "app-icons (Ship Six)"
    for (const f of [`${a}.svg`, `${a}-dark.svg`]) if (!fs.existsSync(path.join(ART, f))) errors.push(`${n.id}: art ${f} missing`);
  }
}
if (errors.length) { console.error(errors.join('\n')); process.exit(1); }

// incoming edges
const from = new Map(NODES.map((n) => [n.id, []]));
for (const n of NODES) for (const [t, label, gate] of n.to) from.get(t).push([n.id, label, gate]);

// ---------- markdown ----------
const esc = (s) => String(s).replace(/\|/g, '\\|').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const list = (a) => (a && a.length ? a.map(esc).join('<br>') : '—');
const compLabel = (k) => { const [l, r] = COMPONENTS[k]; return r ? `${l} (${r})` : l; };
const access = { all: 'Everyone', member: 'Members', guest: 'Guests only', admin: 'Admins' };
const edge = ([id, label, gate]) => `${id} (${esc(label)}${gate ? ', guests sign in first' : ''})`;

const laneOrder = ['entry', 'first', 'library', 'scan', 'explore', 'publish', 'leaderboard', 'me', 'admin', 'web', 'system'];
let inv = '';
for (const lane of laneOrder) {
  const ns = NODES.filter((n) => n.lane === lane);
  inv += `\n### ${LANES[lane].title}\n${LANES[lane].note}\n\n| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |\n|---|---|---|---|---|---|---|---|\n`;
  for (const n of ns) {
    inv += `| **${n.id}** | ${esc(n.name)} | ${KINDS[n.kind]} · ${access[n.access]} | ${esc(n.purpose)} | ${from.get(n.id).map(edge).join('<br>') || '—'} | ${list(n.states)} | ${n.comps.map(compLabel).join(', ') || '—'} | ${n.art.map((a) => '`' + a + '`').join(' ') || 'none'} |\n`;
  }
}

let rel = '\n| From | Goes to |\n|---|---|\n';
for (const lane of laneOrder) for (const n of NODES.filter((x) => x.lane === lane && x.to.length)) rel += `| **${n.id}** ${esc(n.name)} | ${n.to.map(edge).join(' · ')} |\n`;

let data = '\n| ID | Supabase tables and views | Functions (names proposed) | Device and integrations | FR |\n|---|---|---|---|---|\n';
for (const lane of laneOrder) for (const n of NODES.filter((x) => x.lane === lane)) {
  if (!n.tables.length && !n.fns.length && !n.ints.length) continue;
  data += `| **${n.id}** | ${list(n.tables)} | ${list(n.fns)} | ${list(n.ints)} | ${esc(n.fr.join(', ')) || '—'} |\n`;
}

let comps = '\n| Component | In design system v0.1.1? | Used on |\n|---|---|---|\n';
for (const [k, [label, req]] of Object.entries(COMPONENTS)) {
  const used = NODES.filter((n) => n.comps.includes(k)).map((n) => n.id);
  comps += `| ${label} | ${req ? `**No:** requested ${req}` : 'Yes'} | ${used.join(', ') || '—'} |\n`;
}

let groups = '\n| Feature group | FR family | Screens and surfaces |\n|---|---|---|\n';
for (const g of GROUPS) groups += `| ${g.name} | ${g.fr} | ${g.ids.join(', ')} |\n`;

const counts = {
  prd: PRD_IDS.length,
  sub: NODES.filter((n) => !PRD_IDS.includes(n.id) && !['entry', 'system', 'control'].includes(n.kind) || ['SYS-perm'].includes(n.id)).length,
  entry: NODES.filter((n) => n.kind === 'entry').length,
  total: NODES.length,
};

const blocks = { inventory: inv, relationships: rel, data, components: comps, groups };
let md = fs.readFileSync(MD, 'utf8');
for (const [k, v] of Object.entries(blocks)) {
  const re = new RegExp(`(<!-- gen:${k} -->)[\\s\\S]*?(<!-- /gen:${k} -->)`);
  if (!re.test(md)) { console.error(`App_Architecture.md: marker gen:${k} missing`); process.exit(1); }
  md = md.replace(re, `$1\n${v}\n$2`);
}
fs.writeFileSync(MD, md);

// ---------- html data block ----------
// v0.2.2 (2026-11-06): Phosphor (MIT, (c) 2023 Phosphor Icons), the exact glyphs the app screens draw (06_Mobile_App/UI_Screens/_shared/icons.js,
// read-only, evaluated as data). The payload keeps its old keys so the page's script is unchanged: <tab> = Regular, <tab>-filled = Fill.
const box = { window: {} };
vm.runInNewContext(fs.readFileSync(PH_JS, 'utf8'), box, { filename: 'icons.js', timeout: 1000 });
const PH = box.window.PlixIcons;
const icons = {};
const ph = (k) => { if (!PH || !PH[k]) { console.error(`icons.js: Phosphor key ${k} missing`); process.exit(1); } return PH[k]; };
for (const [k, key] of [['library', 'navLibrary'], ['explore', 'navExplore'], ['leaderboard', 'navRank'], ['me', 'navMe'], ['scan', 'scan']]) {
  icons[k] = ph(key);
  icons[`${k}-filled`] = ph(key + 'Fill');
}
icons.stack = ph('stack');
for (const [h, key] of [['Tick02', 'tick'], ['Search01', 'search'], ['Cancel01', 'close'], ['ArrowRight01', 'chev']]) icons[h] = ph(key);

const payload = { version: VERSION, components: COMPONENTS, kinds: KINDS, lanes: LANES, nodes: NODES, groups: GROUPS, prd: PRD_IDS, icons };
const json = JSON.stringify(payload).replace(/</g, '\\u003c');
let html = fs.readFileSync(HTML, 'utf8');
const hre = /(<script id="nav-data" type="application\/json">)[\s\S]*?(<\/script>)/;
if (!hre.test(html)) { console.error('navigation-map.html: nav-data script missing'); process.exit(1); }
html = html.replace(hre, `$1${json}$2`);
fs.writeFileSync(HTML, html);

console.log(`ok: ${NODES.length} nodes (${PRD_IDS.length} PRD screens, ${counts.entry} ways in), ${NODES.reduce((s, n) => s + n.to.length, 0)} edges, ${Object.values(COMPONENTS).filter((c) => c[1]).length} component requests`);
