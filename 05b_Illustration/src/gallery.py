"""Build 05b_Illustration/gallery.html: every illustration, arranged by where it lives in the app.

Reads inventory.md (sections A–M, one row per piece) and links each row to svg/<id>.svg
(+ -dark.svg). Run from anywhere:  python3 05b_Illustration/src/gallery.py
"""
import html, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SVG = os.path.join(ROOT, 'svg')
inv = open(os.path.join(ROOT, 'inventory.md'), encoding='utf-8').read()


def clean(s):
    s = re.sub(r'\*\*(.+?)\*\*', r'\1', s)
    s = re.sub(r'`(.+?)`', r'\1', s)
    return s.strip()


sections, cur = [], None
for line in inv.splitlines():
    m = re.match(r'^## ([A-M]) · (.+)$', line)
    if m:
        cur = {'key': m.group(1), 'title': clean(m.group(2)), 'rows': []}
        sections.append(cur)
        continue
    if line.startswith('## '):
        cur = None
        continue
    if cur is None or not line.startswith('| ') or line.startswith('| #') or line.startswith('|---'):
        continue
    c = [x.strip() for x in line.strip().strip('|').split('|')]
    if len(c) < 11 or not c[0].isdigit():
        continue
    rid = clean(c[1])
    light = next((f for f in (rid + '.svg', rid + '-frame.svg') if os.path.exists(os.path.join(SVG, f))), None)
    dark = light.replace('.svg', '-dark.svg') if light and os.path.exists(os.path.join(SVG, light.replace('.svg', '-dark.svg'))) else None
    scene = clean(c[6])
    detail = ''
    if 'Detail:' in scene:
        scene, detail = [x.strip() for x in scene.split('Detail:', 1)]
    cur['rows'].append(dict(id=rid, screen=clean(c[2]), copy=clean(c[3]).strip('"“”'), moment=clean(c[4]),
                            size=clean(c[5]), scene=scene.rstrip('. '), detail=detail, prio=clean(c[9]),
                            status=clean(c[10]), light=light, dark=dark))
sections = [s for s in sections if s['rows']]
total = sum(len(s['rows']) for s in sections)
drawn = sum(1 for s in sections for r in s['rows'] if r['light'] and 'frame' not in (r['light'] or ''))

e = html.escape
nav = ''.join(f'<a href="#{s["key"]}">{e(s["title"].split(" (")[0])}<span>{len(s["rows"])}</span></a>' for s in sections)
body = ''
for s in sections:
    cards = ''
    for r in s['rows']:
        if r['light']:
            img = (f'<img class="l" src="svg/{e(r["light"])}" alt="" loading="lazy">'
                   + (f'<img class="d" src="svg/{e(r["dark"])}" alt="" loading="lazy">' if r['dark'] else ''))
        else:
            img = '<div class="todo">In exploration</div>'
        note = ' <em>needs Phase 06 screen</em>' if r['light'] and 'frame' in r['light'] else ''
        cards += f'''<article class="card" id="{e(r["id"])}">
  <div class="art{' micro' if r['size'].lower().startswith('micro') else ''}">{img}</div>
  <div class="meta">
    <div class="row1"><code>{e(r["id"])}</code><span class="tier t-{e(r["moment"].split()[0].lower())}">{e(r["moment"])}</span></div>
    <h3>{e(r["screen"])}{note}</h3>
    {f'<p class="copy">“{e(r["copy"])}”</p>' if r["copy"] and r["copy"] not in ("—", "-") else ''}
    <p class="scene">{e(r["scene"])}{f' · <b>{e(r["detail"])}</b>' if r["detail"] else ''}</p>
  </div>
</article>'''
    body += f'<section id="{s["key"]}"><h2><span>{s["key"]}</span>{e(s["title"])}<small>{len(s["rows"])}</small></h2><div class="grid">{cards}</div></section>'

