"""Verify the website before it is published. Usage: python3 -I tools/check_site.py"""
import pathlib, re, sys
from html.parser import HTMLParser

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = pathlib.Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / "site"   # optional: check a copy
PAGES = ("index.html", "features.html", "install.html", "companions.html", "changelog.html", "privacy.html", "404.html")
HOME, DISCORD = "https://fantasyglassui.com/", "https://discord.gg/qeSMwQWyPR"
REPO = "https://github.com/fantasyglassui/Fantasy-Glass-AetherExchange"
RELEASES = REPO + "/releases/latest"
DISCLAIMER = "Not affiliated with or endorsed by Blizzard Entertainment."
FORBIDDEN = ("tested in game", "verified in game", "lorem", "TODO",
             # claims the add-on's own guide does not support
             "flags any difference", "Nothing is shared until you list it", "before anything is sent",
             "no other services", "run a reverse auction, and")
PRIVACY_MUST_SAY = ("AetherXNet", "even with the window closed", "Other compatible add-ons")

class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.refs, self.links, self.ids, self.title, self.desc, self.text = [], [], set(), "", "", []
        self.download_links, self.figures, self._fig, self._in_title, self._cap = [], [], None, False, False
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a: self.ids.add(a["id"])
        if tag == "title": self._in_title = True
        if tag == "meta" and a.get("name") == "description": self.desc = a.get("content", "")
        for key in ("href", "src"):
            if a.get(key): self.refs.append(a[key])
        if tag == "a" and a.get("href"):
            self.links.append(a["href"])
            if a.get("data-link") == "download": self.download_links.append(a["href"])
        if tag == "figure": self._fig = {"imgs": [], "caption": ""}
        if tag == "img":
            if not a.get("alt") and a.get("alt") != "": self.refs.append("MISSING-ALT:" + a.get("src", ""))
            if self._fig is not None: self._fig["imgs"].append(a.get("src", ""))
            else: self.figures.append({"imgs": [a.get("src", "")], "caption": ""})
        if tag == "figcaption": self._cap = True
    def handle_endtag(self, tag):
        if tag == "title": self._in_title = False
        if tag == "figcaption": self._cap = False
        if tag == "figure" and self._fig is not None: self.figures.append(self._fig); self._fig = None
    def handle_data(self, data):
        if self._in_title: self.title += data
        if self._cap and self._fig is not None: self._fig["caption"] += data
        self.text.append(data)

def main():
    problems = []
    cname = SITE / "CNAME"
    if not cname.is_file() or cname.read_text() not in ("exchange.fantasyglassui.com", "exchange.fantasyglassui.com\n"):
        problems.append("CNAME must contain exactly exchange.fantasyglassui.com")
    for extra in ("site.css", "links.js", "logo.svg", ".nojekyll"):
        if not (SITE / extra).is_file(): problems.append(f"missing: site/{extra}")
    parsed = {}
    for name in PAGES:
        path = SITE / name
        if not path.is_file():
            problems.append(f"missing: site/{name}"); continue
        raw = path.read_text(encoding="utf-8")
        page = Page(); page.feed(raw); parsed[name] = page
        text = re.sub(r"\s+", " ", " ".join(page.text))
        if not page.title.strip(): problems.append(f"{name}: no <title>")
        if not 50 <= len(page.desc) <= 170: problems.append(f"{name}: description should be 50-170 characters, is {len(page.desc)}")
        if DISCLAIMER not in text: problems.append(f"{name}: footer disclaimer missing")
        if 'name="viewport"' not in raw: problems.append(f"{name}: no viewport meta")
        for bad in FORBIDDEN:
            if bad.lower() in raw.lower(): problems.append(f"{name}: contains '{bad}'")
        for ref in page.refs:
            if ref.startswith("MISSING-ALT:"):
                problems.append(f"{name}: image without alt: {ref[12:]}"); continue
            if re.match(r"^(https?:|mailto:|data:|#)", ref): continue
            target, _, frag = ref.partition("#")
            file = SITE / (target.lstrip("/") or ("index.html" if target.startswith("/") else name))   # /x is from the site root
            if file.is_dir(): file = file / "index.html"
            if not file.is_file(): problems.append(f"{name}: broken link {ref}")
        for href in page.download_links:   # in the HTML itself, downloads lead to the GitHub release, which works before and after approval
            if href != RELEASES: problems.append(f"{name}: download link must be the GitHub latest release until CurseForge is live, is {href}")
        for fig in page.figures:           # an old capture must say which version it shows
            for src in fig["imgs"]:
                m = re.search(r"(\d+\.\d+\.\d+)", src)
                if m and m.group(1) not in fig["caption"]:
                    problems.append(f"{name}: {src} is an old capture; its caption must name version {m.group(1)}")
    for name, page in parsed.items():      # anchors that point into another page must exist there
        for ref in page.refs:
            if re.match(r"^(https?:|mailto:|data:)", ref) or "#" not in ref: continue
            target, _, frag = ref.partition("#")
            dest = parsed.get(target or name)
            if dest and frag and frag not in dest.ids: problems.append(f"{name}: anchor not found: {ref}")
    home = parsed.get("index.html")
    if home:
        for need in (HOME, DISCORD, REPO):
            if not any(l.startswith(need) for l in home.links): problems.append(f"index.html: no link to {need}")
        if not home.download_links: problems.append("index.html: no download link")
    js = (SITE / "links.js").read_text() if (SITE / "links.js").is_file() else ""
    m = re.search(r'const CURSEFORGE_URL = "([^"]*)";', js)
    if not m: problems.append("links.js: no CURSEFORGE_URL line")
    elif m.group(1) and not m.group(1).startswith("https://www.curseforge.com/"):
        problems.append("links.js: CURSEFORGE_URL must be empty or a https://www.curseforge.com/ address")
    privacy = parsed.get("privacy.html")
    if privacy:
        text = re.sub(r"\s+", " ", " ".join(privacy.text))
        for need in PRIVACY_MUST_SAY:
            if need not in text: problems.append(f"privacy.html: must say '{need}'")
    print("\n".join(problems) if problems else f"OK ({len(parsed)} pages)")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(main())
