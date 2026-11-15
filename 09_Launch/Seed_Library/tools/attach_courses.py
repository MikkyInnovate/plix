"""Attach verified NUC CCMAS courses to departments that have no course list.
Usage: attach_courses.py structure3      -> writes structure3/<slug>/courses.csv for every slug with departments.csv
Mapping: department name -> programme, learned from final/courses.csv (what earlier agents chose), then name matching."""
import csv, sys, re, glob, collections, os
BASE = "/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library"
NUC = "https://www.nuc.edu.ng/wp-content/uploads/2026/03/"
STOP = r"\b(department|dept|of|and|the|science|sciences|studies|b\.?\s?sc|b\.?\s?a|b\.?\s?eng|b\.?\s?tech|b\.?\s?ed|ed|honours|hons|degree|programme|in|with)\b"
def key(s): return re.sub(r"[^a-z]", "", re.sub(STOP, " ", (s or "").lower().replace("&", " and ")))
master = collections.defaultdict(list); info = {}
for r in csv.DictReader(open(f"{BASE}/ccmas/master/courses.csv")):
    if r["quality"] in ("verified", "partial", "parsed"):
        master[r["programme_id"]].append(r); info[r["programme_id"]] = (r["book"], r["programme"], r["quality"])
by_prog = {}
for pid, (b, p, q) in info.items():
    k = key(p)
    if k and (k not in by_prog or q == "verified"): by_prog[k] = pid
# learned: department key -> programme id (majority over earlier universities)
votes = collections.defaultdict(collections.Counter)
for r in csv.DictReader(open(f"{BASE}/final/courses.csv")):
    if r["quality"].startswith("ccmas-") and r["quality"] != "ccmas-unchecked":
        pid = by_prog.get(key(r["programme"]))
        if pid: votes[key(r["department"])][pid] += 1
learned = {k: c.most_common(1)[0][0] for k, c in votes.items()}
BLOCK = {("linguistics", "igbo"), ("agronomy", "soil"), ("foundation", "arabic"), ("social science education", "arabic"), ("community health", "nursing"), ("linguistics", "yor"), ("linguistics", "hausa"), ("mass communication", "film"), ("building", "urban"), ("agricultural science", "food"), ("arts education", "english"), ("arts science education", "english"), ("biostatistics", "statistics")}
def ok(dept, pid):
    d = dept.lower(); b, p, q = info[pid]; pl = p.lower()
    if "education" in d and not b.startswith("Education"): return False   # education depts take education degrees only
    if "education" not in d and b.startswith("Education") and "health" not in d: return False
    dn = re.sub(r"\s+", " ", re.sub(r"\band\b", " ", re.sub(r"[^a-z ]", " ", d)))
    return not any(a in dn and c in pl for a, c in BLOCK)
def find(dept, progs):
    r = _find(dept, progs)
    return r if r[0] and ok(dept, r[0]) else (None, None)
GENERIC = {"science","sciences","studies","department","bachelor","degree","technology","education","management"}
def words(s): return set(re.findall(r"[a-z]{4,}", (s or "").lower())) - GENERIC
def _find(dept, progs):
    k = key(dept)
    if k in by_prog: return by_prog[k], "name"
    for p in [x.strip() for x in (progs or "").split(";") if x.strip()]:
        if key(p) in by_prog and words(p) & words(dept): return by_prog[key(p)], "programme name"
    if k in learned: return learned[k], "learned"
    hits = [pk for pk in by_prog if len(k) >= 6 and (k in pk or pk in k)]
    if len(hits) == 1: return by_prog[hits[0]], "fuzzy"
    return None, None
COLS = ["university","faculty","department","programme","level","semester","course_code","course_title","units","status","source_type","source_url"]
root = sys.argv[1]; summary = []
for dfile in sorted(glob.glob(f"{BASE}/{root}/*/departments.csv")):
    slug = dfile.split("/")[-2]; rows, hit, miss = [], 0, []
    deps = [r for r in csv.DictReader(open(dfile, encoding="utf-8", errors="replace")) if (r.get("department") or "").strip()]
    for d in deps:
        pid, how = find(d["department"], d.get("programmes"))
        base = {"university": d["university"], "faculty": d["faculty"], "department": d["department"]}
        if not pid:
            miss.append(d["department"]); rows.append({**base, "course_code": "NONE_FOUND"}); continue
        hit += 1; b, p, q = info[pid]
        for x in master[pid]:
            rows.append({**base, "programme": p, "level": x["level"], "semester": "", "course_code": x["course_code"],
                         "course_title": x["course_title"], "units": x["units"], "status": x["status"],
                         "source_type": "ccmas", "source_url": NUC + b + ".pdf"})
    with open(dfile.replace("departments.csv", "courses.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=COLS); w.writeheader(); w.writerows(rows)
    summary.append(f"{slug}: {hit}/{len(deps)} departments matched, {sum(1 for r in rows if r['course_code']!='NONE_FOUND')} course rows")
print(f"learned mappings: {len(learned)}, programmes: {len(by_prog)}"); print("\n".join(summary))
