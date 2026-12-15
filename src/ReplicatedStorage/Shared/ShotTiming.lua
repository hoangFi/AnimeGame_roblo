--[[
	ShotTiming: hàm thuần dùng chung server + client để server và client thấy CÙNG một vị trí thanh.
	  ShotTiming.Position(elapsed) -> 0..1   (sóng tam giác, bắt đầu từ đáy)
	  ShotTiming.Grade(pos)        -> "Perfect" | "Great" | "Good" | "Bad" | "Miss"
	  ShotTiming.Bands()           -> danh sách vùng để client vẽ thanh
]]

local Shooting = require(script.Parent:WaitForChild("Config"):WaitForChild("Shooting"))

local ShotTiming = {}

local ORDER = { "Perfect", "Great", "Good", "Bad" } -- hẹp → rộng

function ShotTiming.Position(elapsed)
	local p = (elapsed % Shooting.Period) / Shooting.Period
	return p < 0.5 and p * 2 or 2 - p * 2
end

function ShotTiming.Grade(pos)
	local d = math.abs(pos - Shooting.Target)
	for _, name in ipairs(ORDER) do
		if d <= Shooting.Zones[name] then
			return name
		end
	end
	return "Miss"
end

function ShotTiming.Bands()
	local out = {}
	for i = #ORDER, 1, -1 do -- rộng trước để vẽ chồng, hẹp nằm trên
		local name = ORDER[i]
		local hw = Shooting.Zones[name]
		out[#out + 1] = {
			name = name,
			from = math.max(0, Shooting.Target - hw),
			to = math.min(1, Shooting.Target + hw),
		}
	end
	return out
end

return ShotTiming
