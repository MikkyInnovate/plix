import sys, pdfplumber
src, dst = sys.argv[1], sys.argv[2]
with pdfplumber.open(src) as pdf, open(dst, "w") as out:
    for i, p in enumerate(pdf.pages, 1):
        out.write(f"\n=== PAGE {i} ===\n" + (p.extract_text() or "") + "\n")
