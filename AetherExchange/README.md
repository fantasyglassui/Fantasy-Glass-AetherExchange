# AetherExchange 7.0.0

A live marketplace for ready-made items and crafting orders in WoW Forever. Open **/aex** or click the two arrows. Fantasy Glass UI supplies the window style and can collect the icon in its Add-ons tray. Without it, use the built-in glass window and draggable minimap icon. **/aex reset** recentres the window and restores the default rim icon position.

## New in 7.0

Open **My exchange** from Home or type **/aex desk**. Choosing Buyer, Merchant or Crafter moves that column first and changes the default Home shortcuts. Your personal pins take precedence. **Accessibility** includes larger display scale, written item quality, motion and tooltip preferences, and remembering a main section. Drag the window or its bottom-right corner to save placement and scale. Home's Activity panel and Browse's Basket collapse with X or another click. Both hide with the main window.

### Make a deal

1. **Browse > Review > Negotiate** lets you propose a smaller or equal quantity, a total fee and exact materials. The seller sees the proposal in **/aex talks**. The two of you can counter, decline or agree for up to three minutes and 16 proposals. Both need 7.0. The add-on uses private add-on packets, including the WHISPER transport. It sends no ordinary chat.
2. Agreement leaves the original stock untouched until the seller chooses **Replace with private lot**. This replaces the original public lot, clears other waiting buyers and does not relist a remainder. The buyer reviews the new private lot. If the revision, item, quantity, fee, expiry or materials no longer match, check fresh terms.
3. **/aex checkout** walks through one selected lot, one seller and one reservation. Review cash, buyer materials and capacity, then choose **Confirm & reserve**. The seller approves in Orders. A hold has a five-minute maximum. If the partner becomes unreachable the review can end sooner.
4. Use **Meeting point** to send a named place and your status. Map ID and X/Y percentages are optional. A zero map ID sends a name only. Use the partner waypoint button if the client and map support it. Each person chooses a status independently. The add-on does not sample your location.
5. Both players open the normal trade, check both sides and decide about acceptance. Record the outcome in Orders. Closing the trade is never proof of success. Receipts include the same lot, revision and ticket reference when a live reservation was used. A reference aids reconciliation, but cannot certify the trade. Unreadable details still require a manual checklist.

### Shop and plan

- **/aex picks** ranks live lots using shopping needs, selected professions with scanned ingredients, favourite items and sellers, preferred suppliers and previous purchases. Choose **Craft or buy** to compare materials for whole recipe batches against the total lot estimate. Missing values stay unknown.
- **Fill shopping list** matches the remaining request after current cart quantities and adds exact whole lots for review. Recording a completed purchase reduces the active list. Saved templates stay intact. Use Cart to find replacements for changed lots. Nothing is reserved by filling a cart.
- The forecast uses fee-only asking prices, at least five samples across three UTC days and a recent observation. It projects the last two daily medians one day ahead, capped at 20 percent upside with a floor of zero. Confidence describes sample coverage. Extreme prices, sudden large changes or repeated reposts merit a second look. A seller can contribute one new price and one revision per item and audience per minute. Local history is incomplete and can be biased.
- **/aex goals** sets optional daily spending and sales targets, rolling seven-day sales, and minutes per customer. Spending uses retained receipts only. Purse projections deduct fees only. A negative estimate is a warning. **Sales goals** ranks recent sales and estimates next week's shortage from recorded units sold minus unlocked stock. Categorize added overhead under Expenses.
- Hover a bag slot on a compatible client for cash asks and the median. **/aex bag** rechecks the last eligible slot for 30 seconds and opens an editable one-unit draft. Without tooltip support or if the slot changes, choose an eligible item in Bags. Check the initial zero fee and all materials before publishing.

### Recurring orders and raid supplies

- **/aex orders** creates standing Realm or Guild requests. Set a per-unit cap and choose Once (24 hours), Daily or Weekly. Zero requests donations. The order owner can keep up to six active per audience. A saved plan reloads paused. Resume it or start a new cycle explicitly. Active daily and weekly targets reset on their own schedule while online, after any pending handover is resolved.
- **/aex supply** shows the remaining quantities. Offer a partial quantity at or below the cap as a private, fee-only lot. The buyer must open **Manage order > Review fill** to link that specific lot to a target. Matching cash lots can also be used. Finish one trade and record Completed before selecting the next. An ordinary purchase outside this flow does not change a target. Cancelled and unresolved trades leave progress unchanged. Suppliers may need to withdraw and resize a lot after another fill.
- **/aex raid** reuses a saved shopping list with up to six items as a weekly guild template. The cap applies per unit across all lines. Assign individual requests to a guild member or leave them open. Guild plans and assignments go to the guild channel. The guild request is a coordination aid, not a membership check for direct private stock. Confirm the other player's identity in game.
- Prefer suppliers to rank them first on matching orders. Guild contribution totals are opt-in and count the last seven days of retained guild supply receipts. Badges, leaderboards and locally earned achievements are cosmetic. These reports are player claims.

