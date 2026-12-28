from pathlib import Path
from lupa.lua51 import LuaRuntime

suite = Path("tests/run.lua").read_text()
for locale in ("enUS", "itIT"):
    runtime = LuaRuntime()
    runtime.globals().TEST_LOCALE = locale
    runtime.execute(suite)
