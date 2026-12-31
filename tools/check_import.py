"""Verify the imported 7.0.0 sources are byte-identical to the package and nothing private is tracked.
Usage: python3 -I tools/check_import.py <extracted-package-dir>"""
import hashlib, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FOLDERS = ("AetherExchange/", "AetherExchange-Board/", "AetherExchange-Discord/", "AetherExchange-QA/")
NOT_TRACKED = (".exe", ".sqlite3", ".env")

def main(package):
    problems, checked = [], 0
    for line in (pathlib.Path(package) / "SHA256SUMS.txt").read_text(encoding="utf-8").splitlines():
        digest, _, rel = line.partition("  ")
        if not rel.startswith(FOLDERS) or rel.endswith(".exe"):
            continue
        path = ROOT / rel
        if not path.is_file():
            problems.append(f"missing: {rel}")
        elif hashlib.sha256(path.read_bytes()).hexdigest() != digest.lower():
            problems.append(f"changed: {rel}")
        checked += 1
    tracked = subprocess.run(["git", "-C", str(ROOT), "ls-files"], capture_output=True, text=True, check=True).stdout.splitlines()
    problems += [f"must not be tracked: {t}" for t in tracked if t.endswith(NOT_TRACKED)]
    for name in ("README.md", "CHANGELOG.md", "LICENSE", ".gitignore"):
        if not (ROOT / name).is_file():
            problems.append(f"missing: {name}")
    if checked < 100:
        problems.append(f"only {checked} package files matched; expected over 100")
    print("\n".join(problems) if problems else f"OK ({checked} files identical)")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