### Run a shop

Use **/aex products** to save up to 48 products. Product prices persist across sessions. **Brand & offers** selects a specialization, a shared custom badge, a timed promotion and a returning customer discount. Republish the shop to change the public banner. Discount order is bundle, active promotion, matching guild shop, then loyalty. Each step rounds to copper. Only a private quote to a previous customer in retained sales can earn loyalty. Review the final price and recipient. Existing published prices stay fixed when a promotion ends.

Create up to 12 bundles from saved shopping lists containing two to six catalogue products. A bundle snapshots the unit prices at creation and publishes separate discounted whole lots. Each can sell independently. There is no all-or-nothing multi-item trade. Recreate a bundle to update its prices. Customer queue estimates use the chosen minutes per customer. Approvals stay in Orders.

### Realm and companions

**/aex traffic** shows connection count, recent traffic, peak queue, failures and compact updates. The Realm market is still the default. Existing audience and pause preferences are respected. Connected 7.0 peers can exchange changed IDs or a short renewal, with full repair after a missed update. Discovery is staggered for large rosters. Above 130 directory members, public leases can extend by up to 360 seconds for a paced sweep. The maximum stock life remains 15 minutes. Direct trade hold timeouts stay short. Previously rejected routes require new evidence of presence or an explicit retry. Reach depends on the server and visible directory. No system can guarantee every character is online or reachable.

**My exchange > Discord > More schedules** adds public listing, storefront, reverse auction, guild supply and weekly economy reports. The storefront report includes the merchant's character and shop names. Keep guild and personal reports private. Disputes are manual and may include exact item keys and transaction references. Stop an active external timer before disabling its in-game export.

The optional board now includes offline product catalogues, member watchlists, daily price ranges, private guild management and a role-restricted Discord lookup. Its optional Sync tool reads only an explicitly enabled board snapshot. Reload or log out to save a new snapshot. A merchant-only snapshot with a dash clears previous listings on publication. Disabling exports does not delete existing board posts. The board, bot and sender require separate setup outside WoW. Neither hosted services nor credentials are part of the add-on.

## Start here

Restart WoW Forever and click the two arrows or type **/aex**. Realm remains the default. Choose **Guided setup** for a short walkthrough. The sidebar groups shopping, selling, crafting, business and preferences. Simple mode shows four essentials per section. Advanced mode shows all tools. **Edit shortcuts** pins up to three tools. Use **/aex mini** for the floating market. It hides in combat and when trading.

| Shortcut | What to do |
| --- | --- |
| /aex guide | Change mode, card density and confirmation preferences. |
| /aex hub | Open the sidebar sections. |
| /aex shops | Find a seller, favourite a store and review its current lots. |
| /aex shop | Name your store, add hours with a time zone, choose availability and publish it. |
| /aex auction | Run or bid in a timed reverse auction. |
| /aex deals | Compare whole-lot savings, including buyer materials. |
| /aex economy | Check demand, price movement, stock gaps and hourly activity. |
| /aex offline | Configure a separate, optional community board export. |

### Shopping and pricing

Browse filters as you type. Tab completes the first matching item. Inspect an icon for the variant and hover details. A deal is at least 10% below reference, high is at least 10% above, and fair falls between. A warning flags totals at or below 15% or at least three times reference. Prices use manual unit estimates first, then local Auctionator estimates, then the seven-day median when three fee-only asks include at least one from today or yesterday UTC. References are estimates. A warning does not establish wrongdoing.

Use **Shopping lists > Find cheapest lots**. Click the route button to cycle **Lowest cost**, **Fewest trades** and **Fewest sellers**. Each whole lot counts as one trade. The last option tries subsets of up to 12 eligible sellers, breaking ties by estimated cost. The assistant stops after 160,000 calculation steps. Split an oversized request. Check missing quantities, surplus and material requirements. Changed cart lots can suggest another seller. Use **Alternatives** and review replacements before requesting. **Buy again** on a purchase receipt searches fresh lots.

