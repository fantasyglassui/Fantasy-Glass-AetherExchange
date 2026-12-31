"""Read-only, guild-scoped board lookup. Requires a dedicated Discord application."""
import os,json,asyncio,time
from contextlib import closing
import discord
from discord import app_commands
import Board

def lookup(kind,query):
    q=query.strip().casefold()
    if not q or len(q)>96: return "Enter part of an item, variant or merchant name."
    now=int(time.time())
    results=[]
    with closing(Board.db()) as c:
        if kind=="stock":
            for row in c.execute("SELECT l.* FROM lots l JOIN members m ON m.name=l.owner WHERE m.active=1 AND l.active=1 AND l.stamp>? ORDER BY l.stamp DESC",(now-172800,)):
                t=json.loads(row["terms"])
                if q in " ".join((t["name"],t["key"],row["owner"])).casefold():
                    results.append(f'{row["owner"]} / {t["qty"]} x {t["name"][:65]} / {t["fee"]} copper + {len(t["mats"])} material types')
                    if len(results)==5: break
        else:
            data=Board.public(c,now)
            if kind=="shop":
                for r in data["shops"]:
                    if q in (r["owner"]+" "+r["title"]).casefold():
                        results.append(f'{r["title"]} / {r["owner"]} / {r["agreements"]} confirmed sales')
                for r in data["products"]:
                    if q in (r["label"]+" "+r["key"]).casefold():
                        results.append(f'Catalogue / {r["owner"]} / {r["qty"]} x {r["label"]} / {r["fee"]} copper')
            elif kind=="price":
                for r in data["prices"]:
                    if r["key"]==q:
                        day=time.strftime("%Y-%m-%d",time.gmtime(r["day"]*86400))
                        results.append(f'{day} / {r["low"]}-{r["high"]} copper per unit / {r["n"]} cash asks')
    return discord.utils.escape_markdown("\n".join(["Board snapshots only. Recheck in WoW."]+(results[:5] or ["No match."])))[:1800]

def build(guild_id,role_id):
    guild=discord.Object(id=guild_id)
    class Reader(discord.Client):
        async def setup_hook(self):
            await self.tree.sync(guild=guild)
    client=Reader(intents=discord.Intents.none(),allowed_mentions=discord.AllowedMentions.none())
    client.tree=app_commands.CommandTree(client)
    @client.tree.command(name="aex",description="Search AetherExchange board snapshots",guild=guild)
    @app_commands.choices(section=[app_commands.Choice(name=n,value=k) for n,k in [("Market","stock"),("Shops","shop"),("Price history by item ID","price")]])
    async def search(interaction:discord.Interaction,section:str,query:str):
        # Role IDs come from the interaction itself: with no gateway intents the server's roles are never cached,
        # so member.roles is empty. The server's own ID is its @everyone role.
        held={getattr(r,"id",None) for r in getattr(interaction.user,"roles",())}|set(getattr(interaction.user,"_roles",()))
        if interaction.guild_id!=guild_id or not (role_id==guild_id or role_id in held):
            await interaction.response.send_message("Board member role required.",ephemeral=True)
            return
        await interaction.response.defer(ephemeral=True)
        text=await asyncio.to_thread(lookup,section,query)
        await interaction.followup.send(text,ephemeral=True,allowed_mentions=discord.AllowedMentions.none())
    return client,search

if __name__=="__main__":
    client,_=build(int(os.environ["AEX_GUILD_ID"]),int(os.environ["AEX_ROLE_ID"]))
    client.run(os.environ["AEX_BOT_TOKEN"])
