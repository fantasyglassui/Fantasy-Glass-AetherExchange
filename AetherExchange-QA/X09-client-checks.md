# X09 | WoW Forever live checks

**Live status: pending.** No game login, real trade or change to existing add-on preferences was performed during development. Keep review in manual mode. A passing offline harness does not certify a live client.

## 7.0 acceptance checks, pending in the real client

1. Restart with 6.0 settings. Check the tray and rim in separate runs, the two arrows, /aex, /aex desk, scale and position, all three workspaces and activity and basket panels. Verify drawers close when the trade window opens. Test larger text, quality labels, reduced motion and the fallback skin.
2. On two 7.0 clients negotiate quantity, fee and exact material variants. Test declines, expiry, two competing buyers and a bag change. Approve only the new private revision. Check both reference strings, readiness, late status, manual location and map fallback. Try a wrong player, changed item, cancelled trade and an unreadable slot.
3. With three players, partially fill a target in two separate handovers. Verify cancelled, ordinary and unresolved purchases leave it unchanged. Test a guild assignment, donation, weekly template, opt-in leaderboard, guild switch and paused reload. Verify a nonmember sees no guild requests.
4. Inspect bag tooltips with and without other tooltip add-ons. Verify /aex bag after moving a stack. Test real profession scans and recipe output quantities. Check predictions with little data, spending targets, duplicates, price warnings and shopping list completion.
5. Save and reopen a product catalogue. Recalculate after a promotion ends. Test guild and loyalty eligibility, badge and shop expiry, bundle lots, ranking, expense categories and queue estimates.
6. Check actual directory population, shared guild versus ungrouped clients, mixed versions, throttle and reconnect behaviour. Verify no repeated unavailable-player errors, no unrelated error filtering, and fresh stock recovery after a seller returns.
7. Independently inspect each optional SavedVariables digest, disable it, reload and check removal. Use only a designated private test board and explicitly authorized destination for a live integration test. Check mobile viewing, safe account removal and bot role boundaries. Confirm ordinary game trading remains possible with every companion off.

## Environment to confirm at login

| Field | Local file evidence | Observed in game |
| --- | --- | --- |
| WoW Forever | Wow.exe 1.60.1.71619 | Pending |
| Interface | 16001 | Pending |
| Text locale | enUS in Config.wtf | Pending |
| Fantasy Glass UI | 16.2.1, Refinement DEV05 | Pending |
| Add-on | AetherExchange 7.0.0 | Pending |
| Active theme, UI scale and resolution | Unknown | Pending |

## Launcher checks

Run these in a test profile. Preserve the player's normal preferences. Record results and any Lua errors in the last column.

| Setup | Required observation | Live result |
| --- | --- | --- |
| Fantasy Glass on | Exactly one two-arrow icon appears in Add-ons. Click twice to open and close the same window. No rim copy. Repeat after reload. | Pending |
| Default UI | One 32 × 32 rim icon. Dragging does not open the window. The angle survives reload. | Pending |
| Only collector off | Same named rim button works. No change to the collector's stored preferences. | Pending |
| Late collection | Open the tray after login. Change scale and zone. No drag hint in tray, resize, reposition, anchoring loop or duplicate. | Pending |
| Recovery | Hide the rim icon in Settings. Use /aex and /aex reset. Recover the add-on's own hide without removing a collected button. | Pending |
| Artwork and theme | Inspect 32 and 24 pixels on light and dark scenery. Check both arrows, transparent corners and tooltip. No clipping, double border or obstructing glow. Try safe mode. | Pending |

## Window and ease of use

