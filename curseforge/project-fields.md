# CurseForge project: what goes in each field

The project was created on 31 December 2026 as **Fantasy Glass: AetherExchange**, project ID **1922868**, with distribution set to "Don't allow distribution to 3rd party". It stays hidden until a moderator approves it.

Create the project at CurseForge > Create a project > World of Warcraft > Addons. Use these values.

| Field | Value |
| --- | --- |
| Name | Fantasy Glass: AetherExchange (as the other Fantasy Glass projects are named) |
| Summary | the one line in `summary.txt` |
| Description | paste `description.md` (choose Markdown) |
| Logo / avatar | `logo.png` (512 × 512) |
| Main category | Auction & Economy |
| Additional categories | Professions, Guild |
| License | All Rights Reserved |
| Source URL | https://github.com/fantasyglassui/Fantasy-Glass-AetherExchange |
| Issues URL | https://github.com/fantasyglassui/Fantasy-Glass-AetherExchange/issues |
| Website / wiki URL | https://exchange.fantasyglassui.com/ |
| Experimental / beta flags | off |

## Images (Images tab, in this order)

1. `feature-1.png` — "A live market between players" (set as featured)
2. `feature-2.png` — "Agree the terms first"
3. `feature-3.png` — "Know what you are trading"
4. `feature-4.png` — "Standing orders, filled in parts"
5. `banner.png` — for the description header or social posts (it carries its own "illustration" label)

Suggested caption for each: "Illustration with example players and items."

## First file (Files tab)

| Field | Value |
| --- | --- |
| File | `AetherExchange-7.0.0.zip` from `python3 tools/build_release.py --version 7.0.0 --out dist/` |
| Display name | AetherExchange 7.0.0 |
| Release type | Release |
| Game version | WoW Forever (1.60.1, Interface 16001) |
| Changelog | paste `changelog-7.0.0.md` (Markdown) |
| Optional dependency | Fantasy Glass UI |

## After approval

1. Put the project address in `site/links.js` (`CURSEFORGE_URL`). Every download button on the website switches to CurseForge.
2. For automatic uploads on each tag, add the repository secret `CF_API_TOKEN` and the variables `CF_PROJECT_ID` (1922868) and `CF_GAME_VERSION_ID`. That workflow step has not been exercised yet; check its first run.
