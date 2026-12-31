"""Verify the bot launcher refuses bad settings plainly and hands good ones to Bot.py.
Usage: python3 -I tools/check_bot_start.py"""
import os, pathlib, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
LAUNCHER = ROOT / "AetherExchange-Board" / "start-bot.py"
KEYS = ("AEX_BOT_TOKEN", "AEX_GUILD_ID", "AEX_ROLE_ID", "AEX_BOARD_DB")
STUB = 'import os\nprint("STUB BOT", os.environ["AEX_GUILD_ID"], os.environ["AEX_ROLE_ID"], len(os.environ["AEX_BOT_TOKEN"]))\n'

def run(env_file=None, stub=STUB, **env):
    with tempfile.TemporaryDirectory() as d:
        shutil.copy(LAUNCHER, d)
        pathlib.Path(d, "Bot.py").write_text(stub)          # stand-in so no real connection is attempted
        if env_file is not None:
            pathlib.Path(d, ".env").write_bytes(env_file if isinstance(env_file, bytes) else env_file.encode())
        clean = {k: v for k, v in os.environ.items() if k not in KEYS}
        r = subprocess.run([sys.executable, "-S", "-B", "start-bot.py"], cwd=d, env={**clean, **env}, capture_output=True, text=True)
        return r.returncode, r.stdout + r.stderr

def main():
    if not LAUNCHER.is_file():
        print("missing: AetherExchange-Board/start-bot.py"); return 1
    cases, problems = [], []
    def expect(name, result, code, *texts, absent=()):
        got_code, out = result
        ok = got_code == code and all(t in out for t in texts) and not any(t in out for t in absent)
        cases.append(name)
        if not ok:
            problems.append(f"FAIL {name}: exit {got_code}, output: {out.strip()[:300]}")
    expect("nothing set", run(), 2, "Missing: AEX_BOT_TOKEN", "Missing: AEX_GUILD_ID", "Missing: AEX_ROLE_ID", absent=("Traceback",))
    expect("template copied with blanks", run("AEX_BOT_TOKEN=\nAEX_GUILD_ID=\nAEX_ROLE_ID=\n"), 2, "Missing: AEX_BOT_TOKEN", absent=("Traceback",))
    expect("id is not a number", run(AEX_BOT_TOKEN="t0ken-value", AEX_GUILD_ID="abc", AEX_ROLE_ID="99"), 2, "AEX_GUILD_ID must be a number", absent=("Traceback", "t0ken-value"))
    expect("settings file is used", run('# comment\nAEX_BOT_TOKEN="t0ken-value"\nAEX_GUILD_ID = 1234\nAEX_ROLE_ID=99\n'), 0, "STUB BOT 1234 99 11", absent=("t0ken-value",))
    expect("environment beats the file", run("AEX_BOT_TOKEN=x\nAEX_GUILD_ID=1\nAEX_ROLE_ID=2\n", AEX_GUILD_ID="777"), 0, "STUB BOT 777 2 1")
    expect("file saved by Notepad with a byte order mark", run(b"\xef\xbb\xbfAEX_BOT_TOKEN=x\r\nAEX_GUILD_ID=1\r\nAEX_ROLE_ID=2\r\n"), 0, "STUB BOT 1 2 1")
    expect("discord.py not installed", run("AEX_BOT_TOKEN=x\nAEX_GUILD_ID=1\nAEX_ROLE_ID=2\n", stub="import discord\n"), 2,
           "discord.py is not installed", absent=("Traceback",))
    example = (ROOT / "AetherExchange-Board" / ".env.example")
    if not example.is_file():
        problems.append("missing: .env.example")
    else:
        expect("the shipped template is refused until filled in", run(example.read_text()), 2, "Missing: AEX_BOT_TOKEN", absent=("Traceback",))
    print("\n".join(problems) if problems else f"OK ({len(cases)} launcher cases)")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(main())
