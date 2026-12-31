"""Verify the bot's role gate on Discord-shaped interactions, with the bot's real (empty) gateway intents.
The bot's own BotChecks.py fakes the member's role list, which hides how discord.py builds it.
Needs discord.py. Usage: python3 tools/check_bot_roles.py"""
import asyncio, pathlib, sys, tempfile
from unittest.mock import AsyncMock

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "AetherExchange-Board"))
import discord, Bot, Board  # noqa: E402

GUILD, ROLE, OTHER, USER = 111111111111111111, 222222222222222222, 444444444444444444, 333333333333333333

def payload(roles, guild=GUILD):
    g = str(guild)
    return {"id": "1", "application_id": "2", "type": 2, "token": "t", "version": 1, "guild_id": g, "channel_id": "5",
            "guild": {"id": g, "features": [], "locale": "en-US"}, "locale": "en-US", "guild_locale": "en-US",
            "app_permissions": "0", "entitlements": [], "authorizing_integration_owners": {"0": g}, "context": 0,
            "attachment_size_limit": 10485760,
            "channel": {"id": "5", "type": 0, "guild_id": g, "name": "general", "position": 0, "permissions": "0"},
            "data": {"id": "9", "name": "aex", "type": 1, "options": []},
            "member": {"user": {"id": str(USER), "username": "u", "discriminator": "0", "avatar": None, "global_name": "U"},
                       "roles": [str(r) for r in roles], "joined_at": "2026-01-01T00:00:00+00:00", "deaf": False, "mute": False,
                       "flags": 0, "permissions": "0", "nick": None, "avatar": None, "pending": False, "premium_since": None,
                       "communication_disabled_until": None}}

async def allowed(role_id, member_roles, guild=GUILD):
    client, command = Bot.build(GUILD, role_id)
    state = client._connection
    state.user = discord.ClientUser(state=state, data={"id": "999", "username": "bot", "discriminator": "0", "avatar": None,
                                                       "bot": True, "verified": True, "mfa_enabled": False, "flags": 0, "global_name": None})
    inter = discord.Interaction(data=payload(member_roles, guild), state=state)
    inter._cs_response, inter._cs_followup = AsyncMock(), AsyncMock()   # the cached slots behind .response and .followup
    await command.callback(inter, "stock", "Ore")
    await client.close()
    return not inter.response.send_message.called and inter.followup.send.called

async def main():
    with tempfile.TemporaryDirectory() as d:
        Board.DATABASE = pathlib.Path(d) / "roles.db"
        cases = (("member holding the role is let in", ROLE, [ROLE], GUILD, True),
                 ("member with another role only is refused", ROLE, [OTHER], GUILD, False),
                 ("member with no roles is refused", ROLE, [], GUILD, False),
                 ("everyone role (the server's own ID) lets any member in", GUILD, [], GUILD, True),
                 ("a different server is refused even with the role", ROLE, [ROLE], OTHER, False))
        problems = []
        for name, role, roles, guild, want in cases:
            got = await allowed(role, roles, guild)
            if got != want: problems.append(f"FAIL {name}: allowed={got}, expected {want}")
    print("\n".join(problems) if problems else f"OK ({len(cases)} role cases)")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
