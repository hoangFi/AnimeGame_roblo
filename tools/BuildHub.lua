-- Edit mode: rebuild ONLY the hub. InstallScripts.lua must be installed first.
local builder=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("HubBuilder"))
builder.Rebuild()
print("[Hub] Rebuilt basketball park. Player plots and all station styles preserved.")
