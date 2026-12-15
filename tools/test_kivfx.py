"""Chay thu KiVFX tren gia lap Roblox toi thieu (Lua 5.4 qua lupa). Bat loi goi ham/thuoc tinh sai, khong do hieu nang.
python tools/test_kivfx.py  -> in KIVFX_OK neu qua."""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute('arg={"%s"}' % (ROOT / 'src/ReplicatedStorage/Shared/KiVFX.lua').as_posix())
lua.execute((ROOT / 'tools/test_kivfx_offline.lua').read_text(encoding='utf-8'))
