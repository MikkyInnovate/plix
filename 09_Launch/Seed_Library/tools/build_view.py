"""Build a small browser for the final catalogue: final/view/index.html + data/<n>.json per university."""
import csv, json, re, collections, os
B = "/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library"
D = f"{B}/final/view/data"
deps = collections.defaultdict(lambda: collections.defaultdict(dict))
for r in csv.DictReader(open(f"{B}/final/departments.csv")):
    deps[r["university"]][r["faculty"] or "(faculty not stated)"].setdefault(r["department"], {"programmes": r["programmes"], "courses": []})
for r in csv.DictReader(open(f"{B}/final/courses.csv")):
    f = r["faculty"] or "(faculty not stated)"
    d = deps[r["university"]][f].setdefault(r["department"], {"programmes": r["programme"], "courses": []})
    d["courses"].append([r["programme"], r["level"], r["course_code"], r["course_title"], r["units"], r["status"], r["quality"], r["source_url"], r["semester"]])
idx = []
for i, (u, facs) in enumerate(sorted(deps.items())):
    n = sum(len(d["courses"]) for f in facs.values() for d in f.values())
    nd = sum(len(f) for f in facs.values())
    idx.append({"id": i, "name": u, "faculties": len(facs), "departments": nd, "courses": n})
    json.dump(facs, open(f"{D}/{i}.json", "w"), separators=(",", ":"))
miss = json.load(open("/private/tmp/claude-501/-Users-admin-Desktop-Personal-Projects-Plix/065f1077-c18a-4a8f-8d10-056ada6695e3/scratchpad/missing_final.json"))
json.dump({"universities": idx, "missing": miss}, open(f"{D}/index.json", "w"))
print(len(idx), "universities written")
