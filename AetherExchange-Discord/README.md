# AetherExchange Discord Sender 7.0.0

An optional Windows app for posting a reviewed report or scheduling selected reports to a Discord text channel. You can also skip this app and paste directly into Discord.

## Post a report

1. In WoW, type **/aex report** or open **Workbench > Discord report**. Choose a report and add a short note if useful. Use a private moderation channel for trade concerns.
2. Click **Select report** and press **Ctrl+C**. Open **AetherExchange-Discord.exe** outside WoW and paste into **Report preview** with **Ctrl+V**. Review the whole report.
3. Use a webhook for a Discord text channel you are authorized to post to. If you manage the server, use **Server Settings > Integrations > Webhooks**, create or select a webhook, confirm the destination channel and copy its URL. [Discord's webhook setup guide](https://support.discord.com/hc/en-us/articles/228383668-Intro-to-Webhooks)
4. Paste the URL only in the masked webhook field. Choose **Post to Discord** and verify the webhook ID before confirming. Cancel to leave the report unsent. Confirmed success shows a Discord message ID and clears the report.
5. **Clear both fields** or close the sender when done. Keep your webhook private. Replace it in Discord if it was shared accidentally.

The tool accepts standard discord.com text-channel webhooks. It uses a single HTTPS POST, requests confirmation, formats a rich embed and disables mentions, and refuses redirects. Manual posting uses only the two fields. The sender never stores credentials or a report log and never retries a failed post. The normal Windows clipboard and any clipboard history are separate from this tool. [Discord webhook execution reference](https://docs.discord.com/developers/resources/webhook#execute-webhook)

If the result is uncertain, check the channel before trying again. Forum and media channels require additional routing and are unsupported. The tool is independent of the WoW add-on. Keep it outside Interface\AddOns.

## Schedule reports

1. In WoW open **Home > Preferences > Discord exports**. Enable only the reports you intend to share. Wait until eligible data is available. Type **/reload** or log out.
2. In the sender enter an authorized webhook and choose **Schedule**. Select the character file under _forever_\WTF\Account\<account>\<realm>\<character>\SavedVariables\AetherExchange.lua. Keep the whole file private.
3. Click **Report** to cycle categories. Changing category resets its default interval. Click **Interval** to cycle from 15 minutes through weekly. Review the destination and preview before choosing **Start schedule**. Keep the window open.
4. The first check happens after the selected interval. When due, the sender waits for a newly saved snapshot no more than two hours old. Daily and weekly schedules still need recent UI reloads or logouts. The sender reads only the selected digest from the file as text. It never executes Lua or sends the file.
5. Stop the schedule or close the window to prevent future posts. Disable export and reload to remove the digest on disk. Clear your webhook when finished. Check the destination after an error before restarting.

| Category | Default interval | Included data |
| --- | --- | --- |
| Realm | Daily | Up to four active public items observed from other players. |
| Merchant | Weekly | Private sale fees over seven UTC days and count of recent sale receipts. |
| Guild | 30 minutes | Your guild project ID, item IDs, quantities and progress. Requires a current project. |
| Price | 15 minutes | The most recent public Realm lot that met a configured alert during export. |
| Listing | 15 minutes | Up to four of your public Realm lots with quantity, fee and material type count. Confirm stock again in game. |
| Store | 2 hours | Your public shop name, full character name and current lot count. |
| Auction | 1 minute | Public reverse auction request, maximum fee and closing time in server epoch seconds. Expired auctions are skipped. |
| Supply | 30 minutes | Your weekly or standing guild item targets and recorded deliveries. |
| Weekly | Weekly | The most active public items by seven-day observations and requested quantity. |

Select **More schedules** in the add-on for the five extra categories. Choose one, three or five minutes for Auction. The sender skips an auction that has already ended. Use a longer in-game bidding window to allow for saving and the first scheduled check. Price and listing digests are saved observations and do not reserve stock. Reload before the next delivery. Each sender window targets its own webhook. Run separate instances to route listings, advertisements and private reports to different channels.

Store includes the seller name. Keep Merchant, Guild, Supply and Price reports in appropriate private channels. One schedule runs per open sender window. Trade disputes always require manual review and confirmation. No webhook, posting history or credentials are included.

## Source and verification

The portable executable is locally compiled and unsigned. The C# source and offline tests are included. They use Windows Forms and .NET Framework 4.8. The tests use a simulated HTTP handler. They send no live posts.

To rebuild from this extracted folder in PowerShell, run the following commands.

~~~powershell
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$options = @('/nologo','/optimize+','/warnaserror','/r:System.Net.Http.dll','/r:System.Drawing.dll','/r:System.Windows.Forms.dll','/r:System.Web.Extensions.dll','/resource:AetherExchange-Icon.png,Exchange.png')
& $csc @options /target:winexe /out:AetherExchange-Discord.exe DiscordSender.cs Scheduler.cs
& $csc @options /target:exe /main:Checks /out:SenderChecks.exe DiscordSender.cs Scheduler.cs SenderChecks.cs
& .\SenderChecks.exe
~~~
