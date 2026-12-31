# Changelog

Each entry summarises that version's own guide. The first public release is 7.0.0.

## Companion fix (2026-12-31)

- **Discord lookup bot:** the role check now reads the member's roles from the request itself. Before, with the bot's empty gateway intents, it saw no roles and refused every member. Setting `AEX_ROLE_ID` to the server's own ID now allows every member. The add-on is unchanged.

## 7.0.0 (2026-12-31)

- **My exchange** (`/aex desk`): pick Buyer, Merchant or Crafter to reorder Home and its shortcuts. New Accessibility options: larger scale, written item quality, motion and tooltip preferences.
- **Negotiate**: propose a quantity, fee and exact materials, then counter, decline or agree (`/aex talks`).
- **Guided checkout** (`/aex checkout`): one lot, one seller, one reservation, with a meeting point you can share.
- **Picks, craft or buy, and a price forecast** (`/aex picks`), plus daily goals (`/aex goals`) and bag tooltips (`/aex bag`).
- **Standing orders and raid supplies** (`/aex orders`, `/aex supply`, `/aex raid`) for Realm or Guild, once, daily or weekly.
- **Products and shop tools** (`/aex products`).
- Companions: five more scheduled Discord report types; the board gains catalogues, watchlists, price ranges, board guilds and a role-restricted Discord lookup bot.

## 6.0.0

- Sidebar hub with Simple and Advanced modes, guided setup, pinned shortcuts and a floating mini market.
- Merchant storefronts with price tiers, reverse auctions, deal comparison and an economy dashboard.
- Optional community board export (`/aex offline`).

## 5.0.0

- Shopping lists with a cheapest-lots assistant, a session cart and material checks.
- Crafting projects of two to five outputs, order matching and a supply-chain planner.

## 4.0.1

- Discord reports you copy and paste yourself, and the optional Windows sender.

## 4.0.0

- Crafting orders: quotes, pre-craft reservations, guild orders and catalogues. New Workbench.

## 3.0.0

- Home tab, order board, shared profiles, filters and favourites.

## 2.1.1

- An offline player now stops retries and ends affected requests.

## 2.1.0

- Realm-wide market, on by default, with a Network view.

## 2.0.0

- Became a live marketplace: listings are shared automatically between players running the add-on.

## 1.1.0

- Takes Fantasy Glass UI's theme, with a built-in glass style without it.

## 1.0.0

- First build: listings, material checks, holds and a manual trade review.
