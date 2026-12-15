-- Resolve the hoop assigned to a lane. Older places retain their shared hoop.
local Targets = {}
function Targets.Hoop(plot, index)
	if not plot then return nil end
	local slots = plot:FindFirstChild("Slots")
	local pad = slots and slots:FindFirstChild("Slot_" .. tostring(index or 1))
	local reference = pad and pad:FindFirstChild("Hoop")
	return (reference and reference:IsA("ObjectValue") and reference.Value) or plot:FindFirstChild("Hoop")
end
function Targets.Rim(plot, index)
	local hoop = Targets.Hoop(plot, index)
	return hoop and hoop:FindFirstChild("Rim")
end
return Targets