| Trial | What to verify | Live result |
| --- | --- | --- |
| Theme | In a test profile, check Fantasy, Glass and Celestial, including light and dark palettes. Inspect active tabs, hover and focus, text, fields, tooltips and the trade checklist at several UI and font scales. | Pending |
| Standalone | With the host off or in safe mode, look for the plum, gold and blue window. All seven tabs, guide and trade controls must work. | Pending |
| First use | With an empty offer list, click each illustration and each button. Verify Refresh market, Private deal and Choose from bags. Check for clipped artwork. | Pending |
| Editor | Choose from bags, check quantity focus, navigate with Tab and Shift+Tab, add materials with Enter and adjust counts. Only matching variants should merge. | Pending |
| Guide | Open Quick guide while editing terms or a message, then return. Check that the text and page are intact. | Pending |
| Player name | Try Use target with another player, yourself, no target and an NPC. Only a readable other player's full name should fill the field. No hold, pin or live partner check may be triggered. | Pending |
| Marketplace | Search for an item or seller. Refresh with another player online. Confirm that no clipboard data or chat is needed. | Pending |
| Pricing | With and without Auctionator, check unit estimates, manual edits and fee difference. Verify unknown prices remain unknown. | Pending |

## Realm marketplace

Run these checks with two consenting players on the same realm using 4.0. Start outside any shared guild, party or raid. Use a low-value item suitable for a public listing. Observe both clients independently. Record only counts, times and errors.

| Trial | What to verify | Live result |
| --- | --- | --- |
| Upgrade | Fully restart. Check Settings for 7.0.0, saved preferences and private drafts. Confirm Realm is preselected on a new listing when sharing is active. | Pending |
| Discovery | Check Network on both clients with a free channel slot. Confirm a single temporary AetherXNet membership, both responding peers and no ordinary chat. Try characters with surnames. | Pending |
| Public stock | Save a draft and verify nothing appears for the other tester. List it on Realm. Verify exact item, materials and fee. Log the second player in late and test Refresh market. | Pending |
| Availability | Repeat in separate zones and, where possible, different layers or factions. Record roster visibility, actual delivery, delays, missing players and restrictions separately. | Pending |
| Directory | Test a full channel list, unavailable roster and restricted messaging. Use Refresh market after leaving combat. Try a shared guild as a fallback. No unrelated channels should be joined, left or reordered. | Pending |
| Visibility | Test a separate guild or group and a direct recipient. A Realm-only bystander must receive none of those listings. Verify that turning off Realm leaves an existing manually joined channel intact. | Pending |
| Lifecycle | Change fee, approve one buyer, release and withdraw. Watch a third client for obsolete offers. Disconnect a seller and time out stale listings. Verify no automatic relisting. | Pending |
| Unavailable player | Have a tester with a surname log out after connecting. Check for repeated system lines with the window open and closed. Inspect Network for removal. Refresh, wait and verify no further attempts from the stale row. Check reconnection after the tester logs in again. | Pending |
| Chat visibility | Check an unrelated unavailable player and the same name more than four seconds after the last add-on send. Ordinary errors must stay visible across chat windows. Repeat with a non-English locale if available. | Pending |
| Load | Watch queue delays, additional messages, visible errors and UI responsiveness on a busy roster. Verify that requests and releases remain responsive. | Pending |

## 3.0 client checks

| Trial | What to verify | Live result |
| --- | --- | --- |
| Home and Browse | Compare counts with received offers. Verify all seven tabs under Fantasy Glass and standalone, scale limits, item tooltips, exact variants, required materials, quality, category and price filters. | Pending |
| Orders | With three consenting 3.0 clients publish one low-value order. Confirm it appears as demand. Send one finished response only to the buyer. Confirm the actual items in both bags. Verify seller approval closes only the matching post. | Pending |
| Bulk and relist | Check a selection across pages, invalid fee, changed stack, expired offer and explicit relist to the original audience. No private draft, held item or removed lot should be automatically listed. | Pending |
| Favourites | Save a seller and an item. Test favourite alerts while the window is closed, in combat and during a trade. Check profile opt-in, profile removal and saved settings after login. | Pending |
| Analytics | Compare local Auctionator estimates with the same cached variant and stack size. Remove one estimate. Verify manual edits, UTC rollover, history migration, clearing and no fees after cancellation. | Pending |
| Materials | Add two orders sharing a reagent. Change bag counts and remove one lot. Verify current deficits and unreadable-bag fallback. | Pending |
| Mixed versions | Test ordinary 2.1.1 and 3.0 listings on separate clients, then check 3.0 orders and profiles using two upgraded clients. Compare traffic, disconnection and recovery. | Pending |

