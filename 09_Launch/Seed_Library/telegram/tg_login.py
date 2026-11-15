"""Log in to YOUR Telegram once. Run it yourself: ! <venv>/python tg_login.py
Your phone code and 2FA password are typed by you and never stored; only a session file stays on this Mac."""
import os, pathlib
from telethon.sync import TelegramClient
here = pathlib.Path(__file__).parent
env = dict(l.strip().split("=", 1) for l in open(here / ".env") if "=" in l and not l.startswith("#"))
with TelegramClient(str(here / "plix"), int(env["TG_API_ID"]), env["TG_API_HASH"]) as c:
    me = c.get_me(); print("Logged in as", me.first_name, "- session saved. You can close this.")
