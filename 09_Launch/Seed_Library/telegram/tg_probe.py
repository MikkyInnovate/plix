"""Send one message to the bot and print the reply text + buttons (no downloads)."""
import sys, pathlib, asyncio
from telethon import TelegramClient
here = pathlib.Path(__file__).parent
env = dict(l.strip().split("=", 1) for l in open(here / ".env") if "=" in l and not l.startswith("#"))
BOT = "slideconnect_bot"
async def main(text):
    async with TelegramClient(str(here / "plix"), int(env["TG_API_ID"]), env["TG_API_HASH"]) as c:
        await c.send_message(BOT, text); await asyncio.sleep(6)
        for m in reversed(await c.get_messages(BOT, limit=6)):
            who = "BOT" if m.sender_id != (await c.get_me()).id else "ME"
            f = f" [file: {m.file.name or m.file.mime_type}, {m.file.size} B]" if m.file else ""
            print(f"--- {who}: {(m.text or '')[:600]}{f}")
            if m.buttons: print("    buttons:", [[b.text for b in row] for row in m.buttons])
asyncio.run(main(sys.argv[1] if len(sys.argv) > 1 else "/start"))
