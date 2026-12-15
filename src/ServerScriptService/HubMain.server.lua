-- Independent hub startup: no changes to the existing plot/gameplay services.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local services=script.Parent:WaitForChild("Services")
require(shared:WaitForChild("HubBuilder")).Ensure()
require(services:WaitForChild("HubService")).Init()
