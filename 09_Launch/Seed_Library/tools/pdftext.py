"""Print the text of a PDF (or a URL to one). Usage: pdftext.py <file-or-url> [first_page] [last_page]"""
import sys, urllib.request, tempfile, os
import pdfplumber
src = sys.argv[1]
if src.startswith("http"):
    fd, path = tempfile.mkstemp(suffix=".pdf"); os.close(fd)
    req = urllib.request.Request(src, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=60) as r, open(path, "wb") as f: f.write(r.read())
    src = path
a = int(sys.argv[2]) if len(sys.argv) > 2 else 1
with pdfplumber.open(src) as pdf:
    n = len(pdf.pages); b = int(sys.argv[3]) if len(sys.argv) > 3 else min(n, a + 29)
    print(f"[{n} pages; showing {a}-{b}]")
    for i in range(a - 1, min(b, n)):
        print(f"\n--- page {i+1} ---\n" + (pdf.pages[i].extract_text() or "[no text: scanned image]"))
