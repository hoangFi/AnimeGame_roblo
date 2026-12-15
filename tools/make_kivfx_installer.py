"""Sinh tools/InstallKiVFXTest.lua: chay bang Studio > Window > Script > Run Script (hoac dan vao Command Bar).
Tao ReplicatedStorage.Shared.KiVFX (ModuleScript) + StarterPlayerScripts.DevKiVFX (LocalScript)."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
mod = (ROOT / 'src/ReplicatedStorage/Shared/KiVFX.lua').read_text(encoding='utf-8')
dev = (ROOT / 'tools/DevKiVFX.client.lua').read_text(encoding='utf-8')
assert ']====]' not in mod + dev
out = f'''local RS=game:GetService("ReplicatedStorage")
local shared=RS:FindFirstChild("Shared") or Instance.new("Folder",RS);shared.Name="Shared"
local old=shared:FindFirstChild("KiVFX");if old then old:Destroy() end
local m=Instance.new("ModuleScript");m.Name="KiVFX";m.Source=[====[{mod}]====];m.Parent=shared
local sps=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local o2=sps:FindFirstChild("DevKiVFX");if o2 then o2:Destroy() end
local l=Instance.new("LocalScript");l.Name="DevKiVFX";l.Source=[====[{dev}]====];l.Parent=sps
print("[KiVFX] installed")
'''
(ROOT / 'tools/InstallKiVFXTest.lua').write_text(out, encoding='utf-8')
print('INSTALLER_OK', len(out))
