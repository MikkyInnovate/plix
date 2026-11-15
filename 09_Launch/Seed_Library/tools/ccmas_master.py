#!/usr/bin/env python3
"""Extract CCMAS 'Global Course Structure' tables into the shared cache and build unical courses.csv.

Reads the cached per-book text in ccmas/txt (page-marked), finds each programme's
Global Course Structure body table (matched to its TOC entry by order), parses the
course rows, checks each level's unit sum against the table's printed Total, and writes:
  ccmas/out/<book>__<programme-slug>.csv   (shared cache, header per brief)
  structure2/unical/courses.csv
"""
import re, os, csv, glob, sys, collections

BASE = "/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library"
TXT = f"{BASE}/ccmas/txt"
OUT = f"{BASE}/ccmas/out"




ROW = re.compile(r"^\*?\s?([A-Z]{2,5})\s?(\d{3}[A-Z]?)\s+(?:(.+?)\s+)?(\d{1,2})\s+([A-Za-z\u0400-\u04FF])\b")
TOTAL = re.compile(r"^Total\s*:?\s*(\d+)\b", re.I)
LEVEL = re.compile(r"^(\d{3})\s*Level\b|^Level\s*(\d{3})\b", re.I)
LEADER = re.compile(r"^(.*?)\s*[.\-]{4,}\s*(\d+)?\s*$")
FOOTER = re.compile(r"^[A-Za-z &]+\s\d{1,3}\s*(New|Old)?$")
HEADER = re.compile(r"^(Course Code|Course Title)", re.I)
STRAY = re.compile(r"^(Sciences|Engineering|Computing|Arts|Education|Law|Medicine|Pharmacy|Agriculture|Environmental|Social|Administration|Management|Communication|Allied|Basic|Dentistry|Veterinary|Architecture|Technology|Sciences New)$", re.I)


def pages_of(stem):
    raw = open(f"{TXT}/{stem}.txt", encoding="utf-8", errors="replace").read()
    parts = re.split(r"^=== PAGE (\d+) ===\s*$", raw, flags=re.M)
    lines = []
    for i in range(1, len(parts), 2):
        pg = int(parts[i])
        for ln in parts[i + 1].splitlines():
            lines.append((pg, ln.strip()))
    return lines


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def backward_title(lines, i):
    for j in range(i - 1, max(-1, i - 700), -1):
        ln = lines[j][1]
        if (len(ln) < 90 and re.match(r"^(B[.\s]|LL\.|Bachelor|Doctor|MBBS)", ln)
                and not LEADER.match(ln)
                and not re.search(r"Admission|Minimum|Standard|Requirement|Overview|Philosophy|Objective|Unique|Employab|Preamble|Preface", ln)):
            return ln
    return None


