<p align="center"><img src="design/artwork/AetherExchange-Icon.png" width="96" alt=""></p>

# AetherExchange

A live player-to-player marketplace for **WoW Forever** (Interface 16001): ready-made items, crafting orders, standing guild supply, negotiation and a guided trade review. Open it with **/aex**.

**Website:** https://exchange.fantasyglassui.com/ · **Discord:** https://discord.gg/qeSMwQWyPR · **Part of** [Fantasy Glass UI](https://fantasyglassui.com/) by DustyMouse

AetherExchange never sends ordinary chat, moves items or money, or accepts a trade for you. It shares listings between players who run the add-on, and you finish every trade in the game's normal trade window.

## Install

1. Download `AetherExchange-<version>.zip` from [Releases](https://github.com/fantasyglassui/Fantasy-Glass-AetherExchange/releases/latest).
2. With the game closed, unzip it into `_forever_\Interface\AddOns`. `AetherExchange.toc` should sit directly inside `AddOns\AetherExchange`.
3. Start WoW Forever, enable the add-on and type **/aex desk**.

Fantasy Glass UI is optional. With it, the window takes your theme and the icon joins its Add-ons tray. Without it, AetherExchange uses its own glass window and a minimap button.

The full guide is in [AetherExchange/README.md](AetherExchange/README.md).

## What is in this repository

| Folder | What it is |
| --- | --- |
| [`AetherExchange/`](AetherExchange/) | The add-on. This is the only folder that goes into the game. |
| [`AetherExchange-Discord/`](AetherExchange-Discord/) | Optional Windows app that posts a reviewed report to a Discord channel through a webhook. C# source and offline tests. |
| [`AetherExchange-Board/`](AetherExchange-Board/) | Optional self-hosted community board, sync tool and a read-only Discord lookup bot. See [BOT-SETUP.md](AetherExchange-Board/BOT-SETUP.md). |
| [`AetherExchange-QA/`](AetherExchange-QA/) | Offline tests, their results and the in-game checklist. |
| [`site/`](site/) | The website at exchange.fantasyglassui.com. |
| [`curseforge/`](curseforge/) | Listing text and images. |
| [`design/`](design/) | The design brief and artwork from development. |

## Testing status

The automated tests run against simulated game clients, outside the game: see [Test-results.txt](AetherExchange-QA/Test-results.txt). The in-game checks in [X09-client-checks.md](AetherExchange-QA/X09-client-checks.md) are still pending. If something behaves differently in your client, please [open an issue](https://github.com/fantasyglassui/Fantasy-Glass-AetherExchange/issues/new/choose).

## Building a release

```
python3 tools/build_release.py --version 7.0.0 --out dist/
```

Pushing a tag such as `v7.0.0` builds the ZIPs and attaches them to a GitHub release.

## License

Copyright © 2026 DustyMouse. All rights reserved. See [LICENSE](LICENSE). Not affiliated with or endorsed by Blizzard Entertainment.
