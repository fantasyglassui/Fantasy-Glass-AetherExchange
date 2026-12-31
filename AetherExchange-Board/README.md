# AetherExchange 7.0 community board

This optional board lets a group browse saved Realm stock while the merchant is offline. It operates separately from the in-game market. Nobody needs a board key in WoW. Installing the add-on creates no host, account or background process.

## Run privately

Use Python 3.11 or newer and PowerShell from this folder. Replace Name-Realm with the character's exact full name. The local Python installation is available through the executable in the Python313 folder if Python is missing from PATH.

~~~powershell
python -B Board.py add "Name-Realm"
python -B Board.py serve
~~~

Open [the local board](http://127.0.0.1:8766/) and enter the private access key from the first command. Re-running add rotates the key. Never use a WoW password. Stop the server with Ctrl+C. The database defaults to AetherExchange-Board.sqlite3 in your home directory. Set AEX_BOARD_DB to a database path to override it. Keep backups private.

The launcher binds only to this computer. Shared access requires a community host. Serve the callable Board:application using a production WSGI server behind a trusted HTTPS gateway with access controls, payload limits and request throttling. Keep the loopback launcher off the public internet. Use one community per database. Independently verify character ownership before provisioning accounts. Do not log authorization headers.

## Exchange offline snapshots

1. Use **/aex offline** to enable export. List your own public Realm lots. Reload the UI before those listings expire.
2. Sign in to your trusted board. Open **Publish my Realm stock** and select the character's SavedVariables\AetherExchange.lua. This client's script extracts the board field locally. Never send the full file. Select a file only on a trusted board because it contains private data.
3. Review your seller name, item, variant, materials, quantity, fee in copper, lot ID and revision before replacing earlier listings. Direct and guild listings are excluded. Snapshots remain visible up to 48 hours from capture. Use Withdraw on the board to remove a lot. Disabling the in-game export leaves previous posts online.
4. Search by item, variant or merchant. Reconfirm all terms with the seller in WoW. The board cannot hold items, process payments, verify character ownership or prove a trade occurred.
5. After trading, the buyer can report the purchase and the seller can confirm or dispute it. Only mutually confirmed sales count toward the merchant's public total. The last 200 records are displayed to each participant. The host controls the database. Board records are independent of in-game receipts.

## Mobile, shops and guilds

Use your community host's HTTPS URL on a phone. The loopback launcher only serves the computer running it. Searches cover merchant names, item names, keys, storefront descriptions and catalogue products. Members can maintain named storefronts with up to 48 offline products for 30 days. Catalogue entries are separate from the 48-hour stock snapshots. Merchant counts reflect two-sided board confirmations. Daily ranges cover up to 5,000 recent cash-only listing revisions over 30 days. They are asking prices. Watchlists are private, show matching lots on refresh and compare the fee per unit in copper.

An organizer creates a board guild, invites exact member names and assigns week-long supply goals. Invitees join explicitly. The organizer records a running total and can remove members or dissolve the guild. Board membership and contributions remain separate from in-game guild data. Supply plans, personal watches, private trades and guild records are excluded from bot search.

## Optional sync

Open **/aex offline** and enable the board export. Select your public lots and save by reloading or logging out. A single dash in the preview means no stock and replaces existing active listings with an empty set. If the export is off or the digest is missing, sync stops without withdrawing old listings. Remove previous posts on the board when needed.

~~~powershell
python -B Sync.py "C:/path/to/your/character/SavedVariables/AetherExchange.lua" --url "https://your-board.example/board" --watch
~~~

Use a trusted server. Omit the URL for the local board. The board key is entered at a masked prompt. Check the character, destination and preview before typing YES. Omit --watch for one publication. Watch mode checks the saved snapshot every minute and publishes only a newer timestamp until stopped with Ctrl+C. It stops on a mismatched or invalid file or an error. Only the saved board digest is decoded and sent.

## Optional Discord lookup

Use a dedicated bot application for a single trusted Discord guild. Give the lookup role only to authorized board members. The bot reads the same SQLite database on the host. Keep its token out of game files. In a private Python environment install **python -m pip install -r requirements-bot.txt**. Provide AEX_BOT_TOKEN, AEX_GUILD_ID and AEX_ROLE_ID in the host environment. Use the same AEX_BOARD_DB as the board. Start **python -B Bot.py**. Starting the bot synchronizes this application's guild command list, so keep it separate from other bots. See [Discord application commands](https://docs.discord.com/developers/interactions/application-commands) and [discord.py interactions](https://discordpy.readthedocs.io/en/stable/interactions/api.html).

Use **/aex** in Discord with a Market, Shops or Price history section and a search term. Price history takes the exact item ID or variant. The response is private to the requester. The bot does not modify the board or send chat in WoW. Use **python -B BotChecks.py** with the dependency installed for a local command test without a token.

## Moderator commands

~~~powershell
python -B Board.py disputes
python -B Board.py void 42
python -B Board.py remove "Name-Realm/1234567890/2"
python -B Board.py disable "Name-Realm"
~~~

Disputes lists contested record IDs. Void excludes a record from confirmation counts. Remove suppresses a listing revision. Disable revokes member access and hides current listings. Historical data persists across restarts. The host manages retention, backups and deletion requests.

Run **python -B Checks.py** for an isolated temporary database test. Run **node BoardUI.js** from this folder for simulated document and request checks. Board.txt contains a synthetic export for testing. No test accounts are added to the host database.
