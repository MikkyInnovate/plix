"""Build the final Plix load files from round 1 (structure/) and round 2 (structure2/ + ccmas/master).

Outputs in Seed_Library/final/:
  departments.csv  one row per university/faculty/department
  courses.csv      one row per university/department/programme/level/course
  QUALITY.md       counts per university and quality tier

Course quality tiers:
  handbook      from the university's own handbook/curriculum
  webpage       from the university's own website
  ccmas-verified  NUC CCMAS table, level unit sums match the printed totals
  ccmas-partial   NUC CCMAS table, all but one level match
  ccmas-parsed    NUC CCMAS table with no printed totals, every code line parsed
  ccmas-unchecked NUC CCMAS rows extracted by an agent, not re-verified
"""
import csv, os, re, glob, collections

BASE = "/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library"
OUT = f"{BASE}/final"; os.makedirs(OUT, exist_ok=True)
NUC = "https://www.nuc.edu.ng/wp-content/uploads/2026/03/"

def nz(s): return re.sub(r"[^a-z]", "", (s or "").lower().replace("b.sc", "").replace("bsc", ""))
def code(c):
    c = (c or "").strip().upper().lstrip("*").replace("C-", "")
    m = re.match(r"^([A-Z]{2,5})\s*-?\s*(\d{3}[A-Z]?)$", c)
    return f"{m.group(1)} {m.group(2)}" if m else c
def sem(given, c):
    g = (given or "").strip().lower()
    if g:
        if any(k in g for k in ("1", "first", "harmattan", "one", "i ")) or g in ("i", "1st"): return "1", "stated"
        if any(k in g for k in ("2", "second", "rain", "two", "ii")): return "2", "stated"
    m = re.search(r"(\d)[A-Z]?$", c or "")
    if m: return ("1" if int(m.group(1)) % 2 else "2"), "from code"
    return "", ""
def level(l):
    m = re.search(r"(\d{3})", l or ""); return m.group(1) if m else ("PG" if "PG" in (l or "").upper() else "")

# --- master CCMAS
master = collections.defaultdict(list); mq = {}
for r in csv.DictReader(open(f"{BASE}/ccmas/master/courses.csv")):
    master[r["programme_id"]].append(r); mq[r["programme_id"]] = (r["book"], r["programme"], r["quality"])
GOOD = {"verified", "partial", "parsed"}
by_book = collections.defaultdict(list)
for pid, (book, prog, q) in mq.items(): by_book[book].append((pid, prog, q))

NAMES = {"oau": "Obafemi Awolowo University", "unilag": "University of Lagos", "ui": "University of Ibadan",
         "unn": "University of Nigeria, Nsukka", "abu": "Ahmadu Bello University, Zaria",
         "uniabuja": "Yakubu Gowon University (formerly University of Abuja)"}
def book_of(url):
    b = url.rsplit("/", 1)[-1][:-4] if url and url.endswith(".pdf") else ""
    if b in by_book: return b
    hit = [k for k in by_book if b and (k.lower().startswith(b.lower()[:12]))]
    return hit[0] if len(hit) == 1 else None
def match_master(prog, url):
    book = book_of(url)
    cands = by_book.get(book, []) if book else [x for v in by_book.values() for x in v]
    p = nz(prog)
    if not p: return None
    exact = [c for c in cands if nz(c[1]) == p]
    loose = exact or [c for c in cands if p in nz(c[1]) or nz(c[1]) in p]
    loose = [c for c in loose if c[2] in GOOD]
    return sorted(loose, key=lambda c: (c[2] != "verified", abs(len(nz(c[1])) - len(p))))[0] if loose else None

COLS = ["university", "faculty", "department", "programme", "level", "semester", "semester_source", "course_code", "course_title", "units", "status", "quality", "source_url"]
courses, depts, seen = [], {}, set()
def add(row):
    key = (row["university"].lower(), row["department"].lower(), nz(row["programme"]), row["level"], row["course_code"])
    if row["course_code"] and key in seen: return
    if "semester" not in row: row["semester"], row["semester_source"] = sem(row.pop("_sem", ""), row["course_code"])
    seen.add(key); courses.append(row)

# --- round 1 (structure/master.csv)
r1_ccmas = collections.defaultdict(list)
for r in csv.DictReader(open(f"{BASE}/structure/master.csv")):
    u, f, d = NAMES[r["slug"]], r["faculty"].strip(), r["department"].strip()
    if not d: continue
    depts[(u.lower(), d.lower())] = {"university": u, "faculty": f, "department": d, "programmes": r["programme"]}
    if r["course_code"].upper() == "NONE_FOUND": continue
    st = r["source_type"].strip().lower()
    if st == "ccmas":
        r1_ccmas[(u, f, d, r["programme"].strip(), r["source_url"])].append(r); continue
    add({"university": u, "faculty": f, "department": d, "programme": r["programme"], "level": level(r["level"]),
         "course_code": code(r["course_code"]), "course_title": r["course_title"].strip(), "units": r["units"].strip(),
         "status": r["status"].strip().upper()[:1], "quality": {"ccmas": "ccmas-unchecked"}.get(st, st or "webpage"), "_sem": r.get("semester", ""),
         "source_url": r["source_url"]})

