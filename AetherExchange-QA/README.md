# AetherExchange 7.0.0 verification

The main suite includes 83 marketplace groups. Version 7 covers private offers, partial fills, meeting statuses, two suppliers, guild isolation, shop discounts, price confidence, scanned professions, compact traffic, UI navigation, saved data and opt-in exports. The extra compatibility run uses previous local releases. See Test-results.txt.

Use **python -B Crowd.py 250 500** for the extended simulation. It creates independent clients with the production manifest and transport, a synthetic full directory, deterministic frame timing, and no open marketplace windows. It waits for discovery before listing one public item, checks all peers and verifies the exact revision on each remote client. It does not model server latency, simultaneous market-wide stock churn or real FPS. Crowd-results.txt records the development run. The smaller scale.py test covers stock, shop and auction publication together.

Run from this directory with a sibling AetherExchange release folder. No game process is required. The Lua runner uses synthetic records and a fresh namespace, with no access to the player's saved variables.

```powershell
lua5.1 X03.lua 'G:\World of Warcraft\_forever_\Interface\AddOns\FantasyGlassUI\MinimapButtons.lua'
lua5.1 X08.lua
lua5.1 Integration.lua
lua5.1 Marketplace.lua
lua5.1 Glass.lua 'G:\World of Warcraft\_forever_\Interface\AddOns\FantasyGlassUI\MinimapButtons.lua'
```

Alternatively, use Python with the lupa.lua51 runtime.

```powershell
python run.py 'G:\World of Warcraft\_forever_\Interface\AddOns\FantasyGlassUI\MinimapButtons.lua'
```

Supply only the path to your trusted local Fantasy Glass UI installation. X03 executes MinimapButtons.lua and Glass.lua executes the adjacent Skin.lua and ThemeCharacter.lua. Leaving out the path skips the host-specific tests. No Fantasy Glass UI source files are redistributed.

* **X03.lua** uses the release manifest, verifies rim and slash operation, tests late map creation, simulated safe mode, failed optional styling, real collector scans, recovery after hiding, ownership and repeated clicks.
* **X08.lua** uses pure Lua and the production comparison and offer modules. Cases 01–08 run in both directions, with extra and empty trade checks. Case 09 tests competing buyers, stale updates and timer bounds. Case 10 checks an ambiguous close and reload. Additional checks cover costs, wire records and minimal history.
* **Integration.lua** loads the entire release through the manifest. It drives buttons, edit fields and trade events. An isolated fake client profile exercises the positive-match UI path. No real build is enabled. The default and missing-event tests enforce manual review.
* **Glass.lua** tests fallback controls, then exercises the real theme functions for Fantasy, Glass and Celestial. The test supplies a representative palette, simulated frames and configuration. It checks the main window, tabs, guide, edit boxes and trade panel. In-game fonts, textures and user preferences require the separate X09 checks.
* **Marketplace.lua** loads the release manifest into isolated Lua environments and routes only the add-on messages produced by each client. It covers the seller, competing buyers and an observer outside the audience. Tests include direct receipts, guild and group visibility, first and last names, multipart delivery, loss and reordering, rate limits, invalid data, replay, cancellations, approval, timeout, conflicting terms, restocking and offline fallback. Fake players, inventory and game events exist exclusively in QA. No connection to a game account is made.
* **Realm tests in Marketplace.lua** cover same-realm discovery without a guild or party, split names, display indices, late arrival, reordered packets, private requests and holds, changes and withdrawals. They also exercise narrower audiences, partial message loss, a silent roster entry, expiry, disabling and rejoining, no channel slots, a hidden or incomplete roster, one-sided discovery, paused messaging and rejected data.
* **Offline delivery checks** in Marketplace.lua cover a stale directory entry over 530 simulated seconds, localized messages, exact name and realm matching, multiple chat windows, immediate and delayed rejections, queued fragments, online recovery and reservation expiry. The tests also check that unrelated and later player errors remain visible.
* **3.0 tests in Marketplace.lua** use seven tabs, crafting order publication, material totals, manual fulfilment, direct replies, reservation, cancellation, late join, retry and stale replay. Additional checks cover optional profiles, saved sellers and items, notification preferences, filters, Auctionator estimates, missing values, bulk listings, explicit relisting, privacy controls, migration and earnings. A full-load case exercises twelve listings and five buyer orders together.
* **4.0 tests in Marketplace.lua** exercise competing quotes, retry after loss, exact-term validation, private guild orders, pre-craft reservations, crafting progress, finished-stock handover, expiry and disconnection. Tests also cover threshold alerts, bag and money readiness, ranking including material value, private notes, receipts, local account totals, opt-in recurring supply, templates, restock crossings, catalogue delivery, modern and legacy profession scans, diagnostics, charts, resizing, drag input, badges and floating shortages.
* **4.0.1 tests in Marketplace.lua** verify report selection, exact public market filtering, opt-in names, sanitized notes, receipt and personal sales summaries, no report transmissions and trade-window protection. Glass.lua checks the report controls in all three host themes. Ctrl+C and Discord delivery are separate live checks. The Windows sender is packaged separately with its own offline checks.
* **scale.py** runs a separate 180-second simulated market with 88 independent instances and one seller. Run `python scale.py` with the same Python environment. It checks that each instance sees 87 others and each buyer sees exactly the seller's one lot. Counts include all simulated add-on messages. The test assumes a shared roster and reliable delivery. It measures protocol behavior, not real server capacity.
* **Frames.lua** models the required frame operations. The runtime, client data, event delivery, secure restrictions, rendering and actual inventory are simulated. The results establish add-on behavior in that model. Use the separate X09 checklist to record real observations.