## 4.0 client checks

Use consenting 4.0 players and inexpensive items. Record observations separately on each client.

| Check | Expected behaviour | Live result |
| --- | --- | --- |
| Window | Resize from the bottom right and switch between expanded and compact browsing. Verify names, quality colours, keyboard navigation, readable costs and both Fantasy Glass tray and standalone badges. | Pending |
| Affordability | Change gold and materials. Compare two sellers with different materials. Verify the unit-cost ranking, unpriced fallback and threshold alert at the boundary. | Pending |
| Crafting | Scan your own profession. Check the output and reagent counts against the recipe. Verify choices and ambiguous yields require manual review. Drop a bag item into each item field and verify bag contents stay unchanged. | Pending |
| Quotes | Have two crafters quote one Realm order. Select one, confirm, then verify the other is released. Test a disconnect, retry and timeout. Craft manually. Check the direct offer, separate hold, matching details and normal trade confirmation. | Pending |
| Guild | With a non-member observing, post a guild-only order and a guild listing. Verify the audience, withdrawals and private replies. | Pending |
| Catalogues | Save a template and check low-stock crossings. Publish and withdraw a service. Verify a draft from another player stays private until posted. | Pending |
| Supply | Try one reminder, then an opted-in plan. Check the due date, no duplicate while a job is open, next interval and removal after relogging. | Pending |
| Privacy | Check seller notes, receipts after a reported completion, market trend tooltips, totals from a second character, opt-out and settings after logout. | Pending |
| Shopping | Verify combined deficits update in the floating window. Check that trade and combat hide it and that the normal trade controls remain accessible. | Pending |
| Network | Check diagnostics during normal discovery, throttling and disconnect. Verify 3.0 ready stock and 4.0 quotes separately. Confirm no repeated offline errors. | Pending |

## 4.0.1 Discord reports

| Check | Expected behaviour | Live result |
| --- | --- | --- |
| Preview | Open /aex report and switch through four types under the active Fantasy Glass theme. Verify no overlap, restored focus when leaving, and copy with Ctrl+C into a local text editor. | Pending |
| Privacy | With public, guild and direct listings, confirm only public data appears in the Realm snapshot. Verify report names default off and optional text is cleared on switching types. | Pending |
| Optional sender | With permission and a designated test channel, verify cancelling sends nothing. If authorized separately, post one non-sensitive report. Check that the returned message ID matches the destination and there are no pings. | Pending |

## 5.0 client checks

| Area | Check | Status |
| --- | --- | --- |
| Upgrade | Restart and check existing drafts, favourites, Realm default, old receipts, tray, rim and /aex tools. | Pending |
| Shopping | Combine two sellers, verify lot and material totals by hand, test stale and unpriced lots, shortages, alerts, recent and saved lists. | Pending |
| Projects | Publish two lines to Guild only. Verify an outsider sees neither. Accept a set, cancel one job and complete another. Repeat on Realm with different crafters. | Pending |
| Planning | Scan two professions, check bag deductions and batch yields. Review buy and sell matches, profession tabs and tracker movement. | Pending |
| Preview | Inspect both ring slots, missing stats and an unwearable item. Try muted, preset and local audio and heatmap details. | Pending |
| Privacy | Try trust, block, unblock, release and expiry. Compare matching, conflicting and disabled confirmations. Verify profit by hand. | Pending |
| Reports | Check reasons, name opt-in and privacy. With authorization, verify the sender preview after reload, one private test post, duplicate suppression and stopping. | Pending |

## 6.0 client checks

