"""Draw the CurseForge images and the site's share image from the site's own stylesheet and logo.

Needs: pip install playwright, a local Chrome or Chromium, and the Inter font installed.
Usage: python3 tools/make_curseforge_art.py [path-to-chrome]
The images are illustrations with example players and items, and say so. They are not screenshots.
"""
import pathlib, sys
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
CSS = (ROOT / "site" / "site.css").read_text(encoding="utf-8")
LOGO = (ROOT / "site" / "logo.svg").read_text(encoding="utf-8")

EXTRA = """
html, body { height: 100%; } body { background-attachment: scroll; overflow: hidden; }
.frame { position: relative; width: 100%; height: 100%; display: grid; align-items: center; padding: 0 72px; }
.cols { display: grid; grid-template-columns: minmax(0, 1fr) 560px; gap: 64px; align-items: center; }
.kicker { color: var(--blue-hi); font-weight: 600; font-size: 22px; margin: 0 0 16px; }
.big { font-size: 60px; line-height: 1.04; letter-spacing: -0.025em; font-weight: 700; margin: 0 0 22px; }
.sub { color: var(--muted); font-size: 25px; line-height: 1.45; margin: 0; max-width: 21em; }
.mark { display: flex; align-items: center; gap: 14px; font-weight: 700; font-size: 26px; margin-bottom: 44px; }
.mark svg { width: 52px; height: 52px; }
.label { position: absolute; right: 28px; bottom: 20px; color: var(--quiet); font-size: 15px; }
.mkt { font-size: 17px; padding: 20px; border-radius: 16px; }
.mkt-head svg { width: 34px; height: 34px; } .mkt-head strong { font-size: 23px; } .mkt-head span { font-size: 13px; }
.mkt-tab { font-size: 15px; padding: 12px 6px; text-align: center; } .mkt-body { min-height: 0; gap: 10px; }
.lot { padding: 13px 14px; } .lot b { font-size: 18px; } .lot small { font-size: 15px; } .lot em i { font-size: 14px; }
.mkt-title { font-size: 22px; } .mkt-note, .mkt-foot { font-size: 15px; } .mkt-row { padding: 10px 0; }
.mkt-actions { margin-top: 6px; } .mkt-actions span { padding: 12px; } .mkt-search span, .mkt-search b { padding: 11px 13px; }
.banner .frame { padding: 0 96px; } .banner .cols { grid-template-columns: minmax(0, 1fr) 620px; }
.banner .mark { font-size: 54px; margin-bottom: 18px; letter-spacing: -0.02em; } .banner .mark svg { width: 96px; height: 96px; }
.banner .sub { font-size: 30px; max-width: 24em; } .banner .stage { transform: translateY(70px); }
.logo-only { display: grid; place-items: center; height: 100%; } .logo-only svg { width: 86%; height: 86%; }
.og .big { font-size: 66px; }
.ticks li { font-size: 24px; } .ticks { gap: 18px; }
.panel { padding: 34px; }
"""

def head(tab):
    tabs = "".join(f'<span class="mkt-tab" aria-selected="{"true" if i == tab else "false"}">{t}</span>'
                   for i, t in enumerate(("1 Browse", "2 Negotiate", "3 Checkout")))
    return f'<div class="mkt-head">{LOGO}<strong>AetherExchange</strong><span>Realm · Live</span></div><div class="mkt-tabs">{tabs}</div>'

