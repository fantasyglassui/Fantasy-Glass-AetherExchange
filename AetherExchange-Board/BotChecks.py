import asyncio, tempfile, json
from contextlib import closing
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import AsyncMock,patch
import Bot,Board
async def test():
    with tempfile.TemporaryDirectory() as root,patch.object(Bot.time,"time",return_value=1900000000):
        Board.DATABASE=Path(root)/"bot.db"
        with closing(Board.db()) as c,c:
            Board.account(c,"Forge-Test")
            Board.transact(c,"Forge-Test",dict(cmd="publish",stamp="1900000000",body="Forge-Test\n1|2|901|3|300|Ore"),1900000000)
            Board.transact(c,"Forge-Test",dict(cmd="shop",title="Ember",description=""),1900000000)
        client,cmd=Bot.build(1234,99)
        assert len(client.tree.get_commands(guild=Bot.discord.Object(id=1234)))==1
        fake=SimpleNamespace(guild_id=1234,user=SimpleNamespace(roles=[]),response=AsyncMock(),followup=AsyncMock())
        await cmd.callback(fake,"stock","Ore")
        assert fake.response.send_message.await_count==1 and not fake.followup.send.called
        fake.user.roles=[SimpleNamespace(id=99)]
        for section,q,expect in (("stock","Ore","300 copper"),("price","901","100 copper"),("shop","Ember","Forge-Test")):
            await cmd.callback(fake,section,q)
            msg=fake.followup.send.await_args
            assert msg.kwargs["ephemeral"] and expect in msg.args[0] and msg.kwargs["allowed_mentions"].everyone==False
        await client.close()
        print("PASS  Discord command registration tree, role restriction, market, storefront and price queries with private mocked replies")
asyncio.run(test())