| Area | Check | Status |
| --- | --- | --- |
| Workspace | Confirm version 7.0.0. Try setup, sidebar and pins, resize, change themes, try mini market in combat, and test instant search with Tab. | Pending |
| Shops | Compare Realm and guild shops with two members and one outsider. Confirm pricing discounts, expiry, withdrawal, exact item keys and public versus private badges. | Pending |
| Shopping | Price competing lots across sellers. Test all three routes, stale replacements, repeat purchase and missing prices. | Pending |
| Auction | Have two sellers bid before and after the deadline, change a bid, check open and private visibility, select and review one final handover. | Pending |
| Safety | Stop a partner client during a hold, review fresh terms after reconnecting, test a wrong variant, quantity and money, and compare dispute references. | Pending |
| Planning | Verify single-batch profit, recipe gaps, past receipts, raid shortages, contribution counts and UTC chart labels against actual data. | Pending |
| Companions | Verify each separate saved field after reload. Inspect the selected preview. Only use approved destinations and willing participants for any live posts or hosting. | Pending |

## Market pilot

Use consenting testers in a test group. Share only a low-value item. A local queue or send result cannot prove delivery. Observe each side independently.

| Trial | What to verify | Live result |
| --- | --- | --- |
| Prefix | Check the reported audience in Settings. Test pause, resume and restricted chat conditions. Local checklists remain available with messaging disabled. | Pending |
| Discovery | List in a guild, a party and a raid separately. Verify late joins, refresh, cooldowns, duplicate suppression and no widening of the chosen audience. | Pending |
| Direct | Use target and a typed name. Test a same-realm multi-part name and, if supported, another realm. Check actual arrival, private receipt, offline errors and no visible chat. | Pending |
| Draft upgrade | Open a 1.1, 2.0 or 2.1 draft after updating. It must remain private until explicitly published. | Pending |
| Request | Request one lot from two clients. Confirm one receipt per buyer, quiet notices while closed, approval of one buyer and release of the other. Compare both pinned revisions, fees and times. | Pending |
| Recovery | Try a long listing, uncached item, changed quantity, different fee, cancellation and withdrawal. Check stale updates cannot restore a removed lot. | Pending |
| Disconnect | Disconnect a seller, drop a group, reload a buyer and let a hold expire. Record when the listing, stale result and hold disappear. Confirm no automatic relisting. | Pending |
| Empty market | Check handling of a missing peer, unavailable prefix or channel, and a player without the add-on. Confirm no automatic ordinary whisper or public post. | Pending |

## Two-player pilot

Use two consenting testers and inexpensive tradable items. Check both perspectives. Do not treat the checklist as authorization to accept. Test at least one small exchange, one last-second removal and one cancellation. Record fields as visible, unavailable, ambiguous or stale. Use no player names or chat logs.

| Trial | What to verify | Live result |
| --- | --- | --- |
| Listing | Pick stock, verify unbound and tradable, review the live listing, inspect shortages and confirm one synced hold. A second buyer cannot reserve it. | Pending |
| Partner | Confirm the NPC unit exposes the current name and realm. Change partners. Never substitute the selected target. | Pending |
| Slots | Inspect player and partner links, IDs, variants, counts, split stacks, empty slots and service slot exclusion. Check receiver restrictions manually. | Pending |
| Money | Verify integer copper on both sides. Change exactly one copper on each side. | Pending |
| Updates | Check TRADE_SHOW, TRADE_PLAYER_ITEM_CHANGED, TRADE_TARGET_ITEM_CHANGED, TRADE_MONEY_CHANGED, TRADE_ACCEPT_UPDATE, TRADE_CLOSED and TRADE_REQUEST_CANCEL. Old results must clear immediately. | Pending |
| Change | Remove the finished item. Expect a specific mismatch. Substitute an unreadable item and require manual review. Preserve known differences alongside missing fields. | Pending |
| Window | Verify side placement under both interfaces and at several scales. The native controls must remain accessible. No automatic action or unsolicited message. | Pending |
| Close | Test success and cancellation independently. Closing alone cannot create income. Record self-reported results separately. Reload and confirm there is no active hold or automatic relisting of drafts. | Pending |

**Release decision.** Stop rollout for a missing or duplicate launcher, stale result, covered native controls or an unapproved action. Keep manual review for missing or unreliable fields. A positive live match requires a separate reviewed build after the exact client, build, interface and locale have passed the two-player tests. No release profile is currently certified.

For optional field feedback, ask three willing crafters what finished items they normally keep ready. Count successful single trades, expiries and oversized offers without retaining names. No market feedback has been collected.
