"""Split programme-only rows into one department row per programme.
Triggers when department is blank / 'not stated' style, or equals the faculty name. Safe on extra columns."""
import csv, glob, re, sys
pat = re.compile(r"^(B\.?\s?[A-Za-z.()]+|LL\.?B\.?|MBBS|Pharm\.?\s?D\.?|D\.?\s?P\.?T\.?|Doctor of|Bachelor of)\s*(\(Hons\)\s*)?(in\s+|of\s+)?", re.I)
n = 0
for root in sys.argv[1:]:
    for d in glob.glob(f"{root}/*/departments.csv"):
        rd = csv.DictReader(open(d, encoding="utf-8", errors="replace")); fields = rd.fieldnames; rows = list(rd)
        if not rows: continue
        out, changed = [], False
        for r in rows:
            extra = r.pop(None, None)
            if extra: r["source_url"] = ",".join([r.get("source_url") or ""] + extra).strip(","); changed = True
            dep = (r.get("department") or "").strip(); fac = (r.get("faculty") or "").strip()
            progs = [x.strip() for x in (r.get("programmes") or "").split(";") if x.strip()]
            if progs and (not dep or dep.lower().startswith(("not ", "(not", "(no")) or dep.lower() == fac.lower()):
                for p in progs:
                    rr = dict(r); rr["department"] = pat.sub("", p).strip(" .") or p; rr["programmes"] = p; out.append(rr); n += 1
                changed = True
            else: out.append(r)
        if changed:
            w = csv.DictWriter(open(d, "w", newline=""), fieldnames=fields, extrasaction="ignore"); w.writeheader(); w.writerows(out)
print("promoted", n)
