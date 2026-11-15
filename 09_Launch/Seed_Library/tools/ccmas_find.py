"""Search the NUC CCMAS books. Usage: ccmas_find.py "<word or phrase>" [book-filter]
Prints book, page and matching line (max 40 hits). Caches text in ccmas/txt/ on first use.
Then read pages with pdftext.py <ccmas/pdf/BOOK.pdf> <first> <last>."""
import sys, os, glob, re, pdfplumber
BASE = os.path.join(os.path.dirname(__file__), "..", "ccmas")
q = sys.argv[1].lower(); flt = (sys.argv[2].lower() if len(sys.argv) > 2 else "")
os.makedirs(os.path.join(BASE, "txt"), exist_ok=True)
hits = 0
for pdf in sorted(glob.glob(os.path.join(BASE, "pdf", "*.pdf"))):
    name = os.path.basename(pdf)[:-4]
    if flt and flt not in name.lower(): continue
    txt = os.path.join(BASE, "txt", name + ".txt")
    if not os.path.exists(txt):
        tmp = txt + f".{os.getpid()}.tmp"
        with pdfplumber.open(pdf) as d, open(tmp, "w") as o:
            for i, p in enumerate(d.pages, 1): o.write(f"\f{i}\n{p.extract_text() or ''}\n")
        os.replace(tmp, txt)
    raw = open(txt).read()
    if "=== PAGE " in raw:
        parts = re.split(r"\n?=== PAGE (\d+) ===\n", raw)[1:]
        chunks = [(parts[i], parts[i+1]) for i in range(0, len(parts), 2)]
    else:
        chunks = [c.partition("\n")[::2] for c in raw.split("\f")[1:]]
    for pg, body in chunks:
        for line in body.splitlines():
            if q in line.lower():
                print(f"{name} | p{pg} | {line.strip()[:140]}"); hits += 1
                if hits >= 40: sys.exit()
print(f"[{hits} hits]")
