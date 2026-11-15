# Brief: find sources of OAU study materials (research only, no downloads)

Plix is a free study app for Nigerian students. We are filling its library for **Obafemi Awolowo University (OAU), Ile-Ife** first. We want **past questions** (exam papers) and **student-made notes/summaries**. We do NOT want textbooks, lecturer slides/handouts, or paid material (legal rule).

Your job: find places where OAU materials exist online, and report them. **Do not download files.** Open pages only to confirm what is there.

For each source write one row in your output file (markdown table):
| Source name | URL | Type (official site / student association / blog / Telegram / WhatsApp / Drive / app / other) | What it has (past questions? notes? which courses/levels, rough count) | Access (open / login / paid / request-by-message) | Reuse signals (terms, robots.txt AI or crawler blocks, "free to share" notes, copyright notices) | Owner/contact if shown | Verdict: USE (clearly free/shared by students or official), ASK (need owner permission), SKIP (paid, pirated textbooks, blocked, hacked) |

Rules:
- Never fabricate. Every row must come from a page you opened or a search result you can cite (give the URL).
- Check robots.txt of any site you'd recommend (WebFetch https://<site>/robots.txt) and note AI/crawler blocks.
- Don't follow spam/casino links. Don't log in anywhere.
- Already known, don't repeat: 9jabaz.ng (blocks ClaudeBot, hosts pirated textbooks → SKIP), @slideconnect_bot on Telegram (being tested).
- Budget: about 25 page opens / searches. Load tools with ToolSearch "select:WebFetch,WebSearch".
- Final message: under 8 lines — how many sources, the top 3 USE/ASK ones and why.
