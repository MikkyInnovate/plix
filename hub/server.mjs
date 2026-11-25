// Project hub: a local, black-and-white documentation dashboard for everything a project's agents produce.
// Usage: node hub/server.mjs   (reads hub/hub.config.json; HUB_CONFIG=<file> picks another config)  →  http://localhost:<port>
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';
import crypto from 'node:crypto';

const HUB = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.dirname(HUB);                                   // project folder
const CONFIG = JSON.parse(fs.readFileSync(path.resolve(HUB, process.env.HUB_CONFIG || 'hub.config.json'), 'utf8'));  // HUB_CONFIG=landing.config.json runs a focused hub
const PORT = Number(process.env.PORT || CONFIG.port || 10001);
// extra roots, e.g. { "@": "../../03 - Client Redesigns" } lets a section read "@/Research/x.md"
const ROOTS = Object.fromEntries(Object.entries(CONFIG.roots || {}).map(([k, v]) => [k, path.resolve(ROOT, v)]));
const ALLOWED = [ROOT, ...Object.values(ROOTS)];
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json',
  '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.gif': 'image/gif',
  '.mp4': 'video/mp4', '.webm': 'video/webm', '.md': 'text/plain; charset=utf-8', '.pdf': 'application/pdf', '.zip': 'application/zip' };
const IMG = /\.(png|jpe?g|webp|gif|svg)$/i, VID = /\.(mp4|webm)$/i;

const resolve = (rel) => { const m = rel.match(/^(@\w*)\/(.*)$/); return m && ROOTS[m[1]] ? path.join(ROOTS[m[1]], m[2]) : path.join(ROOT, rel); };
const relOf = (abs) => { for (const [k, r] of Object.entries(ROOTS)) if (abs.startsWith(r + path.sep)) return k + '/' + path.relative(r, abs).split(path.sep).join('/'); return path.relative(ROOT, abs).split(path.sep).join('/'); };
const urlFor = (rel) => '/f/' + rel.split('/').map(encodeURIComponent).join('/');
const walk = (dir) => !fs.existsSync(dir) ? [] : fs.readdirSync(dir, { withFileTypes: true }).flatMap((d) => {
  if (d.name.startsWith('_') || d.name.startsWith('.')) return [];
  const p = path.join(dir, d.name); return d.isDirectory() ? walk(p) : [p];
});

function index() {
  return CONFIG.sections.map((s) => {
    const docs = (s.docs || []).filter((d) => fs.existsSync(resolve(d))).map((d) => ({ name: path.basename(d), url: urlFor(d) }));
    const media = s.dir ? walk(resolve(s.dir)).filter((f) => IMG.test(f) || VID.test(f)).sort().map((f) => ({ name: path.basename(f), url: urlFor(relOf(f)), video: VID.test(f) })) : [];
    const page = s.page && fs.existsSync(resolve(s.page)) ? urlFor(s.page) : null;
    return { id: s.id, title: s.title, label: s.label, group: s.group, lede: s.lede, docs, media, page };
  });
}


