"""Start the AetherExchange Discord lookup bot.

Reads settings from a .env file beside this script (if there is one) and from the
environment, checks them, then runs Bot.py unchanged. The environment wins over the file.
Usage: python -B start-bot.py
"""
import os, pathlib, runpy, sys

HERE = pathlib.Path(__file__).resolve().parent
REQUIRED = ("AEX_BOT_TOKEN", "AEX_GUILD_ID", "AEX_ROLE_ID")
NUMERIC = ("AEX_GUILD_ID", "AEX_ROLE_ID")

def read_settings(path):
    settings = {}
    if path.is_file():
        for line in path.read_text(encoding="utf-8-sig", errors="replace").splitlines():   # utf-8-sig: Notepad may add a byte order mark
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                key, _, value = line.partition("=")
                settings[key.strip()] = value.strip().strip('"').strip("'")
    return settings

def main():
    for key, value in read_settings(HERE / ".env").items():
        if value and not os.environ.get(key):
            os.environ[key] = value
    problems = [f"Missing: {key}" for key in REQUIRED if not os.environ.get(key, "").strip()]
    problems += [f"{key} must be a number (a Discord ID, digits only)" for key in NUMERIC
                 if os.environ.get(key, "").strip() and not os.environ[key].strip().isdigit()]
    if problems:
        print("\n".join(problems))
        print("Fill these in .env beside start-bot.py (copy .env.example), or set them in the host environment. See BOT-SETUP.md.")
        return 2
    sys.path.insert(0, str(HERE))
    os.chdir(HERE)
    try:
        runpy.run_path(str(HERE / "Bot.py"), run_name="__main__")
    except ModuleNotFoundError as missing:
        if missing.name != "discord":
            raise
        print("discord.py is not installed. Run: python -m pip install -r requirements-bot.txt")
        return 2
    return 0

if __name__ == "__main__":
    sys.exit(main())