Select **Price trends** on a listing or **Business > Price trends**. Switch between 7 and 30 UTC days and select a bar to inspect the median per unit. Blank days have no observations. The latest 600 local observations can cover less than 30 days. Only current price and stock checks apply at trade time.

### Merchant storefronts

Your shop lasts 15 minutes. Choose Realm or Guild and verify the title, description, hours and profile professions. Edit or close your shop at any time. Switching audience requires closing the shop first. Withdrawing a listing and closing the storefront are separate actions. Status is informational.

Only matching live stock from that audience appears inside the shop. Under **Price tiers**, enter a per-unit fee, lot quantity, bulk threshold and percentage. A named preset can be reused. A guild discount requires a currently open guild storefront and the Guild audience. Bulk and guild percentages apply successively, rounded to the nearest copper. Check the calculated fixed fee before listing. Your existing offers stay unchanged. Only one active lot per exact variant is allowed. Merchant badges use partner confirmations at 10, 50, 100 and 500. Publishing your count is optional. Other players' claims are self-reported.

**Customers** groups your most recent 100 receipts by buyer. **Restock** compares the last seven days of recorded sale quantities with bag stock. The estimate is a production suggestion. Check demand and your actual inventory.

### Reverse auctions

1. Choose **Start auction**, enter an item, quantity and maximum fee or cycle through saved templates with fixed buyer materials. Choose 1, 3, 5 or 10 minutes. The default is private bidding. Open mode shares the current lowest fee. The buyer sees all bidder names. Quotes travel through direct add-on messages.
2. Sellers submit a fee within budget. To rebid, withdraw the old bid in **Quotes & queue** first. A bid must arrive before the deadline. The buyer sees bids in fee order. Every bidder works with the same material list. Estimated totals include those inputs.
3. After the timer ends the buyer selects and confirms one bid. Selection remains possible until 15 minutes from publication. The chosen crafter must receive a reservation before producing anything. Ready stock, request, hold and final manual trade use the same checks as other quotes. One active auction counts toward the five-order limit. Auctions and storefronts require 6.0.

### Crafting, guilds and business

* Open each profession and **Scan recipes**. **Crafting > Craft advisor** ranks single batches with available materials first, then by estimated profit. Open **Breakdown** for inputs, missing quantities, valuation source and a suggested price. The suggestion takes the higher of the observed output reference and input cost plus 10%. Recheck old scans, market values and optional ingredients yourself.
* **Guild economy** brings together supplier storefronts, member pricing, guild stock, material orders and shared projects. **Raid consumables** multiplies your desired units per player by raid size, subtracts bag stock and prepares a guild order or two to five project lines. Review before publishing. Contributions show suppliers on your own completed guild project receipts.
* The economy dashboard shows public Realm orders and current supply observed by this character. **My trades** counts units from your own recorded receipts. Price charts include fee-only asks across visible audiences. Profession gaps use your scanned recipes. Hourly activity counts observed public offers and orders in UTC. These numbers cover local observations, not every sale on the server.

### Connection and trade review

Open **Preferences > Connection > Check versions** to request supported capabilities from connected players. Older clients can continue using compatible stock and quote features. A missing reply cannot establish which version is installed. Traffic slows down on repeated throttling and a rejected address stops receiving retries.

With history on, a short-lived reminder may remain after a disrupted live hold. **Preferences > Recovery** looks for a matching seller draft or a freshly listed offer with the same partner, variant, quantity, materials and fee. Verify nothing changed hands. Both sides must agree again. A reminder cannot restore a trade, send a request or record success on its own.

After any observed mismatch, review both sides again even if the differences disappear. Unreadable trade data still requires a manual check. Dispute reports can include the listing, hold number, revision, matching confirmations and an observed difference. The merchant name requires explicit inclusion. Use a private moderator channel.

### Optional companions

**Preferences > Discord exports** has separate switches for a public Realm summary, personal weekly sale fees, guild project progress and a public listing price alert. Keep private reports in an authorized private channel. **/aex offline** enables a separate export of your own live Realm stock for the community board. It includes your character name, item IDs, quantities, materials, fees and revisions. The board uses a browser preview and separate publication confirmation. No export switch posts anything by itself. Stop any timer before disabling it. Reload the UI or log out to refresh the selected character file. See the companion guides.

## Shopping lists and crafting projects

Fully restart WoW after updating. Open **/aex tools** or choose **Market tools** from Home. Realm remains the default audience. Both players need 5.0 or later to see project groups and exchange completion confirmations. Older clients can still see supported individual orders or stock.