// ---------- static files: cached in memory, gzipped, ETag/304, versioned URLs (PERF.md) ----------
// HTML is always revalidated (no-cache + ETag, so an edit shows on the next reload). Inside every HTML page the server stamps each local
// <link href="….css"> and <script src="….js"> with ?v=<version>, and inside every CSS file each local url(…) (fonts, images) the same way;
// a request whose ?v= matches the file's current version is cached for a year (immutable). Edit a file and its version, and so its URL,
// changes, so a reload still fetches the new one. Anything not stamped: CSS and JS no-cache + ETag; fonts a day; images an hour.
const TEXT = /\.(html|js|css|json|svg|md|txt|mjs)$/i;
const BIG = 4 * 1024 * 1024; // bigger text files stream, uncompressed
const KEEP = /\.(html|js|css|json|svg|md|txt|mjs|woff2?|ttf|otf)$/i; // held in memory; images, video, PDFs and zips stream from disk
const cache = new Map();     // abs -> { key, body, gz, etag, ver }
const statVer = (st) => `${st.size.toString(36)}${Math.floor(st.mtimeMs).toString(36)}`;
const hash = (b) => crypto.createHash('md5').update(b).digest('base64url').slice(0, 10);
const statOf = (abs) => { try { const s = fs.statSync(abs); return s.isFile() ? s : null; } catch { return null; } };
const fileFromUrl = (pathname) => {
  if (!pathname.startsWith('/f/')) return null;
  try { const f = path.normalize(resolve(decodeURIComponent(pathname.slice(3)))); return ALLOWED.some((r) => f === r || f.startsWith(r + path.sep)) ? f : null; } catch { return null; }
};
// a local reference (no scheme, no query) next to the page at `base` -> its stamped form, or the same text if it can't be found
function stamp(ref, base) {
  if (/^[a-z][\w+.-]*:|^\/\/|^#|^data:|[?#]/i.test(ref)) return ref;
  let u; try { u = new URL(ref, 'http://h' + base); } catch { return ref; }
  const abs = fileFromUrl(u.pathname); if (!abs) return ref;
  const v = version(abs); return v ? `${ref}?v=${v}` : ref;
}
const LINKS = /(<(?:link|script)\b[^>]*?\s(?:href|src)=")([^"]+\.(?:css|js|woff2))(")/gi;
const URLS = /(url\(\s*["']?)([^"')]+\.(?:woff2?|ttf|otf|svg|png|jpe?g|webp|gif))(["']?\s*\))/gi;
// what the server sends for a file: HTML and CSS with their references stamped, everything else as it is on disk
function load(abs, urlPath) {
  const st = statOf(abs); if (!st) return null;
  const ext = path.extname(abs).toLowerCase(), base = urlPath || '/f/' + relOf(abs).split('/').map(encodeURIComponent).join('/');
  if (st.size > BIG || !KEEP.test(abs)) return { st, stream: true, etag: `"${statVer(st)}"`, ver: statVer(st) };
  let c = cache.get(abs);
  const own = `${st.mtimeMs}:${st.size}`;
  if (!c || c.own !== own) { c = { own, raw: fs.readFileSync(abs) }; cache.set(abs, c); }
  let body = c.raw, key = own;
  if (ext === '.html' || ext === '.css') {
    const text = c.raw.toString('utf8');
    const out = ext === '.html' ? text.replace(LINKS, (m, a, ref, z) => a + stamp(ref, base) + z) : text.replace(URLS, (m, a, ref, z) => a + stamp(ref, base) + z);
    key = own + ':' + out.length + ':' + hash(out);
    if (c.key === key) return c;
    body = Buffer.from(out);
  } else if (c.key === key) return c;
  Object.assign(c, { key, st, body, gz: null, etag: `"${hash(body)}"`, ver: ext === '.css' ? hash(body) : statVer(st) });
  return c;
}
function version(abs) {
  const ext = path.extname(abs).toLowerCase();
  if (ext === '.css') { const c = load(abs); return c && c.ver; }
  const st = statOf(abs); return st ? statVer(st) : null;
}
function policy(abs, v, c) {
  const ext = path.extname(abs).toLowerCase();
  if (v && c.ver && v === c.ver && ext !== '.html') return 'public, max-age=31536000, immutable';
  if (/\.(woff2?|ttf|otf)$/.test(ext)) return 'public, max-age=86400';
  if (/\.(png|jpe?g|webp|gif|svg|mp4|webm)$/.test(ext)) return 'public, max-age=3600';
  return 'no-cache';
}
function sendFile(req, res, abs, url) {
  const c = load(abs, url.pathname);
  if (!c) { res.writeHead(404); return res.end('Not found'); }
  const head = { 'Content-Type': TYPES[path.extname(abs).toLowerCase()] || 'application/octet-stream', 'Cache-Control': policy(abs, url.searchParams.get('v'), c), ETag: c.etag, Vary: 'Accept-Encoding' };
  if (req.headers['if-none-match'] === c.etag) { res.writeHead(304, head); return res.end(); }
  if (c.stream) {
    res.writeHead(200, { ...head, 'Content-Length': c.st.size });
    if (req.method === 'HEAD') return res.end();
    const s = fs.createReadStream(abs); s.on('error', () => res.destroy()); res.on('close', () => s.destroy()); return s.pipe(res);
  }
  let body = c.body;
  if (TEXT.test(abs) && body.length > 1024 && /\bgzip\b/.test(req.headers['accept-encoding'] || '')) {
    if (!c.gz) c.gz = zlib.gzipSync(c.body, { level: 6 });
    body = c.gz; head['Content-Encoding'] = 'gzip';
  }
  head['Content-Length'] = body.length;
  res.writeHead(200, head);
  res.end(req.method === 'HEAD' ? undefined : body);
}

// Point-and-fix feedback (iPhone test bench). Notes live in 06_Mobile_App/Prototypes/feedback/notes.json;
// every new note also adds one line to queue.log so the PM's Monitor can dispatch it to the fixer or variations agent.
const FB_DIR = path.join(ROOT, '06_Mobile_App/Prototypes/feedback');
const FB = path.join(FB_DIR, 'notes.json');
const fbRead = () => { try { return JSON.parse(fs.readFileSync(FB, 'utf8')); } catch { return []; } };
const fbWrite = (a) => { fs.mkdirSync(FB_DIR, { recursive: true }); fs.writeFileSync(FB, JSON.stringify(a, null, 2)); };
const body = (req) => new Promise((ok, no) => { let b = ''; req.on('data', (c) => { b += c; if (b.length > 2e6) no(new Error('too big')); }); req.on('end', () => ok(b ? JSON.parse(b) : {})); });
async function feedback(req, res, url) {
  const send = (code, obj) => { res.writeHead(code, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }); res.end(JSON.stringify(obj)); };
  const id = url.pathname.split('/')[3];
  if (req.method === 'GET') {
    // revalidated, never stored: the bench polls every 3 s and gets a body-less 304 while notes.json hasn't changed
    let tag = '"0"'; try { tag = `"${hash(fs.readFileSync(FB))}"`; } catch { /* no notes yet */ }
    if (req.headers['if-none-match'] === tag) { res.writeHead(304, { ETag: tag, 'Cache-Control': 'no-cache' }); return res.end(); }
    res.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-cache', ETag: tag }); return res.end(JSON.stringify(fbRead()));
  }
  if (req.method === 'POST' && !id) {
    const n = await body(req), all = fbRead();
    const note = { id: 'n' + String(all.length + 1).padStart(3, '0'), ts: new Date().toISOString(), status: 'new',
      mode: ['versions', 'pick'].includes(n.mode) ? n.mode : 'fix', note: String(n.note || '').slice(0, 2000), screen: n.screen || '', selector: n.selector || '',
      text: String(n.text || '').slice(0, 300), rect: n.rect || null, state: n.state || {}, reply: '', link: '' };
    all.push(note); fbWrite(all);
    fs.appendFileSync(path.join(FB_DIR, 'queue.log'), JSON.stringify({ id: note.id, mode: note.mode, note: note.note, screen: note.screen }) + '\n');
    return send(201, note);
  }
  if ((req.method === 'PATCH' || req.method === 'POST') && id) {
    const n = await body(req), all = fbRead(), it = all.find((x) => x.id === id);
    if (!it) return send(404, { error: 'no such note' });
    for (const k of ['status', 'reply', 'link']) if (k in n) it[k] = String(n[k]);
    it.updated = new Date().toISOString(); fbWrite(all); return send(200, it);
  }
  send(405, { error: 'method' });
}