page = f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Plix illustrations</title>
<style>
@font-face{{font-family:"Plix Sans";src:url("../03_Brand_Identity/brand/foundations/type/fonts/PlixSans-ExtraBold.ttf");font-weight:800}}
:root{{--bg:#fff;--ink:#1A151A;--muted:#6E676D;--line:#ECE8EB;--card:#FDF9FC;--accent:#93398C}}
*{{box-sizing:border-box}} body{{margin:0;background:var(--bg);color:var(--ink);font:15px/1.5 system-ui,-apple-system,"Segoe UI",sans-serif}}
header{{position:sticky;top:0;z-index:5;background:rgba(255,255,255,.94);backdrop-filter:blur(8px);border-bottom:1px solid var(--line)}}
.bar{{max-width:1320px;margin:0 auto;padding:14px 24px;display:flex;gap:16px;align-items:center;flex-wrap:wrap}}
.bar h1{{font:800 22px/1 "Plix Sans",system-ui;margin:0;letter-spacing:-.01em}}
.bar .sum{{color:var(--muted);font-size:13px}}
.toggle{{margin-left:auto;display:flex;border:1px solid var(--line);border-radius:999px;padding:3px}}
.toggle button{{all:unset;cursor:pointer;padding:6px 14px;border-radius:999px;font-size:13px;color:var(--muted)}}
.toggle button[aria-pressed=true]{{background:var(--ink);color:#fff}}
.toggle button:focus-visible,nav a:focus-visible{{outline:2px solid var(--ink);outline-offset:2px}}
nav{{max-width:1320px;margin:0 auto;padding:0 24px 12px;display:flex;gap:6px;overflow-x:auto;scrollbar-width:none}}
nav a{{flex:none;text-decoration:none;color:var(--ink);font-size:13px;padding:6px 12px;border:1px solid var(--line);border-radius:999px;white-space:nowrap}}
nav a span{{color:var(--muted);margin-left:6px}} nav a:hover{{border-color:var(--ink)}}
main{{max-width:1320px;margin:0 auto;padding:8px 24px 96px}}
section{{scroll-margin-top:120px;padding-top:36px}}
h2{{font:800 26px/1.1 "Plix Sans",system-ui;margin:0 0 18px;display:flex;align-items:baseline;gap:12px}}
h2 span{{font-size:14px;color:#fff;background:var(--ink);border-radius:6px;padding:3px 8px;transform:translateY(-3px)}}
h2 small{{font:500 13px system-ui;color:var(--muted)}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:16px}}
.card{{border:1px solid var(--line);border-radius:14px;overflow:hidden;background:#fff;display:flex;flex-direction:column}}
.art{{aspect-ratio:4/3;background:var(--card);display:grid;place-items:center;padding:14px}}
.art img{{width:100%;height:100%;object-fit:contain}} .art.micro img{{width:46%;height:46%}} .art .d{{display:none}}
body.dark .art{{background:#1A151A}} body.dark .art .l{{display:none}} body.dark .art .d{{display:block}}
.todo{{color:var(--muted);font-size:13px}}
.meta{{padding:12px 14px 14px;border-top:1px solid var(--line);display:flex;flex-direction:column;gap:4px}}
.row1{{display:flex;justify-content:space-between;align-items:center;gap:8px}}
code{{font:12px ui-monospace,Menlo,monospace;color:var(--muted)}}
.tier{{font-size:11px;padding:2px 8px;border-radius:999px;border:1px solid var(--line);color:var(--muted);white-space:nowrap}}
.t-big,.t-huge{{border-color:var(--accent);color:var(--accent)}}
h3{{font-size:14px;margin:2px 0 0;line-height:1.35}} h3 em{{font-style:normal;font-weight:500;color:var(--accent);font-size:12px}}
.copy{{margin:0;font-size:13px}} .scene{{margin:0;font-size:12.5px;color:var(--muted)}} .scene b{{color:var(--ink);font-weight:500}}
@media (max-width:600px){{.bar,nav,main{{padding-left:16px;padding-right:16px}} .grid{{grid-template-columns:1fr 1fr;gap:10px}} .scene{{display:none}}}}
@media (prefers-reduced-motion:no-preference){{html{{scroll-behavior:smooth}}}}
</style></head><body>
<header><div class="bar"><h1>Plix illustrations</h1><span class="sum">{drawn} drawn · {total} in the inventory · Sticker book v1</span>
<div class="toggle" role="group" aria-label="Theme"><button aria-pressed="true" data-t="light">Light</button><button aria-pressed="false" data-t="dark">Dark</button></div></div>
<nav aria-label="Sections">{nav}</nav></header>
<main>{body}</main>
<script>
const b=document.querySelectorAll('.toggle button');
function set(t){{document.body.classList.toggle('dark',t==='dark');b.forEach(x=>x.setAttribute('aria-pressed',x.dataset.t===t));try{{localStorage.setItem('plix-ill-theme',t)}}catch(e){{}}}}
b.forEach(x=>x.onclick=()=>set(x.dataset.t));try{{set(localStorage.getItem('plix-ill-theme')||'light')}}catch(e){{}}
</script></body></html>'''
open(os.path.join(ROOT, 'gallery.html'), 'w', encoding='utf-8').write(page)
print('gallery.html', total, 'rows,', drawn, 'drawn,', len(sections), 'sections')