### Find items across sellers

1. Use **Shopping lists** to add exact item links or IDs and quantities. Save up to 20 lists of 32 distinct items. **Recent searches** recalls your last ten searches. **Professions** uses shared seller profiles.
2. Choose **Find cheapest lots**. The assistant compares combinations of whole lots that cover each quantity. Cost includes fees and all materials you supply, including materials you already own. Lots with unknown prices are excluded. Review missing items, extra units and estimates. Split large searches if you reach the calculation limit.
3. Choose **Use this cart** or add individual live listings to **/aex cart**. **Check materials** combines requirements and counts bag stock once. **Shop for shortages** looks for missing materials. Changed listings need a fresh review. The session cart holds up to 32 lots and reserves nothing.
4. Request and review each lot separately. Check the other player, items, quantities and money before accepting each trade.
5. In **Favourites**, watch an item and open **Alert**. Switch from **Fee only** to total cost for alerts when a priced lot meets your limit or drops further. Missing material prices prevent total-cost alerts.

### Coordinate a project

* **/aex projects** groups two to five distinct outputs within the five-order limit. Choose Realm or Guild only before publishing. Use **Add template** for buyer-supplied materials. Enter a maximum fee per line and check your audience.
* Coordinate one active project per character. Crafters can quote individual orders or **Quote entire set**. Review all fees and materials before choosing. Each line requires its own acknowledgement. Partial responses may leave other lines open. The project shows line status for up to 15 minutes. Delivery reflects the buyer's recorded result.
* **/aex match** finds compatible stock for your orders and other buyers' requests matching your bags or scanned recipes. Matching creates suggestions only. Use **/aex track > Float tracker** to keep orders visible when the main window closes. Drag to reposition.
* Open your own professions and scan each before using **Supply chain**. The planner combines fixed-yield recipes, rounds up batches, deducts shared bag stock and carries forward surplus. Check remaining inputs manually, especially optional or variable recipes. Scan again after changing professions.

### Review trading activity

* **/aex people** manages trusted sellers, favourite crafters and a local blocklist. Blocking hides a player's offers here and prevents direct AetherExchange exchanges. They can still see public broadcasts. Cancellations and timeouts are local observations and do not assign fault.
* **Both confirmed** means both add-ons reported **Completed** for the same live reservation, opposite sides and identical terms within the confirmation window. This records agreement between players. The server does not certify the result. With history enabled, the add-on can exchange that confirmation with your partner. Use **Disable confirmations** under **People & trust** to opt out.
* **/aex business** uses up to 100 recent completed receipts. Open a sale receipt and **Record costs**. Enter production cost and actual value recovered from buyer materials, including explicit zeroes when appropriate. Profit equals fees on costed sales plus materials recovered, less production costs and listed overhead. Uncosted sales are flagged. Purchase fees affect cash flow. Include purchases used for production in matching costs once. Remove overhead when it no longer applies.
* **Market heatmap** uses local observations, including revisions. Select a cell for units, demand, prices and current listings. Equipment preview compares levels and available stats. **Switch slot** checks paired items. Inspect tooltips for effects or missing data.
* **Sounds & alerts** offers game effects or a custom local .ogg or .mp3 effect. Enter a path relative to Interface\AddOns, for example MySounds/Chime.ogg, and preview before saving. Supply your own file. Alerts are quiet during combat and trades.

## Discord reports

Open **Workbench > Discord report**, **Settings > Discord report** or type **/aex report**. Pick a type, check the preview and add an optional short note. Select **Select report**, press **Ctrl+C**, paste with **Ctrl+V** into the intended Discord channel and review before posting. WoW sends no report automatically. Report text is kept out of saved variables. Change types to clear the optional note. Check for truncated text in the preview.

| Type | What goes into the preview |
| --- | --- |
| Bug report | Add-on and game versions, locale, screen and UI style. Remove the optional network counters if you prefer. Describe what you did and what went wrong. |
| Trade issue | Choose **Report** on a live listing or **Report trade** on a receipt for item, quantity, fee, material count and revision. The other player's name is excluded unless you explicitly include it. Cycle the reason from **Other issue** and send concerns privately to trusted moderators. A receipt is self-reported. |
| Realm snapshot | Up to four items from other players' current public offers and orders, ranked by demand, with available and wanted quantities and lowest fee-only unit asks. Guild orders, private deals, character names and direct offers are excluded. **Refresh data** updates the snapshot. |
| Sales recap | This character's recorded fees today and over the last seven UTC calendar days. Material values, player names, costs, account totals and private seller notes are excluded. |

