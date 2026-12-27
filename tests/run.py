from lupa.lua51 import LuaRuntime
from pathlib import Path
LuaRuntime().execute(Path('tests/run.lua').read_text())