const initials = (CONFIG.title || 'Project').split(/\s+/).map((w) => w[0]).join('').slice(0, 2).toUpperCase();
http.createServer((req, res) => {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname.startsWith('/api/feedback')) return feedback(req, res, url).catch((e) => { res.writeHead(400); res.end(String(e)); });
  try {
    if (url.pathname === '/api/index') { res.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }); return res.end(JSON.stringify(index())); }
    if (url.pathname === '/' || url.pathname === '/index.html') {
      let html = fs.readFileSync(path.join(HUB, 'index.html'), 'utf8').replaceAll('{{TITLE}}', CONFIG.title || 'Project').replaceAll('{{INITIALS}}', initials);
      if (CONFIG.logo) {
        const src = '/f/' + CONFIG.logo.split('/').map(encodeURIComponent).join('/');
        html = html.replace(`<span class="mark" aria-hidden="true">${initials}</span>`, `<span class="mark mark-img" aria-hidden="true"><img src="${src}" alt=""></span>`)
                   .replace('</title>', `</title>\n<link rel="icon" type="image/svg+xml" href="${CONFIG.favicon ? '/f/' + CONFIG.favicon.split('/').map(encodeURIComponent).join('/') : src}">`);
      }
      res.writeHead(200, { 'Content-Type': TYPES['.html'], 'Cache-Control': 'no-store' }); return res.end(html);
    }
    let file;
    if (url.pathname.startsWith('/f/')) {
      file = path.normalize(resolve(decodeURIComponent(url.pathname.slice(3))));
      if (!ALLOWED.some((r) => file === r || file.startsWith(r + path.sep))) { res.writeHead(403); return res.end('Forbidden'); }
    } else file = path.join(HUB, path.normalize(url.pathname));
    if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); return res.end('Not found'); }
    sendFile(req, res, file, url);
  } catch (e) { res.writeHead(500); res.end(String(e)); }
}).listen(PORT, () => console.log(`${CONFIG.title || 'Project'} hub → http://localhost:${PORT}`));