Use **/aex report bug**, **/aex report trade**, **/aex report market** or **/aex report sales** to open a specific report. Notes are plain text. Keep names and private information out of the note unless you intend to share them.

The optional **AetherExchange Discord Sender** is a separate Windows tool. Paste your copied report and an authorized Discord text-channel webhook into the two fields. Check the destination, then choose **Post to Discord** and confirm. Never enter webhook URLs in WoW, chat or the report text. No webhook is required to paste the report straight into Discord.

### Scheduled public summaries

Scheduling is off by default. Open **Market tools > Discord schedule** and enable snapshot export. While Realm is active, WoW saves **AetherExchangeDigest** with the character settings on UI reload or logout. It contains only a timestamp and summary of other players' current public Realm offers and orders. A snapshot requires public data. Names, guild requests, private reports, notes and sales are excluded.

Open the separate Windows sender. Enter a trusted webhook, select **Schedule** and choose this character's **SavedVariables\AetherExchange.lua**. Review the preview and destination before starting. Keep the schedule window open. Each interval can post one newly saved snapshot up to two hours old. Stop the timer to prevent future posts. Disable export in WoW and reload to clear the saved snapshot.

## Marketplace basics

Install with WoW closed, then open **/aex**. The **Home** tab shows recent offers, shortcut buttons and active requests. Choose **Network** to see responding peers, Realm availability and traffic settings. Realm remains the default. Use **Workbench** for crafting, supply plans and trading records. Quotes, pre-craft reservations, guild orders and catalogues require version 4.0 on both sides. Public buy orders and profiles work from 3.0 onward. Basic ready-stock listings and reservations use the 2.1 protocol.

| Tab | What you can do |
| --- | --- |
| Home | See recent listings, open a new order and review up to 30 activity entries for this session. |
| Browse | Search by item or seller. Use Filters for category, quality, seller profession, lot fee, materials or favourites. Click options to cycle, Shift-click to reverse. Sort by fee, unit fee or recency. |
| Sell | Choose from bags, save drafts, list ready stock and manage requests. Select Bulk listings for the bag grid. My profile lets you choose two professions and a speciality. Sharing is optional and limited to when you have public Realm stock. |
| Orders | Review buyer requests, approve holds, manage reservations and record outcomes. Open Crafting orders to browse demand or post an order. |
| Favourites | Watch an exact item link or ID and save seller names. Your saved list is private. A link can specify a different variant from a plain ID. |
| Analytics | View today's, seven-day and lifetime sale fees. Open Sale history, Price history or the Profit calculator. |
| Settings | Adjust window scale, notification types, local price tracking, history, profile sharing, network traffic and launcher visibility. |

### Buy orders and competing quotes

1. Choose **Workbench > New buy order** for Realm or **Workbench > Guild board > New guild order** to limit delivery to guild members. Enter the exact output, quantity, maximum fee and materials you will give in the final trade. Check the audience and post. Each character can have five open orders, one per output, lasting 15 minutes.
2. Crafters can reply from **Orders > Crafting orders**, **Guild board** or **Recipe scanner**. Open your profession and choose **Scan profession** to match known outputs to orders. Expand categories on older profession screens. The scanner accumulates learned outputs for this session. Check recipe details, required reagents, yields and current skill yourself.
3. Choose **Send quote** to offer the exact terms at a fee within budget. The buyer receives it privately. In **Orders > Quotes & queue**, compare fees for the same order, open a quote, choose a crafter and confirm. Once the handshake succeeds, the public order closes and competing quotes are cancelled.
4. Wait until the queue shows **Reserved**. Both players should stay online. Reservations last up to 15 minutes and expire after prolonged loss of contact. This is a commitment between players without an escrow or payment guarantee. Keep the buyer's materials with the buyer. A crafter may mark the job in progress, check the recipe, gather their own supplies and craft manually.
5. The crafter chooses **Offer stock** in the job. Only finished stock matching the quantity in the crafter's bags can be offered. The buyer chooses **Review stock** and **Request trade**. Seller approval still creates the normal five-minute trade hold. Check the partner and exact terms in the game trade window. End a quote in the queue if either player needs to withdraw.

### Workbench tools

