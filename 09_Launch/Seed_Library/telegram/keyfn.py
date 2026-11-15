import re, pathlib
CODE = re.compile(r"\b([A-Za-z]{3})\s*[_\-]?\s*(?:\{[A-Za-z]+\})?\s*(\d{3})(?!\d)")
def course(p):
    m = CODE.search(p or ""); return (m.group(1).upper(), m.group(2)) if m else (None, None)
def describe(r):
    path = r["path"]; pq = "Practice Questions" in path
    fs, fn = course(pathlib.Path(r["name"]).stem)
    cands = [p for p in path if course(p)[0] and "level" not in p.lower()]
    ps, pn = course(cands[-1]) if cands else (None, None)
    subj, num, src = (fs, fn, "filename") if fs and fn[0] == "1" else (ps, pn, "bot menu")
    sems = [p for p in path if "semester" in p.lower()]
    sem = "" if not sems else ("1" if "harmattan" in sems[-1].lower() else "2")
    if num: sem = "1" if int(num) % 2 else "2"
    ci = max((i for i, p in enumerate(path) if cands and p == cands[-1]), default=-1)
    topic = path[ci + 1] if 0 <= ci < len(path) - 1 else ""
    slug = f"{subj.lower()}-{num}" if subj else "unsorted"
    ext = pathlib.Path(r["name"]).suffix.lower() or ".bin"
    typ = "past-questions" if pq else ("lecture-videos" if r["mime"].startswith("video/") else "lecture-slides")
    stem = re.sub(r"[^a-z0-9]+", "-", pathlib.Path(r["name"]).stem.lower()).strip("-")[:60] or "file"
    key = f"staging/oau/{slug}/{typ}/{stem}-{r['sha256'][:8]}{ext}"
    return dict(key=key, code=f"{subj} {num}" if subj else "", sem=sem, typ=typ, topic=topic, code_src=src)
