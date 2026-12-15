--[[
	Toán học cho đường bay vòng cung của bóng.

	Đường bay: ngang tuyến tính, dọc là parabol đi qua P0 -> P1 và đạt đỉnh
	cao hơn điểm cao hơn trong 2 đầu `apexHeight` stud.

	ShotArc.new(p0, p1, apexHeight) -> arc
	arc:At(t)            vị trí tại t ∈ [0, 1]
	arc:ApplyToBeam(beam, att0, att1)
	                     đặt 2 Attachment + CurveSize để Beam vẽ đúng parabol
	                     (parabol bậc 2 = Bezier bậc 2 -> đổi sang Bezier bậc 3 cho Beam)
	                     att0 / att1 phải nằm trong một part KHÔNG xoay đặt ở gốc toạ độ.
]]

local ShotArc = {}
ShotArc.__index = ShotArc

function ShotArc.new(p0, p1, apexHeight)
	local self = setmetatable({}, ShotArc)
	self.P0 = p0
	self.P1 = p1
	local y0, y1 = p0.Y, p1.Y
	local yMax = math.max(y0, y1) + apexHeight
	local h = yMax - y0
	local dy = y1 - y0
	-- y(t) = y0 + b t + a t^2, đạt cực đại yMax
	local b = 2 * h + 2 * math.sqrt(math.max(h * (h - dy), 0))
	local a = dy - b
	self.A = a
	self.B = b
	self.ApexY = yMax
	-- điểm điều khiển Bezier bậc 2
	local mid = (p0 + p1) / 2
	self.Q = Vector3.new(mid.X, y0 + b / 2, mid.Z)
	return self
end

function ShotArc:At(t)
	local horiz = self.P0:Lerp(self.P1, t)
	local y = self.P0.Y + self.B * t + self.A * t * t
	return Vector3.new(horiz.X, y, horiz.Z)
end

-- Đặt CFrame cho attachment sao cho trục X (Axis) hướng theo `dir`
local function axisCFrame(pos, dir)
	local x = dir.Unit
	local up = math.abs(x.Y) > 0.99 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
	local z = x:Cross(up).Unit
	local y = z:Cross(x).Unit
	return CFrame.fromMatrix(pos, x, y)
end

-- Vẽ đoạn [0, t] của đường cong lên Beam (đường mọc dần theo quả bóng).
-- Đoạn con của Bezier bậc 2 vẫn là Bezier bậc 2 (De Casteljau): Q' = P0 + t (Q - P0), đích = B(t)
function ShotArc:ApplyPartial(beam, att0, att1, t)
	t = math.clamp(t, 0.001, 1)
	local p0 = self.P0
	local q = p0 + (self.Q - p0) * t
	local p1 = self:At(t)
	local c1 = p0 + (q - p0) * (2 / 3)
	local c2 = p1 + (q - p1) * (2 / 3)
	local d0, d1 = c1 - p0, p1 - c2
	if d0.Magnitude < 1e-3 or d1.Magnitude < 1e-3 then
		return
	end
	att0.CFrame = axisCFrame(p0, d0)
	att1.CFrame = axisCFrame(p1, d1)
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.CurveSize0 = d0.Magnitude
	beam.CurveSize1 = d1.Magnitude
end

function ShotArc:ApplyToBeam(beam, att0, att1)
	local p0, p1, q = self.P0, self.P1, self.Q
	local c1 = p0 + (q - p0) * (2 / 3)
	local c2 = p1 + (q - p1) * (2 / 3)
	local d0 = c1 - p0
	local d1 = p1 - c2
	att0.CFrame = axisCFrame(p0, d0)
	att1.CFrame = axisCFrame(p1, d1)
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.CurveSize0 = d0.Magnitude
	beam.CurveSize1 = d1.Magnitude
end

return ShotArc