| Tool | How to use it |
| --- | --- |
| My templates | Save up to 40 sets of terms from the sell editor, even before crafting. **Use** opens a draft. **Manage** sets a low-stock reminder. Zero disables it. A crossing below the limit triggers one reminder until you replenish stock. |
| Catalogues | Publish up to six services from templates for 15 minutes. **Unpublish** stops sharing. Services carry your name, output, materials and fee. They are separate from ready stock. Drafting a Realm order from a service opens an editable form. Posting invites all connected crafters to respond. |
| Supply plans | Open your order under **My orders > View order > Supply plan**. Pick 1 to 90 days. The default is a reminder when due. **Reminder only** toggles automatic posting, which requires saving the auto-post plan. Each plan reuses the exact terms and audience. It checks while online, skips duplicates, avoids ongoing trades, and checks the original guild for guild orders. One successful post starts the next interval. Use **Remove** to stop future posts. Close any existing post separately. |
| Shopping list | Combine material needs, subtract bag counts once and choose **Float list**. Drag it elsewhere and page through missing items with the main window closed. A question mark means check bags manually. It hides for combat and trades. |
| Market report | Seven days of local observations. Lots are listings and revisions seen. Units wanted are quantities in observed public Realm orders. The change compares earliest and latest observed fee-only prices per unit. A missing baseline or zero initial price has no percentage. Hover over chart columns for details. |
| My receipts | Review up to 100 trades you personally marked completed since upgrading. Each includes partner, direction, time, item, quantity, fee, lot revision and material lines. |
| My characters | View totals for characters using the same account saved-variable file after they load 4.0. Older transaction counts and purchases are limited to retained history. You may exclude this character. |
| Diagnostics | Check the send queue, activity, throttle events, failed sends and recent Realm round-trip time. A locally accepted send does not prove delivery. |

### Faster browsing and pricing

**Ready now** filters for current lots that fit one trade and that you can cover with known bag contents and money. **Best deals** sorts matching variants by estimated cost per item including materials. Unknown totals follow priced lots. The Best marker requires two comparable totals. **Compact** shows seven rows instead of four. The output name reflects item quality when known. Use **Compare offers > Seller comparison** for side-by-side costs and personal notes.

Save a private note from a seller profile. Set **Price alert** from a listing or **Alert** in Favourites. This replaces the general item alert with a maximum fee for the whole lot. Check materials separately. Unwatching clears the limit. Adjust alerts under Settings. The minimap badge counts unseen events and clears when the exchange opens.

Drop a bag item into an item or material field to copy its link. Check quantity before saving. Drag the lower right corner to resize between 75% and 120%, subject to screen space.

**Fee advice & margin** in a price check compares two estimates. One uses the seven-day median fee-only price per unit times lot size. The other adds a 10% markup to production cost. Both deduct the value of buyer materials. It shows the higher available estimate with a floor of zero. Margin divides profit by fee plus material value. Missing costs remain unknown. Trying the suggestion only changes the calculator. Unit values entered and recalculated can also inform comparisons for this session.

### Fill a buy order with ready stock

1. Open **Home > New order**. Enter an item link or ID, quantity, maximum fee and the materials you will exchange at handover. Choose **Post Realm order**. Buyers can have five simultaneous orders, each for a different output. The orders last 15 minutes. Other connected players on 3.0 or newer can see your character name and proposed terms.
2. A crafter uses **Orders > Crafting orders > View order**. Craft manually using your own supplies. Once the exact finished item is in your bags, choose **Offer finished item**. This sends a direct listing to the buyer at the stated fee. A direct offer is a separate listing with its own expiry. The crafter can withdraw it in Sell.
3. Buyers can open **My orders > View order > Review matches** to see direct and other available offers that match quantities and materials within budget. Request one and wait for the seller to approve. This closes the matching request on the board. Closing an order manually removes the request only. It does not complete a sale.
4. Verify both sides and all amounts in the normal trade window. Never give materials ahead of the finished item. If you release a reservation you can post a fresh order.

### List several items

Choose **Sell > Bulk listings** and select up to twelve different items. Set quantities and an explicit fee for every lot. Use 0 for a free item. These listings accept money only. Use the single-item editor to request materials. All selected quantities, variant conflicts and trade capacity are checked before publication. Review the audience before listing. Expired available lots can be relisted from Sell in the same session with a fresh stock check and the original audience. Removed and held lots need separate review.

### Shopping, prices and earnings

Use **Add to materials** on offers and orders. Open **Materials** to see combined amounts and what is missing after counting your unlocked, unbound bag stock once. These session-only snapshots stay until removed. Check current terms again if costs or orders change.

