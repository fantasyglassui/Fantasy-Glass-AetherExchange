"""Verify the CurseForge listing kit. Usage: python3 -I tools/check_curseforge.py"""
import pathlib, re, struct, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KIT = ROOT / "curseforge"
IMAGES = {"logo.png": (512, 512), "banner.png": (1920, 480), "feature-1.png": (1280, 720), "feature-2.png": (1280, 720),
          "feature-3.png": (1280, 720), "feature-4.png": (1280, 720)}
MUST_SAY = ("Interface 16001", "/aex", "All rights reserved", "Not affiliated with or endorsed by Blizzard")
MUST_NOT = ("tested in game", "verified in game", "screenshot of 7.0", "lorem", "TODO", "flags any difference", "Both players need the add-on")

def png_size(path):
    data = path.read_bytes()[:24]
    return struct.unpack(">II", data[16:24]) if data[:8] == b"\x89PNG\r\n\x1a\n" else None

def main():
    problems = []
    for name, size in IMAGES.items():
        path = KIT / name
        if not path.is_file(): problems.append(f"missing: curseforge/{name}")
        elif png_size(path) != size: problems.append(f"{name}: is {png_size(path)}, must be {size}")
        elif path.stat().st_size > 2_000_000: problems.append(f"{name}: over 2 MB")
    texts = {}
    for name in ("summary.txt", "description.md", "changelog-7.0.0.md", "project-fields.md"):
        path = KIT / name
        if not path.is_file(): problems.append(f"missing: curseforge/{name}")
        else: texts[name] = path.read_text(encoding="utf-8")
    summary = texts.get("summary.txt", "").strip()
    if summary and not 60 <= len(summary) <= 250: problems.append(f"summary.txt: {len(summary)} characters, must be 60-250")
    if "\n" in summary: problems.append("summary.txt: must be one line")
    desc = texts.get("description.md", "")
    for phrase in MUST_SAY:
        if desc and phrase not in desc: problems.append(f"description.md: must mention '{phrase}'")
    for name, text in texts.items():
        for phrase in MUST_NOT:
            if phrase.lower() in text.lower(): problems.append(f"{name}: contains '{phrase}'")
    if desc and len(desc) < 1500: problems.append("description.md: too short to be the full listing")
    for url in re.findall(r"\]\((https?://[^)\s]+)\)", desc):
        if "exchange.fantasyglassui.com" not in url and "github.com/fantasyglassui/Fantasy-Glass-AetherExchange" not in url \
           and "raw.githubusercontent.com/fantasyglassui/Fantasy-Glass-AetherExchange/" not in url and "discord.gg/qeSMwQWyPR" not in url and "fantasyglassui.com" not in url and "curseforge.com" not in url:
            problems.append(f"description.md: unexpected link {url}")
    art = (ROOT / "tools" / "make_curseforge_art.py").read_text(encoding="utf-8")
    banner = art[art.index('"curseforge/banner.png"'):art.index('"curseforge/feature-1.png"')]
    if "LABEL" not in banner: problems.append("banner.png: the drawn window must carry the illustration label")
    print("\n".join(problems) if problems else f"OK ({len(IMAGES)} images, {len(texts)} texts, summary {len(summary)} characters)")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(main())
