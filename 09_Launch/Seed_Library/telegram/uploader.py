"""Follow crawl_log.jsonl; upload each file to R2 under keyfn's key; keep the manifest exact.
On start, re-files any already-uploaded object whose key changed (upload new, delete old)."""
import json, csv, subprocess, time, pathlib, keyfn
D = pathlib.Path(__file__).parent
LOG, DONE = D / "crawl_log.jsonl", D / "uploaded.json"
MAN = pathlib.Path("/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library/oau_sources/slideconnect_manifest.csv")
COLS = "r2_key,sha256,bytes,university,faculty,department,course_codes,course_title,level,semester,session,type,source_name,source_url,permission,notes".split(",")
def w(*a): return subprocess.run(["npx", "-y", "wrangler@4", "r2", "object", *a, "--remote"], capture_output=True, text=True, cwd=str(D))
# migrate from old state: sha -> key from existing manifest
done = json.loads(DONE.read_text()) if DONE.exists() else {}
if not done and MAN.exists():
    done = {r["sha256"]: r["r2_key"] for r in csv.DictReader(open(MAN))}
def save_state():
    DONE.write_text(json.dumps(done))
    rows = {json.loads(l)["sha256"]: json.loads(l) for l in open(LOG)}
    with open(MAN, "w", newline="") as f:
        cw = csv.writer(f); cw.writerow(COLS)
        for sha, key in done.items():
            r = rows[sha]; d = keyfn.describe(r)
            cw.writerow([key, sha, r["bytes"], "Obafemi Awolowo University", "", "", d["code"], "", "100", d["sem"], "", d["typ"].replace("-", "_"),
                "SlideConnect (@slideconnect_bot)", "https://t.me/slideconnect_bot", "pending",
                f"course code from {d['code_src']}" + (" (check)" if d["code_src"] == "bot menu" else "") + f" | bot path: {' / '.join(r['path'])} | file: {r['name']}" + (f" | topic: {d['topic']}" if d["topic"] else "")])
def put(r, key):
    for _ in range(3):
        res = w("put", f"plix-library/{key}", "--file", r["file"])
        if res.returncode == 0: return True
        print("FAIL", key, (res.stderr or res.stdout)[-200:].replace("\n", " "), flush=True); time.sleep(10)
    return False
rows = {json.loads(l)["sha256"]: json.loads(l) for l in open(LOG)}
for sha, old in list(done.items()):
    new = keyfn.describe(rows[sha])["key"]
    if new != old and put(rows[sha], new):
        w("delete", f"plix-library/{old}"); done[sha] = new; print("moved", old, "->", new, flush=True)
save_state()
while True:
    rows = [json.loads(l) for l in open(LOG)]
    todo = [r for r in rows if r["sha256"] not in done]
    if not todo:
        if subprocess.run(["pgrep", "-f", "crawl.py"], capture_output=True).returncode: print("UPLOAD DONE", len(done), flush=True); break
        time.sleep(20); continue
    for r in todo:
        key = keyfn.describe(r)["key"]
        if put(r, key): done[r["sha256"]] = key; save_state(); print("ok", key, flush=True)
