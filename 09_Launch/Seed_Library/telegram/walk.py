"""Press menu buttons (send text) one at a time, print only NEW bot replies: text, file names, buttons. No downloads."""
import sys, pathlib, asyncio
from telethon import TelegramClient
here = pathlib.Path("/Users/admin/Desktop/Personal Projects/Plix/09_Launch/Seed_Library/telegram")
env = dict(l.strip().split("=", 1) for l in open(here / ".env") if "=" in l and not l.startswith("#"))
BOT = "slideconnect_bot"
async def main(presses):
    async with TelegramClient(str(here / "plix"), int(env["TG_API_ID"]), env["TG_API_HASH"]) as c:
        for p in presses:
            last = (await c.get_messages(BOT, limit=1))[0].id
            await c.send_message(BOT, p); await asyncio.sleep(7)
            new = [m for m in await c.get_messages(BOT, min_id=last, limit=60) if not m.out]
            print(f"\n=== pressed: {p}  ({len(new)} replies)")
            btns = None
            for m in reversed(new):
                if m.file: print(f"  file: {m.file.name or m.file.mime_type}  {m.file.size//1024} KB")
                elif m.text: print("  text:", m.text[:300].replace("\n", " / "))
                if m.buttons: btns = [b.text for row in m.buttons for b in row]
            if btns: print("  buttons:", btns)
asyncio.run(main(sys.argv[1:]))