for (u, f, d, prog, url), rows in r1_ccmas.items():
    m = match_master(prog, url)
    src = [(master[m[0]], m[1], f"ccmas-{m[2]}")] if m else [(rows, prog, "ccmas-unchecked")]
    for xs, pname, q in src:
        for x in xs:
            add({"university": u, "faculty": f, "department": d, "programme": pname, "level": level(x["level"]),
                 "course_code": code(x["course_code"]), "course_title": x["course_title"].strip(), "units": x["units"].strip(),
                 "status": (x["status"] or "").strip().upper()[:1], "quality": q,
                 "source_url": NUC + x["book"] + ".pdf" if m else x["source_url"]})

# --- round 2
stats = collections.Counter()
for dfile in sorted(glob.glob(f"{BASE}/structure2/*/departments.csv") + glob.glob(f"{BASE}/structure3/*/departments.csv") + glob.glob(f"{BASE}/structure4/*/departments.csv") + glob.glob(f"{BASE}/structure5/*/departments.csv") + glob.glob(f"{BASE}/structure6/*/departments.csv") + glob.glob(f"{BASE}/structure7/*/departments.csv") + glob.glob(f"{BASE}/structure8/*/departments.csv") + glob.glob(f"{BASE}/structure9/*/departments.csv") + glob.glob(f"{BASE}/structure1[0-9]/*/departments.csv")):
    slug = dfile.split("/")[-2]
    for r in csv.DictReader(open(dfile, encoding="utf-8", errors="replace")):
        r["university"] = NAMES.get(slug, r["university"].strip())
        if (r.get("department") or "").strip():
            depts[(r["university"].strip().lower(), r["department"].strip().lower())] = {
                "university": r["university"].strip(), "faculty": r["faculty"].strip(),
                "department": r["department"].strip(), "programmes": r.get("programmes", "")}
    cfile = dfile.replace("departments.csv", "courses.csv")
    if not os.path.exists(cfile): continue
    groups = collections.defaultdict(list)
    for r in csv.DictReader(open(cfile, encoding="utf-8", errors="replace")):
        r["university"] = NAMES.get(slug, r["university"].strip())
        if not (r.get("course_code") or "").strip() or r["course_code"].strip().upper() == "NONE_FOUND": continue
        groups[(r["university"].strip(), r["faculty"].strip(), r["department"].strip(), r["programme"].strip(), r.get("source_type", ""), r.get("source_url", ""))].append(r)
    for (u, f, d, prog, st, url), rows in groups.items():
        m = match_master(prog, url) if st.strip() == "ccmas" else None
        if m:
            pid, mprog, q = m; stats[f"master-{q}"] += 1
            for x in master[pid]:
                add({"university": u, "faculty": f, "department": d, "programme": mprog, "level": level(x["level"]),
                     "course_code": code(x["course_code"]), "course_title": x["course_title"], "units": x["units"],
                     "status": x["status"], "quality": f"ccmas-{q}", "source_url": NUC + x["book"] + ".pdf"})
        else:
            stats["agent-" + (st or "?")] += 1
            for x in rows:
                add({"university": u, "faculty": f, "department": d, "programme": prog, "level": level(x["level"]),
                     "course_code": code(x["course_code"]), "course_title": x["course_title"].strip(), "units": x["units"].strip(),
                     "status": x["status"].strip().upper()[:1], "quality": "ccmas-unchecked" if st.strip() == "ccmas" else (st.strip() or "webpage"), "_sem": x.get("semester", ""),
                     "source_url": url})

with open(f"{OUT}/courses.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=COLS); w.writeheader(); w.writerows(courses)
with open(f"{OUT}/departments.csv", "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=["university", "faculty", "department", "programmes", "has_courses"])
    w.writeheader()
    have = {(c["university"].lower(), c["department"].lower()) for c in courses}
    for k, v in sorted(depts.items()): w.writerow({**v, "has_courses": "yes" if k in have else "no"})

# --- report
per = collections.defaultdict(collections.Counter)
for c in courses: per[c["university"]][c["quality"]] += 1
dcount = collections.Counter(v["university"] for v in depts.values())
dwith = collections.Counter(u for (u, d) in {(c["university"], c["department"].lower()) for c in courses})
tiers = ["handbook", "webpage", "ccmas-verified", "ccmas-partial", "ccmas-parsed", "ccmas-unchecked"]
L = ["# Final load files: quality report", "",
     f"**{len(courses):,} course rows, {len(depts):,} departments, {len(dcount)} universities.** Files: `final/courses.csv`, `final/departments.csv`.", "",
     "| University | Depts | With courses | Courses | " + " | ".join(tiers) + " |", "|---|---|---|---|" + "---|" * len(tiers)]
for u in sorted(dcount, key=lambda x: -sum(per[x].values())):
    L.append(f"| {u} | {dcount[u]} | {dwith[u]} | {sum(per[u].values()):,} | " + " | ".join(f"{per[u][t]:,}" for t in tiers) + " |")
tot = collections.Counter(c["quality"] for c in courses)
L += ["", "Totals by quality: " + ", ".join(f"{t} {tot[t]:,}" for t in tiers), "",
      "Round 2 programme groups: " + ", ".join(f"{k} {v}" for k, v in sorted(stats.items())), "",
      "## Tiers",
      "- **handbook / webpage**: the university's own published list.",
      "- **ccmas-verified**: NUC CCMAS; every level's units add up to the printed total.",
      "- **ccmas-partial**: all but one level adds up.",
      "- **ccmas-parsed**: the table has no printed totals, but every code line parsed.",
      "- **ccmas-unchecked**: extracted by an agent and not re-verified. Spot-check before relying on it.",
      "", "Semester is blank for CCMAS rows: the national tables don't split by semester."]
open(f"{OUT}/QUALITY.md", "w").write("\n".join(L) + "\n")
print("\n".join(L[:40]))