def parse_book(stem):
    lines = pages_of(stem)
    # TOC: programme headings and GCS leader lines, in order
    toc_progs = []
    cur = None
    for pg, ln in lines:
        m = LEADER.match(ln)
        if not m:
            continue
        label = m.group(1).strip()
        if label.startswith("Global Course Structure"):
            toc_progs.append(cur)
        elif re.match(r"^(B[.\s]|LL\.|LL\s|Bachelor|MBBS|Doctor)", label) and not re.search(
                r"Admission|Minimum|Standard|Requirement|Overview|Philosophy", label):
            cur = label
    # body GCS headings
    body_idx = [i for i, (pg, ln) in enumerate(lines) if re.match(r"^Global Course Structure\s*(\(|:|$)", ln)]
    if len(body_idx) != len(toc_progs):
        print(f"WARN {stem}: TOC GCS {len(toc_progs)} vs body {len(body_idx)}", file=sys.stderr)
    programmes = {}
    stray_counter = collections.Counter()
    for k, i in enumerate(body_idx):
        prog = backward_title(lines, i)
        if prog and prog.startswith("B. Pharm. degree"):
            prog = "Bachelor of Pharmacy (B. Pharm.)"
        if prog is None:
            print(f"WARN {stem}: no title before GCS body #{k}", file=sys.stderr)
            continue
        rows, totals_ok, level, pending, unmatched = [], [], None, [], []
        cur_rows = []
        prev_was_row = False
        j = i + 1
        while j < len(lines) and j < i + 400:
            pg, ln = lines[j]
            j += 1
            if not ln:
                continue
            if ln.startswith("Course Contents") or ln.startswith("Minimum Academic") or ln == "Global Course Structure":
                break
            lm = LEVEL.match(ln)
            if lm:
                level = lm.group(1) or lm.group(2)
                prev_was_row = False
                continue
            tm = TOTAL.match(ln)
            if tm:
                if level is None or len(re.findall(r"\d+", ln)) > 2:
                    cur_rows = []; continue   # summary table, not a level total
                want = int(tm.group(1))
                got = sum(int(r["units"]) for r in cur_rows)
                core = sum(int(r["units"]) for r in cur_rows if r["status"] != "E")
                totals_ok.append((level, want, got, want == got or want == core or (core <= want <= got)))
                cur_rows = []
                prev_was_row = False
                continue
            rm = ROW.match(ln)
            if not rm and re.match(r"^\*?\s?[A-Z]{2,5}\s?\d{3}", ln) and j < len(lines):
                nxt = lines[j][1]
                if nxt and not re.match(r"^\*?\s?[A-Z]{2,5}\s?\d{3}", nxt):
                    rm = ROW.match(ln + " " + nxt)
                    if rm: j += 1
            if rm:
                r = {"programme": prog, "level": level or "", "semester": "",
                     "course_code": f"{rm.group(1)} {rm.group(2)}",
                     "course_title": re.sub(r"\s+", " ", rm.group(3) or "").strip(),
                     "units": rm.group(4), "status": {"С": "C", "Е": "E"}.get(rm.group(5), rm.group(5)).upper(), "page": str(pg)}
                rows.append(r)
                cur_rows.append(r)
                prev_was_row = True
                continue
            if re.match(r"^[A-Z]{2,5}\s?\d{3}", ln):
                unmatched.append(f"p{pg}: {ln}")
            if HEADER.match(ln) or FOOTER.match(ln) or STRAY.match(ln):
                stray_counter[ln] += 1
                prev_was_row = False
                continue
            if prev_was_row and rows:
                # wrapped title continuation
                rows[-1]["course_title"] = (rows[-1]["course_title"] + " " + ln).strip()
                continue
            stray_counter[ln] += 1
            prev_was_row = False
        programmes.setdefault(prog, {"rows": [], "totals": [], "unmatched": []})
        programmes[prog]["rows"] += rows
        programmes[prog]["totals"] += totals_ok
        programmes[prog]["unmatched"] += unmatched
    return programmes, stray_counter


def verified(data):
    levels = {r["level"] for r in data["rows"] if r["level"]}
    return (len(levels) >= 3 and len(data["totals"]) >= len(levels)
            and all(t[3] for t in data["totals"]) and not data["unmatched"])


def write_cache(stem, prog, data):
    fn = f"{OUT}/{stem}__{slug(prog)}.csv"
    if os.path.exists(fn):
        return fn
    with open(fn, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["programme", "level", "semester", "course_code", "course_title", "units", "status", "page"])
        for r in data["rows"]:
            w.writerow([r["programme"], r["level"], r["semester"], r["course_code"],
                        r["course_title"], r["units"], r["status"], r["page"]])
    return fn



def main():
    M = f"{BASE}/ccmas/master"; os.makedirs(M, exist_ok=True)
    prog_rows, course_rows = [], []
    for pdf in sorted(glob.glob(f"{BASE}/ccmas/pdf/*.pdf")):
        stem = os.path.basename(pdf)[:-4]
        progs, _ = parse_book(stem)
        for prog, d in progs.items():
            if not d["rows"]: continue
            levels = sorted({r["level"] for r in d["rows"] if r["level"]})
            ok = sum(t[3] for t in d["totals"]); n = len(d["totals"])
            status = ("verified" if verified(d) else
                      "partial" if ok and ok >= n - 1 and len(levels) >= 3 else
                      "parsed" if n == 0 and not d["unmatched"] and len(levels) >= 3 else "unverified")
            pid = f"{stem}__{slug(prog)}"
            prog_rows.append([pid, stem, prog, status, len(d["rows"]), " ".join(levels), f"{ok}/{n}", len(d["unmatched"])])
            for r in d["rows"]:
                course_rows.append([pid, stem, prog, status, r["level"], r["course_code"], r["course_title"], r["units"], r["status"], r["page"]])
    with open(f"{M}/programmes.csv", "w", newline="") as f:
        w = csv.writer(f); w.writerow(["programme_id","book","programme","quality","rows","levels","totals_ok","unparsed_lines"]); w.writerows(prog_rows)
    with open(f"{M}/courses.csv", "w", newline="") as f:
        w = csv.writer(f); w.writerow(["programme_id","book","programme","quality","level","course_code","course_title","units","status","page"]); w.writerows(course_rows)
    c = collections.Counter(p[3] for p in prog_rows)
    print("programmes:", len(prog_rows), dict(c), "course rows:", len(course_rows))
    for b in sorted({p[1] for p in prog_rows}):
        cc = collections.Counter(p[3] for p in prog_rows if p[1] == b); print(f"  {b[:40]:40} {dict(cc)}")


if __name__ == "__main__":
    main()