BROWSE = head(0) + """<div class="mkt-body">
<div class="mkt-search"><span>Search by item, ID, link or seller</span><b>Filters</b></div>
<div class="lot"><b>20 × Healing Potion</b><em>4g 50s<i>Deal</i></em><small>Maple-Stormwatch · you supply 20 Briarthorn</small></div>
<div class="lot"><b>1 × Runed Copper Rod</b><em>1g 20s<i class="fair">Fair</i></em><small>Orrin-Stormwatch · fee only</small></div>
<div class="lot"><b>5 × Heavy Linen Bandage</b><em>60s<i class="fair">Fair</i></em><small>Tamsin-Stormwatch · fee only</small></div>
<div class="mkt-actions"><span>Add to cart</span><span class="go">Review</span></div></div>"""
NEGOTIATE = head(1) + """<div class="mkt-body"><p class="mkt-title">Proposal to Maple</p>
<div><div class="mkt-row"><span>Quantity</span><b>10 of 20</b></div><div class="mkt-row"><span>Total fee</span><b>2g 00s</b></div>
<div class="mkt-row"><span>Materials from you</span><b>10 Briarthorn</b></div><div class="mkt-row"><span>Round</span><b>2 of 16 · 2:14 left</b></div></div>
<p class="mkt-note">Maple can counter, decline or agree.</p>
<div class="mkt-actions"><span>Decline</span><span>Counter</span><span class="go">Agree</span></div></div>"""
CHECKOUT = head(2) + """<div class="mkt-body"><p class="mkt-title">Review before you reserve</p>
<div><div class="mkt-row"><span>Cash</span><b class="ok">2g 00s · you have it</b></div><div class="mkt-row"><span>Briarthorn</span><b class="short">8 of 10 · 2 short</b></div>
<div class="mkt-row"><span>Bag space</span><b class="ok">Room for 10</b></div><div class="mkt-row"><span>Meeting point</span><b>Stormwind, Trade District</b></div></div>
<p class="mkt-note">A hold lasts five minutes at most.</p>
<div class="mkt-actions"><span>Meeting point</span><span class="go">Confirm &amp; reserve</span></div></div>"""
SUPPLY = """<div class="mkt-head">""" + LOGO + """<strong>Guild supply</strong><span>Weekly · Guild</span></div><div class="mkt-body" style="margin-top:12px">
<div class="lot"><b>Greater Healing Potion</b><em>120 of 200<i>80 to go</i></em><small>Cap 30s each · open to any supplier</small></div>
<div class="lot"><b>Elixir of Fortitude</b><em>40 of 40<i>Filled</i></em><small>Cap 1g each · assigned to Orrin</small></div>
<div class="lot"><b>Heavy Runecloth Bandage</b><em>0 of 100<i class="fair">Donations</i></em><small>Cap 0 · asks for donations</small></div>
<div class="mkt-actions"><span>Manage order</span><span class="go">Offer a fill</span></div></div>"""

LABEL = '<span class="label">Illustration with example players and items</span>'

BANNER_LABEL = LABEL.replace('class="label"', 'class="label" style="left:96px;right:auto;bottom:34px"')

def feature(kicker, big, sub, window):
    return f'''<div class="frame"><div class="cols"><div><div class="mark">{LOGO}AetherExchange</div>
<p class="kicker">{kicker}</p><h1 class="big">{big}</h1><p class="sub">{sub}</p></div>
<div class="stage"><div class="mkt">{window}</div></div></div>{LABEL}</div>'''

IMAGES = {
    "curseforge/logo.png": (512, 512, "", f'<div class="logo-only">{LOGO}</div>'),
    "curseforge/banner.png": (1920, 480, "banner", f'''<div class="frame"><div class="cols"><div><div class="mark">{LOGO}AetherExchange</div>
<p class="sub">A live market between players for WoW: Forever. List, negotiate, and finish in the normal trade window.</p></div>
<div class="stage"><div class="mkt">{BROWSE}</div></div></div>{BANNER_LABEL}</div>'''),
    "curseforge/feature-1.png": (1280, 720, "", feature("Browse", "A live market between players.", "Lots appear as sellers list them, for your realm, guild or group.", BROWSE)),
    "curseforge/feature-2.png": (1280, 720, "", feature("Negotiate", "Agree the terms first.", "Propose a quantity, a fee and exact materials. Counter, decline or agree.", NEGOTIATE)),
    "curseforge/feature-3.png": (1280, 720, "", feature("Checkout", "Know what you are trading.", "Cash, materials and bag space are checked before you reserve. You decide in the normal trade window.", CHECKOUT)),
    "curseforge/feature-4.png": (1280, 720, "", feature("Guilds and raids", "Standing orders, filled in parts.", "Ask once, daily or weekly. Suppliers fill what they can, up to your cap.", SUPPLY)),
    "site/img/og.png": (1200, 630, "og", feature("Free for WoW: Forever", "A live market between players.", "List, negotiate, and finish in the normal trade window.", BROWSE).replace('grid-template-columns', 'x')),
}

def main():
    chrome = sys.argv[1] if len(sys.argv) > 1 else "/usr/bin/google-chrome"
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=chrome, args=["--no-sandbox"])
        for target, (w, h, cls, body) in IMAGES.items():
            page = browser.new_page(viewport={"width": w, "height": h})
            page.set_content(f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}{EXTRA}</style></head><body class="{cls}">{body}</body></html>')
            page.wait_for_timeout(150)
            page.screenshot(path=str(ROOT / target), clip={"x": 0, "y": 0, "width": w, "height": h})
            print(target, f"{w}x{h}")
            page.close()
        browser.close()

if __name__ == "__main__":
    main()