**Price check** and **Profit check** can use Auctionator's local unit estimates. Enter missing prices in copper, silver or gold. Market cost is the fee plus the value of materials a buyer provides. Savings compare the auction value of the full output quantity with market cost. Seller profit subtracts total crafting cost from market cost. Open your profession for an eligible recipe estimate or enter a total cost manually. Recalculate after edits. Unknown inputs keep dependent totals unknown. Price edits in this screen are local estimates and never amend a listing.

**Price history** retains up to 600 observations without seller names. Direct and private deals are excluded. Charts show up to seven recent observations for the exact variant, split into fee-only listings and listings requiring materials. **Lower** compares a fee-only listing to the previous observed fee-only unit price. These are asking prices. Materials can differ between listings. Tracking can be paused or cleared in **Settings > Market data**.

Earnings use UTC calendar days. The rolling week includes today and the previous six days. Lifetime starts with completed sales still in your old history and includes future sales recorded while enabled, even after individual records roll out of the 100-entry log. Clearing Sale history also resets earnings. Earlier deleted entries cannot be reconstructed. Purchases, cancellations and unconfirmed trades do not count.

**Smart traffic** is on by default. It gives active peers priority, renews connections with compact summaries and reserves capacity for discovery. Realm still uses add-on whispers. Other new listing popups start off to limit noise. Favourite, order, buyer and hold notifications start on. Brief popups are suppressed during combat or trading. While the window is open, check Activity and Orders.

## Offline players

An offline rejection stops retries, clears queued messages for that recipient and ends affected requests or reservations. The failed address stays paused for this session until a fresh direct introduction or a deliberate retry. For a direct sale, check **Sell** and review the saved draft before relisting. A completely silent directory entry gets at most two discovery attempts while it stays on the roster.

The add-on matches the game's localized player-unavailable message to the exact recipient of a recent add-on whisper. It filters one matching line per send for up to four seconds. A manual whisper to that same name during those seconds can be indistinguishable. Other names and unrelated system messages remain visible. No chat log or offline list is saved.

## First trade

For Realm, both players need AetherExchange 2.1 or newer with the market and Realm enabled. Open **/aex > Network** to see how many other players have responded. No codes, clipboard, external account or visible chat messages are required.

1. **Sell** - select **Choose from bags** or **Sell > New listing > Bags**. Select an unlocked, unbound item you can trade. Set one lot's quantity and fee. Use a fee such as `25g 1s 2c` or `0`.
2. **Check the materials** - with your own profession open, selecting an item can fill a learned recipe with one unambiguous fixed yield. Check the quantities. Press Tab or Enter after changing the amount. Use **Read recipe** to retry, or add materials from bags or by item link or ID. Use + and - to adjust counts. A blank material list means a fee-only sale.
3. **Publish** - select **Save private draft**, check the finished item and choose **Audience**. **Realm** is selected by default when sharing is enabled. Choose a smaller audience if needed. Check who will receive the listing, verify tradability in the game and select **List item**. Only explicitly listed lots are shared.
4. **Buy** - open **Browse**. Search by item, ID, item link or seller. **Review** shows the fee, each required material, bag counts and shortages. **Request trade** sends an add-on request to the seller. You can still request a lot while gathering missing materials.
5. **Reserve** - the seller opens **Orders** and chooses **Approve** for one buyer. Both copies pin the same terms automatically. The seller can see when the buyer acknowledges them. Competing buyers lose access to the lot. A hold lasts at most five minutes and ends no later than the listing.
6. **Trade** - meet the player, open the normal WoW trade and inspect both sides. Exchange everything together. Each player moves their own items, enters their own money and decides whether to accept. After closing, choose the actual outcome under **Orders**. Use **Unresolved** when uncertain.

**Quick guide** explains these steps in game and returns to your form. Use Tab or Shift+Tab between fields. A brief notice can appear while the exchange is closed. It does not open a window or take keyboard focus.

## Reach and availability

| Audience | Who receives a listing |
| --- | --- |
| **Realm** | Connected players running 2.1 or newer on your realm, including players outside your guild or group |
| Guild + group | Your guild and current party or raid |
| Guild | Guild members |
| Group | Current party or raid members |
| One player | One named player. Select **Use target** or enter a character name. Include the realm for another realm. |
| Private | Only this character. Choose a buyer manually to prepare your local checklist. |

**Realm discovery** starts automatically, even with the window closed. AetherExchange joins the temporary **AetherXNet** channel and uses one channel slot to look up player names. Membership can be visible to others in that channel. The add-on never posts listings in channel chat. Sellers send their own listings to connected players through direct add-on messages. Requests and holds travel directly between buyer and seller. Guild or group introductions can also connect same-realm players.

