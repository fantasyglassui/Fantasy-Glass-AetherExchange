"""Verify the release build. Usage: python3 -I tools/check_release.py <extracted-package-dir>"""
import pathlib, subprocess, sys, tempfile, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUILD = [sys.executable, "-I", str(ROOT / "tools" / "build_release.py")]

def members(path):
    with zipfile.ZipFile(path) as z:
        return {i.filename: z.read(i) for i in z.infolist() if not i.is_dir()}

def main(package):
    problems = []
    venv = ROOT / "AetherExchange-Board" / ".venv" / "lib"
    venv.mkdir(parents=True, exist_ok=True); (venv / "junk.py").write_text("x = 1\n")
    try:
        problems = run_checks(package)
    finally:
        import shutil; shutil.rmtree(venv.parent)
    print("\n".join(problems) if problems else "OK (4 archives match the 7.0.0 package; mismatched version refused; local environment left out)")
    return 1 if problems else 0

def run_checks(package):
    problems = []
    with tempfile.TemporaryDirectory() as out:
        run = subprocess.run(BUILD + ["--version", "7.0.0", "--out", out], capture_output=True, text=True)
        if run.returncode != 0:
            print("build failed:", run.stderr.strip() or run.stdout.strip()); return 1
        ref = pathlib.Path(package) / "Release ZIPs"
        for built, original, skip in (
            ("AetherExchange-7.0.0.zip", "AetherExchange-7.0.0.zip", ()),
            ("AetherExchange-Board-7.0.0.zip", "AetherExchange-Board-7.0.0.zip", ("BOT-SETUP.md", ".env.example", "start-bot.py", "Bot.py", "setup-bot.cmd", "start-bot.cmd")),
            ("AetherExchange-QA-7.0.0.zip", "AetherExchange-7.0.0-QA.zip", ()),
            ("AetherExchange-Discord-7.0.0-source.zip", "AetherExchange-Discord-7.0.0.zip", ()),
        ):
            path = pathlib.Path(out) / built
            if not path.is_file():
                problems.append(f"not built: {built}"); continue
            got = {k: v for k, v in members(path).items() if not k.endswith(skip)}
            want = {k: v for k, v in members(ref / original).items() if not k.endswith((".exe", "SHA256.txt") + skip)}
            got = {k: v for k, v in got.items() if not k.endswith("SHA256.txt")}
            if got.keys() != want.keys():
                problems.append(f"{built}: names differ: {sorted(got.keys() ^ want.keys())[:6]}")
            elif got != want:
                problems.append(f"{built}: contents differ: {[k for k in got if got[k] != want[k]][:6]}")
            if any(n.endswith((".exe", ".env", ".sqlite3")) for n in members(path)):
                problems.append(f"{built}: contains a file that must not ship")
        bad = subprocess.run(BUILD + ["--version", "7.0.1", "--out", out], capture_output=True, text=True)
        if bad.returncode == 0:
            problems.append("a version that differs from the toc was accepted")
        elif "7.0.1" not in (bad.stderr + bad.stdout):
            problems.append("version mismatch message does not name the version")
    return problems

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
