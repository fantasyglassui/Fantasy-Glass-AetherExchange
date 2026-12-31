"""Build the release archives. Usage: python3 tools/build_release.py --version 7.0.0 --out dist/"""
import argparse, pathlib, re, sys, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
ARCHIVES = (  # (source folder, archive name)
    ("AetherExchange", "AetherExchange-{v}.zip"),
    ("AetherExchange-Board", "AetherExchange-Board-{v}.zip"),
    ("AetherExchange-QA", "AetherExchange-QA-{v}.zip"),
    ("AetherExchange-Discord", "AetherExchange-Discord-{v}-source.zip"),
)
NEVER = (".exe", ".env", ".sqlite3", ".pyc")

def toc_version():
    toc = (ROOT / "AetherExchange" / "AetherExchange.toc").read_text(encoding="utf-8")
    return re.search(r"^## Version:\s*(\S+)", toc, re.M).group(1)

def build(folder, target):
    files = sorted(p for p in (ROOT / folder).rglob("*") if p.is_file() and not p.name.endswith(NEVER) and not {"__pycache__", ".venv", "venv"} & set(p.parts))
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in files:
            info = zipfile.ZipInfo(p.relative_to(ROOT).as_posix(), date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type, info.external_attr = zipfile.ZIP_DEFLATED, 0o644 << 16
            z.writestr(info, p.read_bytes())
    return len(files)

def main():
    args = argparse.ArgumentParser()
    args.add_argument("--version", required=True)
    args.add_argument("--out", required=True)
    a = args.parse_args()
    version = a.version.removeprefix("v")
    if version != toc_version():
        sys.exit(f"Version {version} does not match AetherExchange.toc ({toc_version()}). Update the toc or the tag.")
    out = pathlib.Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    for folder, name in ARCHIVES:
        target = out / name.format(v=version)
        print(f"{target.name}: {build(folder, target)} files")

if __name__ == "__main__":
    main()