**Network** shows responding players, their available Realm listings and your listed Realm lots separately. The connected count excludes you. A directory can be active with zero other players. Joining a busy market takes time. If the roster is missing, click **Refresh market** outside combat to request it. Check for an available channel slot. Server rules, separate rosters, restricted messages and traffic can limit reach. The add-on keeps at most 800 incoming listings and tracks up to 2,048 potential connections. The in-game directory is peer-to-peer. The separate board can host an offline catalogue. In a small directory, if a seller stops responding, unrefreshed listings disappear after about 105 seconds, and active connections expire after about 155 seconds. Idle 4.0 connections in Smart traffic mode can remain visible for up to 232 seconds.

Use **Network > Turn off Realm** after closing quotes, unpublishing services, closing crafting orders, withdrawing Realm listings and cancelling pending Realm requests. This setting applies to the current character. The add-on leaves the channel only if it joined it. Other audiences remain available. **Settings > Pause market** pauses all live sharing. Saved drafts stay private across upgrades.

AetherExchange sends structured data through WoW's add-on channels. Other compatible add-ons listening on the same channel may read the data. Only list information you intend to share with the chosen audience. A direct receipt means that the receiving add-on reported delivery. It does not prove that a player is ready, that an item is tradable or that a deal is complete.

A character can share up to 12 live lots, one per exact variant. Listings run for 15 minutes. The market requests current listings when you open it. **Refresh market** requests them again. Live sellers periodically update their listings. A quiet market may simply have no sellers. Check **Settings** for messaging availability. If the game restricts a channel, try a shared party or direct listing. **Pause market** stops sending and receiving after you withdraw live lots, close crafting orders and finish pending exchanges.

A request expires after three minutes at most. Requests without a response time out earlier. **Cancel**, **Decline**, **Release** and **Withdraw** end the corresponding state. Stock changes, expired or disconnected reservations, and changed terms call for another stock check. If a message is lost, the listing or reservation may remain visible briefly until the next update or timeout. Confirm the actual details in game.

## Pricing and safety

Results group variants and order identical item keys by fee. Check quantities. **Compare offers** accounts for the difference in materials. If available, Auctionator's local estimates can fill prices for differing materials. Review or replace them with your own prices and choose **Update prices**. A missing price stays unknown. No auction scans or purchases are triggered.

Use **Private deal** when the other player lacks AetherExchange. Enter the seller, item, materials and fee yourself, then pin the agreed terms. **Use target** only fills a name field. It never replaces the actual trade partner check. Checklists exceeding six transferable slots per player cannot be pinned.

**This release keeps the manual trade checklist.** It reads available trade data and flags observed discrepancies. It withholds a positive match until the exact game build and locale have passed separate two-player checks. Compare names, realms, item variants, counts and copper in the native window. Use the checklist arrows for all pages. The service slot is excluded. If there is no space beside the trade, native controls take priority.

The add-on never sends ordinary chat, starts or accepts a trade, moves goods, sets money, crafts or records success automatically. Closing a trade cannot generate income. The restock view uses reported receipts and eligible bag counts. Fee income counts only self-reported completed sales and excludes material values.

## Install and local data

With WoW closed, extract the release ZIP into `_forever_\Interface\AddOns`. Verify `AddOns\AetherExchange\AetherExchange.toc` and fully restart WoW. This build targets interface 16001. Existing 1.1, 2.0, 2.1, 3.0, 4.x and 5.x drafts, launcher preferences and history retain their per-character format. Saved drafts return for review, never as automatic listings.

AetherExchangeDB stores per-character settings, a local ID counter, drafts, templates, personal notes, recurring plans, price limits, shopping lists, recent searches, saved recipe inputs, trust and block lists, overhead and optional history. The market data controls cover both price observations and up to 600 public demand observations. Use **Clear history** to remove receipts, trade history and personal totals for this character. AetherExchangeAccount stores only character names and aggregate counts and fees locally. The add-on shares listings, orders, service terms, shops, auctions and selected confirmations with their intended audiences. History keeps up to 100 outcomes with date, item, quantity, fee and result. Disable recording in **Settings** or clear past outcomes in **Analytics > Sale history**. Unsaved carts, active projects, active listings, reservations, other players' offers, pending outcomes and price edits are session-only. With history enabled, one recovery reminder can persist until the hold expires. Optional exports have separate saved fields. Inventory, raw receipts and private notes are excluded from automatic exports. No chat logs are collected.
