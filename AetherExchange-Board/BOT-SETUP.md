# Switching on the Discord lookup bot

The bot adds one command, **/aex**, to one Discord server. A member with the role you choose can search the community board's saved Realm stock, storefronts and price history. Replies are visible only to the person who asked. The bot never posts on its own, never changes the board and never talks to WoW.

It reads the board's database directly, so it runs on the same computer as the board. **Set up and fill the board first** (see [README.md](README.md)); with an empty board every search answers "No match."

Allow about ten minutes.

## 1. Create the Discord application

1. Open the [Discord Developer Portal](https://discord.com/developers/applications) and choose **New Application**. Name it, for example, *AetherExchange Lookup*. Use an application only for this bot: starting it replaces that application's command list for your server.
2. Open **Bot**. Leave all three **Privileged Gateway Intents** off; the bot needs none.
3. Turn **Public Bot** off so only you can add it to a server.
4. Choose **Reset Token** and copy the token. Treat it like a password. You will paste it once, in step 4.

## 2. Add it to your server

Open **OAuth2 > URL Generator**, tick **bot** and **applications.commands**, and tick no permissions. Open the generated link, which has this shape, and pick your server:

```
https://discord.com/oauth2/authorize?client_id=YOUR_APPLICATION_ID&scope=bot+applications.commands&permissions=0
```

## 3. Collect two IDs

In Discord, turn on **User Settings > Advanced > Developer Mode**. Then:

- Right-click your server's name and choose **Copy Server ID**.
- In **Server Settings > Roles**, create or pick the role for board members, open its menu and choose **Copy Role ID**. Give that role only to people you have provisioned on the board. To let every member of the server use the command, use the server's own ID as the role ID: it is the ID of the built-in @everyone role.

## 4. Fill in the settings

In this folder, copy `.env.example` to `.env` and fill in the three values. Leave `AEX_BOARD_DB` blank unless your board uses a custom database path, in which case use the same path here.

`.env` stays on this computer. It is ignored by git. Do not put it in the WoW folder, a screenshot or a chat message. If the token is ever exposed, choose **Reset Token** again and update `.env`.

## 5. Install and start

Python 3.11 or newer.

**On Windows**, double-click `setup-bot.cmd` once (it installs what the bot needs and opens `.env` in Notepad), then `start-bot.cmd` whenever you want the bot online. Or by hand:

```
python -m venv .venv
.venv\Scripts\activate          (Windows)      source .venv/bin/activate   (macOS, Linux)
python -m pip install -r requirements-bot.txt
python -B start-bot.py
```

If a value is missing or an ID is not a number, the start script says which one and stops. Otherwise the bot connects and registers **/aex** in your server within a few seconds. Leave the window open; closing it stops the bot.

## 6. Try it

In your server type **/aex**, pick **Market**, **Shops** or **Price history by item ID**, and enter a search. Price history needs the exact item ID or variant. Without the role you get "Board member role required."

To check the command offline, without a token: `python -B BotChecks.py`.

## Keeping it running

On an always-on Linux host, a systemd unit keeps it up:

```
[Unit]
Description=AetherExchange Discord lookup
After=network-online.target

[Service]
WorkingDirectory=/opt/aetherexchange/AetherExchange-Board
ExecStart=/opt/aetherexchange/AetherExchange-Board/.venv/bin/python -B start-bot.py
Restart=on-failure
User=aex

[Install]
WantedBy=multi-user.target
```

## If something goes wrong

| What you see | What to do |
| --- | --- |
| `Missing: AEX_BOT_TOKEN` (or another name) | Fill that line in `.env`. |
| `discord.py is not installed` | Activate the environment from step 5 and run the `pip install` line again. |
| `Improper token has been passed` | The token is wrong or was reset. Copy a new one into `.env`. |
| `/aex` does not appear | Re-open the invite link and confirm **applications.commands** was ticked, and that `AEX_GUILD_ID` is this server. |
| "Board member role required." | Give yourself the role, or correct `AEX_ROLE_ID`. |
| Always "No match." | The bot is reading a different or empty database. Make `AEX_BOARD_DB` match the board, and publish some stock. |
