"""Alternative to a standalone Lua 5.1 interpreter. Requires Python with lupa."""
import os
from pathlib import Path
import sys
from lupa.lua51 import LuaRuntime
os.chdir(Path(__file__).resolve().parent)
for script in ("X03.lua", "X08.lua", "Integration.lua", "Glass.lua", "Marketplace.lua"):
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.execute(Path(script).read_text(encoding="utf-8"), *sys.argv[1:], name="@"+script)