* **5.0 tests in Marketplace.lua** cover cart terms, whole-lot prices, supply chains, Realm and guild projects, quote sets, bilateral confirmations, cancellations, timeouts, audio, equipment slots, export privacy, the heatmap, trust and costs. Sender tests are in the Windows companion archive.

* **6.0 tests in Marketplace.lua** exercise real Home controls, exact auction deadlines, private and open bids, bidder withdrawal, capacity checks, guild discounts, storefront expiry, recovery, price and crafting calculations, cross-seller shopping routes and opt-in file exports. scale.py checks all 87 other recipients for stock, storefront and auction data.
* Separate Windows sender and community board archives contain the companion source, synthetic fixtures captured from these exports and offline tests.

The release ZIP deliberately omits this directory. See the captured results and SHA-256 manifest alongside these tests.

## Network implementation

The production module registers the AetherEx2 prefix. Realm uses one temporary channel for discovery. It matches the channel name and display index before reading members. A name alone never counts as a connected player. Add-on handshakes confirm participation and exchange the seller's current Realm listing IDs and revisions. Peers request missing terms directly. Expiry, withdrawn revisions and sender checks limit stale data. Existing guild and group routes can carry introductions when the directory is unavailable. Guild, party and raid advertisements carry the seller's listing. Buyer orders are advertised separately from ready stock. Requests against listings, direct offers, delivery acknowledgements and holds are exchanged between the buyer and seller. A sender is checked against the name supplied by the game. Receiving a packet never executes its contents. The queue caps message sizes, gives control messages priority and retries temporary throttling. The simulated tests cannot establish actual server delivery, routing or account restrictions.

The 4.0 greeting identifies compatible peers and keeps earlier ready-stock exchanges usable. Catalogue revisions carry identifiers. A peer fetches exact records from their owner. Guild orders travel on GUILD only. A seller sends a quoted fee tied to the complete order. Selection, acknowledgement and confirmation precede crafting. The final stock request and trade hold use the original approval protocol. Personal receipts and seller notes stay in saved variables. Version 5.0 adds project updates and private acknowledgements of agreed terms when recording a completion.

Reference the client-generated [chat functions and events](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua) and [registration and delivery results](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ChatConstantsDocumentation.lua). The X09 checklist records live observations separately.
