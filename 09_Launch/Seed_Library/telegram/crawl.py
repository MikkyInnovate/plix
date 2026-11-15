"""Walk @slideconnect_bot 100 level + Practice Questions, download every document (not banner images).
Slow: one press at a time, waits for replies to settle. Writes files to OUT and a TSV log."""
import pathlib, asyncio, hashlib, json, re, time
from telethon import TelegramClient
here = pathlib.Path("/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library/telegram")
env = dict(l.strip().split("=", 1) for l in open(here / ".env") if "=" in l and not l.startswith("#"))
BOT = "slideconnect_bot"
OUT = pathlib.Path("/private/tmp/claude-501/-Users-admin-Desktop-Personal-Projects-Plix/065f1077-c18a-4a8f-8d10-056ada6695e3/scratchpad/tg_dl"); OUT.mkdir(exist_ok=True)
LOG = OUT.parent / "tg" / "crawl_log.jsonl"
SKIP = {"Go Back", "UPDATE 🔜", "FEEDBACK", "Textbooks 📚", "200 level 🎚️", "300 level 🎚️"}
seen_sha = set()
if LOG.exists():
    for l in open(LOG):
        r = json.loads(l); seen_sha.add(r.get("sha256"))

async def press(c, text):
    last = (await c.get_messages(BOT, limit=1))[0].id
    await c.send_message(BOT, text)
    got, quiet, t0 = [], 0, time.time()
    await asyncio.sleep(4)
    while time.time() - t0 < 60:
        new = [m for m in await c.get_messages(BOT, min_id=last, limit=100) if not m.out]
        if len(new) == len(got) and new: quiet += 1
        else: quiet = 0
        got = new
        if quiet >= 2: break
        await asyncio.sleep(3)
    got = list(reversed(got))
    btns = None
    for m in got:
        if m.buttons: btns = [b.text for row in m.buttons for b in row]
    return got, btns

async def save(c, msgs, path):
    for m in msgs:
        if not m.file or (m.file.mime_type or "").startswith("image/"): continue
        name = m.file.name or f"file{m.id}{m.file.ext or ''}"
        tmp = OUT / f"_tmp_{m.id}"
        tmp = pathlib.Path(await c.download_media(m, file=str(tmp)))
        data = tmp.read_bytes(); sha = hashlib.sha256(data).hexdigest()
        if sha in seen_sha: tmp.unlink(); print("   dup", name); continue
        safe = re.sub(r"[^A-Za-z0-9._-]+", "_", name)[:80]
        dest = OUT / f"{sha[:8]}_{safe}"; tmp.rename(dest); seen_sha.add(sha)
        rec = {"path": path, "name": name, "file": str(dest), "sha256": sha, "bytes": len(data), "mime": m.file.mime_type, "msg_id": m.id}
        open(LOG, "a").write(json.dumps(rec) + "\n"); print("   saved", name, len(data)//1024, "KB")
        await asyncio.sleep(2)

async def goto(c, path):
    _, nb = await press(c, "/start")
    for p in path: _, nb = await press(c, p)
    return nb

async def walk(c, path, buttons, depth):
    """Precondition: the bot is showing `buttons` (the menu at `path`)."""
    for b in buttons:
        if b in SKIP: continue
        msgs, nb = await press(c, b)
        nfiles = sum(1 for m in msgs if m.file and not (m.file.mime_type or '').startswith('image/'))
        print("  " * depth + f"> {' / '.join(path + [b])}: {nfiles} files", flush=True)
        await save(c, msgs, path + [b])
        if nb and set(nb) != set(buttons) and depth < 5:
            await walk(c, path + [b], nb, depth + 1)
            _, back = await press(c, "Go Back")
            if not back or set(back) != set(buttons):
                print("  " * depth + "  (lost, replaying path)", flush=True)
                await goto(c, path)

async def main():
    async with TelegramClient(str(here / "plix"), int(env["TG_API_ID"]), env["TG_API_HASH"], flood_sleep_threshold=300) as c:
        top = await goto(c, [])
        await walk(c, [], [b for b in top if b in ("Practice Questions", "100 level 🎚️")], 0)
        print("CRAWL DONE")
asyncio.run(main())
