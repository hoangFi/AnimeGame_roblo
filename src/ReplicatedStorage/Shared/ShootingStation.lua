-- One native Roblox model per design. Local front is +Z; shooter faces -Z.
-- Fixed anchors: StandingPad (0,.58,16.2), pole (0,.5,-23), Rim (0,10,-18.85).
local Styles = require(script.Parent.Config.StationStyles)
local Anime = require(script.Parent.AnimeStations) -- san anime (module rieng)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local White, Orange = Color3.fromRGB(250,244,225), Color3.fromRGB(255,151,32)
local Station = { Styles=Styles }

local function group(parent,name)
	local o=Instance.new("Model");o.Name=name;o.Parent=parent;return o
end
local function p(parent,name,size,cf,color,material)
	local o=Instance.new("Part")
	o.Name,o.Size,o.CFrame=name,size,cf
	o.Color,o.Material=color,material or M.SmoothPlastic
	o.Anchored,o.TopSurface,o.BottomSurface=true,Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	o.Parent=parent;return o
end
local function label(o,text,face,color)
	local g=Instance.new("SurfaceGui");g.Face=face or Enum.NormalId.Top
	g.SizingMode,g.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,35
	local t=Instance.new("TextLabel");t.Name="Text";t.Text=text;t.TextScaled=true
	t.Font,t.Size,t.BackgroundTransparency=Enum.Font.FredokaOne,UDim2.fromScale(1,1),1
	t.TextColor3=color or White;t.Parent=g;g.Parent=o
end
local function segment(parent,name,a,b,w,color,mat)
	local o=p(parent,name,V(w,w,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,mat)
	o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
	return o
end
local function ring(parent,name,cf,r,w,color,mat,vertical)
	for i=1,20 do
		local a,b=(i-1)*math.pi/10,i*math.pi/10
		local function at(t)return (cf*CF(math.cos(t)*r,vertical and math.sin(t)*r or 0,vertical and 0 or math.sin(t)*r)).Position end
		segment(parent,name,at(a),at(b),w,color,mat)
	end
end

-- Theme "Street" = san 01 da duyet (tools/art/slotcourt_blender.py, docs/reference/plot_redesign/slot_courts/01_compare.png):
-- vien be tong xam xen khoi cam ngan, khoi cam so o giua mat truoc, key cam rong, cung 3 diem rong,
-- cuoi san: 2 bon cay la tinh the, tuong be tong 4 khoi (2 khoi ngoai son vach cheo), hang rao luoi mat cao.
local function buildStreet(detail,s,L,P,slotIndex)
	local CON,CON_L=Color3.fromHex("9A9A9C"),Color3.fromHex("B2B2B4")
	local GREEN,GREEN_D=Color3.fromHex("5CC93A"),Color3.fromHex("3F9E2A")
	local MET=Color3.fromHex("4A4E57")
	local Y=.5 -- mat san
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color) -- vach son phang tren mat san
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function rod(name,a,c,d,color) -- ong tron tu a toi c
		local o=p(detail,name,V((c-a).Magnitude,d,d),CFrame.lookAt((a+c)/2,c)*A(0,math.pi/2,0),color,M.Metal)
		o.Shape=Enum.PartType.Cylinder;o.CanTouch=false;return o
	end
	-- vet nut nhua
	for _,c in ipairs({{-5,3,-2.6,1.2},{-2.6,1.2,-2.9,-1.6},{4.2,9,6.4,7.6},{3,-3,4.8,-4.4},{-6,-8,-4.2,-9.5}})do
		flat("Crack",P(c[1],Y+.012,c[2]),P(c[3],Y+.012,c[4]),.07,Color3.fromHex("34363B"))
	end
	-- key cam + vien kem, 3 cap vach cham, duong bien cuoi, cung 3 diem
	local KW,K0,K1=9,-20.95,-11
	local key=p(detail,"Key",V(KW,.02,K1-K0),L(0,Y+.01,(K0+K1)/2),s.Accent);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,K0),P(x,Y+.02,K1),.3,s.Paint)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.3,s.Paint)
	flat("Paint",P(-8.9,Y+.02,K0),P(8.9,Y+.02,K0),.3,s.Paint)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-19,-16.6,-14.2})do
		local t=p(detail,"KeyTick",V(.95,.03,.34),L(x*(KW/2+.85),Y+.02,z),s.Paint);t.CanCollide=false
	end end
	local RX,RZ,AZ=8.55,10,-13
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,K0),P(x,Y+.02,AZ),.3,s.Paint)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,s.Paint)
	end
	-- vien be tong (cao 1.2, day 1.2): 2 canh doc xen khoi cam ngan
	local H,T=1.2,1.2
	local CY=Y+H/2
	local SX=10.15-T/2
	local pattern={0,1,0,0,1,0,0,1,0} -- 1 = cam
	local tot=0;for _,o in ipairs(pattern)do tot=tot+(o==1 and .62 or 1) end
	local zf,zb=21.15-.75,-19.3
	for _,x in ipairs({-SX,SX})do
		local acc=0
		for _,o in ipairs(pattern)do
			local w=o==1 and .62 or 1
			local z0=zf+(zb-zf)*acc/tot;acc=acc+w
			local z1=zf+(zb-zf)*acc/tot
			b(o==1 and "CurbOrange" or "Curb",V(T,H,math.abs(z1-z0)-.1),L(x,CY,(z0+z1)/2),o==1 and s.Accent or CON,o==1 and M.SmoothPlastic or M.Concrete)
		end
	end
	-- mat truoc: 2 khoi moi ben + khoi cam so o giua (khong va cham: loi vao san), 2 khoi goc to hon
	local FZ=21.15
	for _,sx in ipairs({-1,1})do
		for k=0,1 do
			local x0,x1=sx*(1.85+k*3.5),sx*(1.85+(k+1)*3.5)
			b("FrontCurb",V(math.abs(x1-x0)-.1,H,T),L((x0+x1)/2,CY,FZ),CON,M.Concrete,false)
		end
		b("CornerBlock",V(1.5,H+.15,1.5),L(sx*SX,Y+(H+.15)/2,FZ),CON_L,M.Concrete,false)
	end
	local number=p(detail,"Number",V(3.6,H,T+.06),L(0,CY,FZ),s.Accent)
	number.CanCollide,number.CanTouch=false,false
	label(number,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	-- cuoi san: 2 bon cay o goc
	local BZ=-20.55
	for _,sx in ipairs({-1,1})do
		local x=sx*8.85
		b("Planter",V(2.6,1.7,2.4),L(x,Y+.85,BZ),CON_L,M.Concrete)
		b("Soil",V(2.2,.04,2),L(x,Y+1.72,BZ),Color3.fromHex("3B2E25"))
		for k,q in ipairs({{0,0,1.5},{-.55,-.35,1.05},{.55,-.35,1.15},{-.6,.4,1.2},{.6,.4,1},{0,-.6,.95},{0,.6,1.25},{-.9,0,.8},{.9,0,.85}})do
			b("Leaves",V(.5,q[3],.5),L(x+q[1],Y+1.7+q[3]/2-.15,BZ+q[2])*A(q[2]*.35,.3*k,-q[1]*.3),k%3==0 and GREEN_D or GREEN)
		end
	end
	-- tuong be tong 4 khoi, 2 khoi ngoai son 2 vach cheo cam (nhin tu truoc: "/")
	local WX,WT,WH,WZ=7.6,1.1,1.6,-21.15
	for i=0,3 do
		local x0,x1=-WX+2*WX*i/4,-WX+2*WX*(i+1)/4
		local xm=(x0+x1)/2
		b("Wall",V(x1-x0-.08,WH,WT),L(xm,Y+WH/2,WZ),CON,M.Concrete)
		if i==0 or i==3 then for _,k in ipairs({-1,1})do
			-- hinh binh hanh "/" phu het chieu cao tuong = 1 khoi giua + 2 WedgePart tam giac
			local w,d,y0,y1=.9,.75,Y+.15,Y+WH-.15
			local x0,zf,ym,h=xm+k*.85-(w+d)/2,WZ+WT/2+.03,(Y+.15+Y+WH-.15)/2,WH-.3
			b("SafetyStripe",V(w-d,h,.06),L(x0+(w+d)/2,ym,zf),s.Accent,nil,false)
			for side,cx in ipairs({x0+d/2,x0+w+d/2})do
				local o=Instance.new("WedgePart");o.Name="SafetyStripe";o.Size=V(.06,h,d)
				o.CFrame=L(cx,ym,zf)*(side==1 and A(0,math.pi/2,0) or A(0,0,math.pi)*A(0,math.pi/2,0))
				o.Color,o.Material,o.Anchored,o.CanCollide,o.CanTouch=s.Accent,M.SmoothPlastic,true,false,false
				o.TopSurface,o.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
				o.Parent=detail
			end
		end end
	end
	-- hang rao luoi mat cao tren dinh tuong (chua khe giua cho cot ro)
	local TOP,FY1,FZn=Y+WH,Y+WH+2.5,-21.5
	for _,sx in ipairs({-1,1})do
		local xa,xb=math.min(sx*1.4,sx*WX),math.max(sx*1.4,sx*WX)
		for _,x in ipairs({xa,xb})do
			local post=b("FencePost",V(FY1+.2-TOP,.34,.34),L(x,(TOP+FY1+.2)/2,FZn)*A(0,0,math.pi/2),MET,M.Metal)
			post.Shape=Enum.PartType.Cylinder -- dung thang: khong dung lookAt (huong len trung truc up)
			local cap=b("FenceCap",V(.5,.5,.5),L(x,FY1+.35,FZn),MET,M.Metal);cap.Shape=Enum.PartType.Ball
		end
		for _,y in ipairs({TOP+.15,FY1})do rod("FenceRail",P(xa,y,FZn),P(xb,y,FZn),.2,MET)end
		-- 2 ho duong cheo 45 do, cat theo khung
		local ya,yb=TOP+.2,FY1-.05
		local x0,x1=xa+.15,xb-.15
		local step=.42*math.sqrt(2)
		for _,d in ipairs({1,-1})do
			local c=d==1 and x0-(yb-ya) or x0
			local cmax=d==1 and x1 or x1+(yb-ya)
			while c<=cmax do
				local pts={}
				for _,y in ipairs({ya,yb})do local x=c+d*(y-ya);if x>=x0-1e-4 and x<=x1+1e-4 then table.insert(pts,{x,y})end end
				for _,x in ipairs({x0,x1})do local y=ya+(x-c)*d;if y>=ya-1e-4 and y<=yb+1e-4 then table.insert(pts,{x,y})end end
				table.sort(pts,function(m,n)return m[1]<n[1] end)
				if #pts>=2 and math.abs(pts[#pts][1]-pts[1][1])>.05 then
					segment(detail,"ChainLink",P(pts[1][1],pts[1][2],FZn),P(pts[#pts][1],pts[#pts][2],FZn),.04,Color3.fromHex("5D626C"),M.Metal)
				end
				c=c+step
			end
		end
	end
end

-- Theme "Timber" = san 02 (docs/reference/plot_redesign/slot_courts/02_timber.webp):
-- san van go nau do, khung dam go sang + dai co 2 ben, tru goc dai sat bat bulong, bien so sat "02",
-- o nem van go sang khung sat, cuoi san: hang rao go 3 thanh, tru goc mu da, bui cay, da xam, cum co.
local function buildTimber(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local WOOD_L,WOOD_M,WOOD_D,METAL,BOLT=hex("E39A45"),hex("C9762E"),hex("7A3F1E"),hex("4B4642"),hex("A59A90")
	local GRASS,GRASS_D,ROCK,STONE=hex("6CC13F"),hex("4E9E2E"),hex("9D9EA3"),hex("8E8A86")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,h)
		local o=p(detail,name,V(w,h or .03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function bolt(cf) local o=b("Bolt",V(.22,.22,.22),cf,BOLT,M.Metal,false);o.Shape=Enum.PartType.Ball;return o end
	local IX=8.1 -- nua be rong mat san go (trong dai co)
	-- dai co 2 ben + cuoi, vien go sang mong quanh mat san
	for _,sx in ipairs({-1,1})do
		b("GrassStrip",V(1.25,.14,41.6),L(sx*(IX+.62),Y+.07,-.35),GRASS,M.Grass)
		b("CourtTrim",V(.3,.12,41.3),L(sx*(IX-.1),Y+.06,-.15),WOOD_L,M.Wood,false)
	end
	b("GrassStrip",V(IX*2,.14,1.2),L(0,Y+.07,-20.55),GRASS,M.Grass)
	b("CourtTrim",V(IX*2,.12,.3),L(0,Y+.06,-19.85),WOOD_L,M.Wood,false)
	-- duong ghep van (van chay ngang san) + vai moi noi so le
	for z=-19,20,1.45 do flat("PlankJoint",P(-IX+.25,Y+.01,z),P(IX-.25,Y+.01,z),.06,hex("7E3D20"))end
	local k=0
	for z=-18.3,20,1.45 do
		k=k+1
		for _,x in ipairs({-5.2,-.6,3.9})do
			local xx=x+((k%3)-1)*1.7
			flat("PlankJoint",P(xx,Y+.01,z-.65),P(xx,Y+.01,z+.65),.06,hex("7E3D20"))
		end
	end
	-- key cam + vien kem + 3 vach moi ben, cung 3 diem rong
	local KW,K0,K1=8.4,-19.7,-11.5
	local key=p(detail,"Key",V(KW,.02,K1-K0),L(0,Y+.02,(K0+K1)/2),s.Accent);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.03,K0),P(x,Y+.03,K1),.32,s.Paint)end
	flat("Paint",P(-KW/2,Y+.03,K1),P(KW/2,Y+.03,K1),.32,s.Paint)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18,-15.8,-13.6})do
		local t=p(detail,"KeyTick",V(.95,.03,.34),L(x*(KW/2+.62),Y+.03,z),s.Paint);t.CanCollide=false
	end end
	local RX,RZ,AZ=7.4,8.6,-13.4
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.03,K0),P(x,Y+.03,AZ),.32,s.Paint)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.03,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.03,AZ+math.sin(a1)*RZ),.32,s.Paint)
	end
	-- o nem: khung sat toi, mat van go sang, 4 bulong goc (thay goc kep kem)
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=METAL
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Material,inset.Size=hex("E8AE4E"),M.WoodPlanks,V(5.1,.05,5.1) end
	for _,x in ipairs({-2.75,2.75})do for _,z in ipairs({13.45,18.95})do bolt(L(x,.7,z))end end
	-- 2 dam go doc 2 ben (ngoai dai co)
	local BX=10.15-.4
	for _,sx in ipairs({-1,1})do
		b("SideBeam",V(.85,1.25,41.9),L(sx*BX,Y+.62,-.95),WOOD_L,M.WoodPlanks)
		b("SideBeamTop",V(.9,.12,41.9),L(sx*BX,Y+1.3,-.95),WOOD_M,M.Wood)
	end
	-- mat truoc: dam go day (khong va cham: loi vao san) + bien so sat bat 4 bulong
	local FZ=21.15
	b("FrontBeam",V(17.3,1.5,1.2),L(0,Y+.75,FZ),WOOD_L,M.WoodPlanks,false)
	b("FrontBeamTop",V(17.3,.12,1.24),L(0,Y+1.53,FZ),WOOD_M,M.Wood,false)
	local plate=b("Number",V(3.6,1.2,.14),L(0,Y+.75,FZ+.67),METAL,M.Metal,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	for _,x in ipairs({-1.6,1.6})do for _,y in ipairs({.3,1.2})do bolt(L(x,Y+y,FZ+.75))end end
	-- 2 tru goc truoc: go sang, dai sat quanh than + bulong, mu go toi
	for _,sx in ipairs({-1,1})do
		local x=sx*9.25
		b("CornerPost",V(1.9,2.1,1.9),L(x,Y+1.05,20.85),WOOD_L,M.WoodPlanks)
		b("CornerBand",V(1.96,.65,1.96),L(x,Y+1.65,20.85),METAL,M.Metal)
		b("CornerCap",V(1.8,.26,1.8),L(x,Y+2.2,20.85),WOOD_D,M.Wood)
		for _,dx in ipairs({-.55,.55})do bolt(L(x+dx,Y+1.65,20.85+.99))end
		for _,dz in ipairs({-.55,.55})do bolt(L(x+sx*.99,Y+1.65,20.85+dz))end
	end
	-- cuoi san: 2 tru go cao mu da + hang rao go 3 thanh (chua khe giua cho cot ro)
	-- cot ro dung tren dai co cuoi san (timberHoop doi cot vao z=-21.5) -> hang rao lui ra sau cot, tren nen co rieng
	local FZn=-22.75
	b("BackGround",V(20.3,.3,1.9),L(0,.35,-22.7),GRASS,M.Grass)
	for _,sx in ipairs({-1,1})do
		local x=sx*9.4
		b("FencePostTall",V(1.3,3.2,1.3),L(x,Y+1.6,FZn),WOOD_L,M.WoodPlanks)
		b("StoneCap",V(1.6,.38,1.6),L(x,Y+3.39,FZn),STONE,M.Slate)
		b("StoneCapTop",V(1.05,.28,1.05),L(x,Y+3.72,FZn),STONE,M.Slate)
		b("FencePost",V(.65,2.7,.65),L(sx*4.9,Y+1.35,FZn),WOOD_M,M.Wood)
		b("FencePost",V(.65,2.7,.65),L(sx*1.6,Y+1.35,FZn),WOOD_M,M.Wood)
		local xa,xb=sx*1.6,sx*8.8
		for _,y in ipairs({.9,1.6,2.3})do
			b("FenceRail",V(math.abs(xb-xa),.36,.22),L((xa+xb)/2,Y+y,FZn+.05),WOOD_D,M.Wood)
		end
		-- bui cay khoi vuong truoc hang rao
		local bx=sx*5.9
		for i,q in ipairs({{0,0,0},{-.9,0,.2},{.9,0,.1},{-.45,.8,0},{.45,.8,.15},{0,1.5,.05},{-1.6,-.1,.3},{1.55,-.1,.25},{-1.1,.7,.2},{1.1,.7,.1}})do
			b("Leaves",V(1,1,1),L(bx+q[1],Y+.65+q[2],-20.6+q[3])*A(0,.25*i,0),i%3==0 and GRASS_D or GRASS)
		end
	end
	-- da xam + cum co tren dai co
	for _,r in ipairs({{-1,-20.5,1.2},{1,-20.45,1.0},{-1,9,1.3},{1,12,1.1},{1,-6,.9}})do
		local x=r[1]*(IX+.62)
		if math.abs(r[2])>19 then x=r[1]*7.6 end
		b("Rock",V(r[3],r[3]*.7,r[3]*.85),L(x,Y+.14+r[3]*.3,r[2])*A(0,r[2]*.3,.1),ROCK,M.Slate)
	end
	for _,g in ipairs({{-1,-12},{-1,2},{-1,14},{1,-14},{1,3},{1,16}})do
		local x,z=g[1]*(IX+.62),g[2]
		for i=-1,1 do
			b("GrassTuft",V(.2,1.25,.5),L(x+i*.22,Y+.7,z+i*.15)*A(0,.4,i*.35),i==0 and GRASS or GRASS_D,nil,false)
		end
	end
end

local function timberHoop(h,H,s)
	local hex=Color3.fromHex
	local WOOD_L,WOOD_F,METAL,BOLT=hex("E39A45"),hex("C0602A"),hex("4B4642"),hex("A59A90")
	local function bp(name,size,cf,color,mat) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;return o end
	-- cot dung sat sau bang (tren dai co cuoi san) nhu anh mau; vanh/bang giu nguyen vi tri
	local PZ=-1.5
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.35,10.8,1.35),WOOD_L,M.WoodPlanks,H(0,5.4,PZ) end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(2.4,.3,2.2),METAL,M.Metal,H(0,.3,PZ) end
	for _,x in ipairs({-.85,.85})do for _,z in ipairs({-.75,.75})do
		local bl=bp("Bolt",V(.22,.22,.22),H(x,.5,PZ+z),BOLT,M.Metal);bl.Shape=Enum.PartType.Ball
	end end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Color,trim.Material=WOOD_F,M.WoodPlanks end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=WOOD_F end end
	-- 2 thanh giang sat cheo tu cot len 2 goc duoi bang
	for _,sx in ipairs({-1,1})do
		local a,c=(H(sx*.6,5.6,-1.6)).Position,(H(sx*3.3,8.55,-2.2)).Position
		local o=p(h,"Brace",V(.32,.32,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),METAL,M.Metal);o.CanTouch=false
	end
	-- 4 ke sat goc bang + bulong
	for _,x in ipairs({-3.75,3.75})do for _,y in ipairs({8.6,12.8})do
		bp("CornerBracket",V(.75,.75,.12),H(x,y,-2.84),METAL,M.Metal)
		local bl=bp("Bolt",V(.22,.22,.22),H(x,y,-2.93),BOLT,M.Metal);bl.Shape=Enum.PartType.Ball
	end end
end

-- Theme "Concrete" = san 03 (docs/reference/plot_redesign/slot_courts/03_concrete.png, GPT ve theo 01/02/08):
-- mat be tong mai chia o bang khe co gian, vien khoi be tong sang son soc cam cheo, bien so cam "03",
-- o nem tam thep 4 bulong khung cam, cuoi san: den duong + chau cay, 2 rao chan jersey trang soc cam, non + coc giao thong.
local function cylY(parent,name,r,h,cf,color,mat) -- tru tron dung
	local o=p(parent,name,V(h,r*2,r*2),cf*A(0,0,math.pi/2),color,mat);o.Shape=Enum.PartType.Cylinder;o.CanTouch=false;return o
end
local function buildConcrete(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local CON_L,CON_W,DARK,BOLT,GREEN,GREEN_D=hex("B7B4AE"),hex("EDEBE6"),hex("2E3036"),hex("A7AAB0"),hex("5CC93A"),hex("3F9E2A")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function bolt(cf) local o=b("Bolt",V(.24,.16,.24),cf,BOLT,M.Metal,false);o.Shape=Enum.PartType.Ball;return o end
	-- khe co gian chia o
	for x=-4.4,4.4,4.4 do flat("Joint",P(x,Y+.01,-20.8),P(x,Y+.01,20.4),.09,hex("50545B"))end
	for z=-16.6,20,4.4 do flat("Joint",P(-8.9,Y+.01,z),P(8.9,Y+.01,z),.09,hex("50545B"))end
	-- key cam + vien kem + vach cham, duong bien cuoi, cung 3 diem
	local KW,K0,K1=8,-20.7,-11.6
	local key=p(detail,"Key",V(KW,.02,K1-K0),L(0,Y+.02,(K0+K1)/2),s.Accent);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.03,K0),P(x,Y+.03,K1),.32,s.Paint)end
	flat("Paint",P(-KW/2,Y+.03,K1),P(KW/2,Y+.03,K1),.32,s.Paint)
	flat("Paint",P(-8.9,Y+.03,K0),P(8.9,Y+.03,K0),.32,s.Paint)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.6,-16.3,-14})do
		local t=p(detail,"KeyTick",V(.9,.03,.4),L(x*(KW/2+.75),Y+.03,z),s.Paint);t.CanCollide=false
	end end
	local RX,RZ,AZ=7.9,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.03,K0),P(x,Y+.03,AZ),.32,s.Paint)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.03,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.03,AZ+math.sin(a1)*RZ),.32,s.Paint)
	end
	-- o nem: khung cam (StandingPad) + tam thep xam noi, 4 bulong
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Material,inset.Size,inset.CFrame=hex("8E9198"),M.Metal,V(4.9,.08,4.9),L(0,.71,16.2) end
	for _,x in ipairs({-1.85,1.85})do for _,z in ipairs({14.35,18.05})do bolt(L(x,.77,z))end end
	-- vien khoi be tong: canh doc 6 khoi, khoi le son 2 soc cheo (mat tren + mat ngoai)
	local H,T=1.15,1.2
	local CY=Y+H/2
	local SX=10.15-T/2
	local zf,zb=21.15-.9,-20.15
	local n=6
	for _,sx in ipairs({-1,1})do
		for i=0,n-1 do
			local z0,z1=zf+(zb-zf)*i/n,zf+(zb-zf)*(i+1)/n
			local zm,len=(z0+z1)/2,math.abs(z1-z0)-.12
			b("Curb",V(T,H,len),L(sx*SX,CY,zm),CON_L,M.Concrete)
			if i%2==0 then for _,k in ipairs({-.55,.55})do
				b("CurbStripe",V(.34,.03,1.35),L(sx*SX,Y+H+.015,zm+k)*A(0,.75,0),s.Accent,nil,false)
				b("CurbStripe",V(.04,.95,.42),L(sx*(SX+T/2+.02),CY,zm+k)*A(sx*.6,0,0),s.Accent,nil,false)
			end end
		end
	end
	-- mat truoc: 2 khoi dai moi ben soc cheo o dau ngoai, khoi cam so o giua, 2 khoi goc to (khong va cham: loi vao)
	local FZ=21.15
	for _,sx in ipairs({-1,1})do
		local x0,x1=sx*1.95,sx*8.55
		local xm=(x0+x1)/2
		b("FrontCurb",V(math.abs(x1-x0)-.12,H,T),L(xm,CY,FZ),CON_L,M.Concrete,false)
		for _,k in ipairs({0,.7})do
			local xs=sx*(5.2+k*2)
			b("CurbStripe",V(.45,.95,.04),L(xs,CY,FZ+T/2+.02)*A(0,0,-.6),s.Accent,nil,false)
			b("CurbStripe",V(.34,.03,1.35),L(xs,Y+H+.015,FZ)*A(0,-.75,0),s.Accent,nil,false)
		end
		b("CornerBlock",V(1.75,H+.25,1.75),L(sx*(SX+.05),Y+(H+.25)/2,FZ-.05),CON_L,M.Concrete,false)
		b("CornerTop",V(1.45,.12,1.45),L(sx*(SX+.05),Y+H+.31,FZ-.05),hex("C9C6C0"),M.Concrete,false)
	end
	local number=p(detail,"Number",V(3.7,H+.2,T+.15),L(0,Y+(H+.2)/2,FZ+.02),s.Accent)
	number.CanCollide,number.CanTouch=false,false
	label(number,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	-- cuoi san: tam be tong lam nen cho do trang tri
	local BZ=-21.05
	b("BackSlab",V(20.3,.3,1.6),L(0,Y+.15,BZ),CON_L,M.Concrete)
	local YB=Y+.3
	-- goc trai: den duong tren de be tong + chau cay
	local lx=-9.15
	b("LampBase",V(1.5,.9,1.5),L(lx,YB+.45,BZ),CON_L,M.Concrete)
	for _,dx in ipairs({-.5,.5})do bolt(L(lx+dx,YB+.93,BZ+.5))end
	b("LampPost",V(.5,6.6,.5),L(lx,YB+.9+3.3,BZ),hex("5A5E66"),M.Metal)
	b("LampArm",V(1.9,.38,.42),L(lx+.75,YB+7.4,BZ),hex("5A5E66"),M.Metal)
	b("LampHead",V(1.5,.42,.85),L(lx+1.75,YB+7.25,BZ),hex("5A5E66"),M.Metal)
	b("LampGlow",V(1.3,.06,.7),L(lx+1.75,YB+7.02,BZ),hex("FFD36A"),M.Neon,false)
	local px=-7.1
	b("Planter",V(2.1,1.4,1.6),L(px,YB+.7,BZ),CON_L,M.Concrete)
	b("Soil",V(1.8,.04,1.3),L(px,YB+1.41,BZ),hex("3B2E25"))
	for i,q in ipairs({{0,0},{-.55,-.3},{.55,-.3},{-.55,.3},{.55,.3},{0,.1}})do
		b("Leaves",V(.7,.65,.7),L(px+q[1],YB+1.7+(i==6 and .45 or 0),BZ+q[2])*A(0,.3*i,0),i%3==0 and GREEN_D or GREEN)
	end
	-- 2 rao chan jersey trang soc cam (2 ben cot ro)
	for _,sx in ipairs({-1,1})do
		local x,len=sx*4.05,3.7
		b("BarrierBase",V(len,.45,1.5),L(x,YB+.225,BZ),CON_W,M.Concrete)
		b("BarrierTop",V(len,1.4,.7),L(x,YB+.45+.7,BZ),CON_W,M.Concrete)
		for side,dz in ipairs({.55,-.55})do
			local w=Instance.new("WedgePart");w.Name="BarrierSlope";w.Size=V(len,.55,.4)
			w.CFrame=L(x,YB+.45+.275,BZ+dz)*(side==1 and A(0,math.pi,0) or CFrame.new())
			w.Color,w.Material,w.Anchored,w.CanTouch=CON_W,M.Concrete,true,false
			w.TopSurface,w.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
			w.Parent=detail
		end
		for _,k in ipairs({-.8,.8})do
			b("BarrierStripe",V(.6,1.45,.04),L(x+k,YB+1.1,BZ+.37)*A(0,0,-.6),s.Accent,nil,false)
		end
	end
	-- goc phai: non giao thong + coc chan soc cam trang tren de toi
	local cx=6.75
	b("ConeBase",V(1.5,.16,1.5),L(cx,YB+.08,BZ),DARK)
	for i,q in ipairs({{.62,.5,s.Accent},{.52,.4,CON_W},{.42,.45,s.Accent},{.32,.35,CON_W},{.22,.35,s.Accent}})do
		local y=YB+.16;for j=1,i-1 do y=y+({.5,.4,.45,.35,.35})[j] end
		cylY(detail,"Cone",q[1],q[2],L(cx,y+q[2]/2,BZ),q[3])
	end
	local bx=9.15
	b("BollardBase",V(1.5,.9,1.5),L(bx,YB+.45,BZ),CON_L,M.Concrete)
	b("BollardFoot",V(1,.14,1),L(bx,YB+.97,BZ),DARK)
	for i=0,4 do cylY(detail,"Bollard",.42,.5,L(bx,YB+1.04+.25+i*.5,BZ),i%2==0 and s.Accent or CON_W) end
	cylY(detail,"BollardCap",.44,.14,L(bx,YB+1.04+2.57,BZ),s.Accent)
end

local function concreteHoop(h,H,s)
	local hex=Color3.fromHex
	local CON_L,STEEL,BOLT=hex("B7B4AE"),hex("6E737B"),hex("A7AAB0")
	local function bp(name,size,cf,color,mat) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;return o end
	-- cot thep vuong dung tren de be tong o cuoi san (giua 2 rao chan), bang/vanh giu nguyen vi tri
	local PZ=-1.55
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.05,10.6,1.05),STEEL,M.Metal,H(0,5.6,PZ) end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(2.2,1.05,2.2),CON_L,M.Concrete,H(0,.52,PZ) end
	for _,x in ipairs({-.75,.75})do for _,z in ipairs({-.75,.75})do
		local bl=bp("Bolt",V(.24,.16,.24),H(x,1.08,PZ+z),BOLT,M.Metal);bl.Shape=Enum.PartType.Ball
	end end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=s.Accent end end
end

-- Theme "Park" = san 04 (docs/reference/plot_redesign/slot_courts/04_park.webp):
-- mat san xanh ngoc, vach kem vien quanh san, key kem vien xanh dam, ray vien xanh dam, mat truoc soc xanh non,
-- bien so kem chu xanh, 4 khoi goc xanh non, o nem khung kem long xanh; cuoi san: bo da kem + hang rao cay, 2 den long.
local function buildPark(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local RAIL,RAIL_T,LIME,LIME_T,CREAM,GREEN,GREEN_D=hex("2F6E3A"),hex("3D8247"),hex("7DC43C"),hex("98D65A"),hex("F1E6C6"),hex("5CB338"),hex("3F8E2C")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,y)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- vach kem quanh san
	local IX,IZ0,IZ1=8.75,-20.55,20.15
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.34,s.Paint)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.34,s.Paint)
	flat("Paint",P(-IX,Y+.02,IZ1),P(IX,Y+.02,IZ1),.34,s.Paint)
	-- key kem + vien xanh dam ben trong, 3 vach cham moi ben, cung 3 diem
	local KW,K0,K1=8.2,IZ0,-11.8
	local key=p(detail,"Key",V(KW,.02,K1-K0),L(0,Y+.02,(K0+K1)/2),s.Paint);key.CanCollide=false
	local ix=KW/2-.55
	for _,x in ipairs({-ix,ix})do flat("KeyLine",P(x,Y+.035,K0+.1),P(x,Y+.035,K1-.55),.24,RAIL)end
	flat("KeyLine",P(-ix,Y+.035,K1-.55),P(ix,Y+.035,K1-.55),.24,RAIL)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.4,-16.1,-13.8})do
		local t=p(detail,"KeyTick",V(.95,.03,.34),L(x*(KW/2+.55),Y+.03,z),s.Paint);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.05,9.8,-13.6
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.03,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.03,AZ+math.sin(a1)*RZ),.34,s.Paint)
	end
	-- o nem: khung kem, long xanh co
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=s.Paint
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=hex("3E8A2E"),V(4.9,.05,4.9) end
	-- ray vien xanh dam 2 ben
	local RX2,RH,RT=10.15-.45,.85,.9
	for _,sx in ipairs({-1,1})do
		b("SideRail",V(RT,RH,39.6),L(sx*RX2,Y+RH/2,-.45),RAIL)
		b("SideRailTop",V(RT-.2,.06,39.6),L(sx*RX2,Y+RH+.03,-.45),RAIL_T,nil,false)
	end
	-- mat truoc: tuong xanh dam + 2 cap soc xanh non, bien so kem (khong va cham: loi vao)
	local FZ,FH,FT=21.15,1.3,1.1
	b("FrontWall",V(16.8,FH,FT),L(0,Y+FH/2,FZ),RAIL,nil,false)
	b("FrontWallTop",V(16.8,.08,FT-.2),L(0,Y+FH+.04,FZ),RAIL_T,nil,false)
	for _,sx in ipairs({-1,1})do for _,k in ipairs({0,1})do
		b("FrontStripe",V(.5,1.1,.04),L(sx*(5.6+k*1.05),Y+FH/2,FZ+FT/2+.02)*A(0,0,-.55),LIME,nil,false)
	end end
	local plate=b("Number",V(3.3,1.05,.14),L(0,Y+FH/2,FZ+FT/2+.07),CREAM,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,RAIL)
	-- 4 khoi goc xanh non
	for _,sx in ipairs({-1,1})do
		b("CornerBlock",V(1.75,1.55,1.75),L(sx*9.3,Y+.775,20.9),LIME,nil,false)
		b("CornerTop",V(1.45,.08,1.45),L(sx*9.3,Y+1.59,20.9),LIME_T,nil,false)
		b("CornerBlock",V(1.5,1.2,1.5),L(sx*9.4,Y+.6,-20.8),LIME)
	end
	-- cuoi san (sau cot ro): bo da kem + hang rao cay 2 lop, 2 be kem dat den long
	local BZ=-22.45
	b("BackCurb",V(17.2,.8,1.5),L(0,Y+.4-.15,BZ),CREAM)
	for x=-8,8,1.07 do b("CurbJoint",V(.05,.8,1.52),L(x,Y+.25,BZ),hex("D8CBA6"),nil,false) end
	local k=0
	for x=-8,8.01,.8 do
		for _,z in ipairs({-.35,.35})do
			k=k+1
			local h=.85+((k*37)%5)*.06
			b("Hedge",V(.82,h,.78),L(x,Y+.65+h/2,BZ+z)*A(0,(k%3-1)*.12,0),k%4==0 and GREEN_D or GREEN)
		end
	end
	for _,sx in ipairs({-1,1})do
		local x=sx*9.35
		b("LampPedestal",V(1.6,1.6,1.6),L(x,Y+.8-.15,BZ),CREAM)
		b("LanternBase",V(.95,.18,.95),L(x,Y+1.54,BZ),RAIL)
		b("LanternGlow",V(.72,.8,.72),L(x,Y+2.03,BZ),hex("FFC24A"),M.Neon,false)
		for _,dx in ipairs({-.38,.38})do for _,dz in ipairs({-.38,.38})do
			b("LanternFrame",V(.1,.85,.1),L(x+dx,Y+2.03,BZ+dz),RAIL,nil,false)
		end end
		b("LanternRoof",V(1.15,.2,1.15),L(x,Y+2.54,BZ),RAIL)
		b("LanternCap",V(.55,.18,.55),L(x,Y+2.73,BZ),RAIL)
	end
end

local function parkHoop(h,H,s)
	local hex=Color3.fromHex
	local GREEN,DARK,BOLT=hex("2E7D3A"),hex("245A30"),hex("A7AAB0")
	local PZ=-2.0 -- cot dung tren mat san cuoi (truoc hang rao cay), sau bang
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.1,10.6,1.1),GREEN,M.SmoothPlastic,H(0,5.6,PZ) end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(2.2,.32,2),DARK,H(0,.16,PZ) end
	for _,x in ipairs({-.8,.8})do for _,z in ipairs({-.7,.7})do
		local bl=p(h,"Bolt",V(.22,.16,.22),H(x,.34,PZ+z),BOLT,M.Metal);bl.Shape=Enum.PartType.Ball;bl.CanTouch=false
	end end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Color=GREEN end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=GREEN end end
	-- thanh giang cheo tu cot len goc duoi bang
	for _,sx in ipairs({-1,1})do
		local a,c=(H(sx*.5,6.6,PZ)).Position,(H(sx*2.6,8.5,-2.3)).Position
		local o=p(h,"Brace",V(.38,.38,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),GREEN);o.CanTouch=false
	end
end

-- Theme "Varsity" = san 05 (docs/reference/plot_redesign/slot_courts/05_varsity.webp):
-- mat san than, key do vien kem, ray do xen khoi kem, mat truoc do 2 tang + dai kem, bien so kem chu do,
-- khoi goc do-kem, o nem khung do long kem vien do; cuoi san: tuong gach do mu kem, 2 bui cay, khan treo.
local function buildVarsity(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local RED,RED_D,CREAM,BRICK,GREEN,GREEN_D=s.Accent,hex("8E1E25"),s.Paint,hex("9E2A2B"),hex("5CB338"),hex("3F8E2C")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,y)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- duong bien cuoi, key do vien kem + vach trong key, cung 3 diem
	local IX,K0=8.85,-20.6
	flat("Paint",P(-IX,Y+.03,K0),P(IX,Y+.03,K0),.34,CREAM)
	local KW,K1=8.4,-11.8
	local key=p(detail,"Key",V(KW,.02,K1-K0),L(0,Y+.02,(K0+K1)/2),RED);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.03,K0),P(x,Y+.03,K1),.34,CREAM)end
	flat("Paint",P(-KW/2,Y+.03,K1),P(KW/2,Y+.03,K1),.34,CREAM)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.3,-16.2,-14.1})do
		local t=p(detail,"KeyTick",V(1.0,.03,.32),L(x*(KW/2-.6),Y+.035,z),CREAM);t.CanCollide=false
	end end
	local RX,RZ,AZ=8.0,9.8,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.03,K0),P(x,Y+.03,AZ),.34,CREAM)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.03,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.03,AZ+math.sin(a1)*RZ),.34,CREAM)
	end
	-- o nem: khung do, long kem co vien do ben trong
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=CREAM,V(5.1,.05,5.1) end
	for _,x in ipairs({-1.95,1.95})do flat("PadLine",P(x,.735,14.25),P(x,.735,18.15),.22,RED)end
	for _,z in ipairs({14.25,18.15})do flat("PadLine",P(-1.95,.735,z),P(1.95,.735,z),.22,RED)end
	-- ray 2 ben: do dai xen khoi kem ngan
	local RX2,RH,RT=10.15-.45,1.0,.9
	local pattern={0,1,0,1,0,1,0}
	local tot=0;for _,o in ipairs(pattern)do tot=tot+(o==1 and .4 or 1) end
	local zf,zb=20.0,-20.05
	for _,sx in ipairs({-1,1})do
		local acc=0
		for _,o in ipairs(pattern)do
			local w=o==1 and .4 or 1
			local z0=zf+(zb-zf)*acc/tot;acc=acc+w
			local z1=zf+(zb-zf)*acc/tot
			b(o==1 and "RailCream" or "Rail",V(RT,RH,math.abs(z1-z0)-.06),L(sx*RX2,Y+RH/2,(z0+z1)/2),o==1 and CREAM or RED)
		end
	end
	-- mat truoc: tuong do + dai kem ngang, bien so (vien do, long kem, chu do); khong va cham: loi vao
	local FZ,FH,FT=21.15,1.5,1.1
	b("FrontWall",V(16.6,FH,FT),L(0,Y+FH/2,FZ),RED,nil,false)
	b("FrontBase",V(16.7,.45,FT+.1),L(0,Y+.225,FZ),RED_D,nil,false)
	b("FrontBand",V(16.6,.34,.05),L(0,Y+.78,FZ+FT/2+.03),CREAM,nil,false)
	b("NumberBorder",V(3.4,1.45,.1),L(0,Y+FH/2,FZ+FT/2+.06),RED_D,nil,false)
	local plate=b("Number",V(2.9,1.15,.12),L(0,Y+FH/2,FZ+FT/2+.12),CREAM,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,RED)
	-- khoi goc: de do + khoi kem tren
	for _,sx in ipairs({-1,1})do
		for _,z in ipairs({20.9,-21.0})do
			b("CornerBase",V(1.8,.9,1.8),L(sx*9.3,Y+.45,z),RED_D,nil,z<0)
			b("CornerTop",V(1.65,.85,1.65),L(sx*9.3,Y+.9+.42,z),CREAM,nil,z<0)
		end
	end
	-- cuoi san: tuong gach do + mu kem tung khoi, 2 bui cay khoi vuong xep thap, khan treo
	local BZ,WH=-22.35,2.1
	b("BrickWall",V(17.0,WH,1.0),L(0,Y+WH/2-.1,BZ),BRICK,M.Brick)
	for i=0,8 do
		local x=-8.05+i*2.0125
		b("Coping",V(1.95,.36,1.25),L(x,Y+WH-.1+.18,BZ),CREAM)
	end
	for _,sx in ipairs({-1,1})do
		local bx=sx*6.6
		local k=0
		for _,q in ipairs({{-1,0,0},{0,0,0},{1,0,0},{-.5,1,0},{.5,1,0},{0,2,0},{-1,0,-.8},{0,0,-.8},{1,0,-.8},{0,1,-.8}})do
			k=k+1
			b("Leaves",V(.85,.8,.85),L(bx+q[1]*.85,Y+WH+.26+.4+q[2]*.78,BZ-.25+q[3])*A(0,.08*k,0),k%3==0 and GREEN_D or GREEN)
		end
	end
	local tx=5.6
	b("Towel",V(1.4,.25,1.3),L(tx,Y+WH+.4,BZ),CREAM,nil,false)
	b("Towel",V(1.4,1.25,.14),L(tx,Y+WH-.2,BZ+.68),CREAM,nil,false)
	for _,y in ipairs({-.6,-.38})do b("TowelStripe",V(1.42,.1,.02),L(tx,Y+WH+y,BZ+.76),RED,nil,false)end
end

local function varsityHoop(h,H,s)
	local RED,CREAM=s.Accent,s.Paint
	local PZ=-2.0
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.CFrame=V(1.1,10.6,1.1),RED,H(0,5.6,PZ) end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(1.4,1.5,1.4),RED,H(0,.75,PZ) end
	-- de loe hinh thang: 4 WedgePart quanh khoi giua
	local c=H(0,.75,PZ).Position
	for _,d in ipairs({Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,1),Vector3.new(0,0,-1)})do
		local dir=H(d.X,0,d.Z).Position-H(0,0,0).Position
		local pos=c+dir*(.7+.35)
		local w=Instance.new("WedgePart");w.Name="FootFlare";w.Size=V(1.4,1.5,.7)
		w.CFrame=CFrame.lookAt(pos,pos+dir)
		w.Color,w.Anchored,w.CanTouch=RED,true,false
		w.TopSurface,w.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		w.Parent=h
	end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Color=CREAM end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=RED end end
	-- vien do ben trong mep bang
	for _,y in ipairs({10.7-1.9,10.7+1.9})do p(h,"BoardLine",V(7.0,.14,.05),H(0,y,-2.84),RED).CanTouch=false end
	for _,x in ipairs({-3.5,3.5})do p(h,"BoardLine",V(.14,3.94,.05),H(x,10.7,-2.84),RED).CanTouch=false end
end

-- Theme "Pro" = san 06 (docs/reference/plot_redesign/slot_courts/06_pro.webp):
-- mat san xanh duong, vach trang quanh san, key chi vien trang, ray xanh dam xen soc trang + dai cam,
-- khoi goc trang co dai cam, bien so vien cam long xanh chu trang, o nem de xanh khung cam long trang;
-- cuoi san: tuong thap xanh co mang soc cam-trang, cot ro boc dem trang + tay chu Y.
local function buildPro(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local BLUE_D,BLUE_T,ORANGE,WHITE=s.Support,hex("2A57C4"),s.Accent,s.Paint
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- vach trang quanh san + key chi vien + vach cham + cung 3 diem
	local IX,IZ0,IZ1=8.75,-20.6,20.2
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.32,WHITE)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.32,WHITE)
	local KW,K1=8.0,-11.8
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,K1),.32,WHITE)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.32,WHITE)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.4,-16.1,-13.8})do
		local t=p(detail,"KeyTick",V(.95,.03,.3),L(x*(KW/2+.55),Y+.02,z),WHITE);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.05,9.8,-13.6
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.32,WHITE)
	end
	-- o nem: de xanh dam, khung cam (StandingPad), long trang
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	b("PadBase",V(6.9,.12,6.9),L(0,.53,16.2),BLUE_D,nil,false)
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=WHITE,V(4.9,.05,4.9) end
	-- ray 2 ben: 7 khoi xanh dam, mat ngoai khoi 1/5 co 2 soc trang, khoi 3 co dai cam
	local RX2,RH,RT=10.15-.45,1.05,.9
	local n,zf,zb=7,20.0,-20.25
	for _,sx in ipairs({-1,1})do
		for i=0,n-1 do
			local z0,z1=zf+(zb-zf)*i/n,zf+(zb-zf)*(i+1)/n
			local zm,len=(z0+z1)/2,math.abs(z1-z0)-.08
			b("Rail",V(RT,RH,len),L(sx*RX2,Y+RH/2,zm),BLUE_D)
			b("RailTop",V(RT-.16,.05,len-.16),L(sx*RX2,Y+RH+.025,zm),BLUE_T,nil,false)
			local fx=sx*(RX2+RT/2+.02)
			if i==1 or i==5 then for _,k in ipairs({-.35,.35})do
				b("RailStripe",V(.04,.85,.32),L(fx,Y+RH/2,zm+k)*A(sx*.55,0,0),WHITE,nil,false)
			end end
			if i==3 then b("RailBand",V(.04,.3,len-.6),L(fx,Y+RH*.55,zm),ORANGE,nil,false) end
		end
	end
	-- mat truoc: tuong xanh 4 khoi + 2 cap soc trang, bien so vien cam (khong va cham: loi vao)
	local FZ,FH,FT=21.15,1.35,1.1
	for _,sx in ipairs({-1,1})do for k=0,1 do
		local x0,x1=sx*(1.85+k*3.3),sx*(1.85+(k+1)*3.3)
		b("FrontWall",V(math.abs(x1-x0)-.08,FH,FT),L((x0+x1)/2,Y+FH/2,FZ),BLUE_D,nil,false)
	end end
	for _,sx in ipairs({-1,1})do for _,x in ipairs({4.4,5.15})do
		b("FrontStripe",V(.34,1.05,.04),L(sx*x,Y+FH/2,FZ+FT/2+.02)*A(0,0,-.55),WHITE,nil,false)
	end end
	b("NumberBorder",V(3.4,1.3,FT+.12),L(0,Y+FH/2,FZ),ORANGE,nil,false)
	local plate=b("Number",V(2.85,.95,.1),L(0,Y+FH/2,FZ+FT/2+.08),BLUE_D,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,WHITE)
	-- khoi goc trang + dai cam (truoc: khong va cham)
	for _,sx in ipairs({-1,1})do
		for _,c in ipairs({{20.95,1.55,1.75,false},{-21.0,1.9,1.45,true}})do
			local z,h,w,solid=c[1],c[2],c[3],c[4]
			b("CornerBlock",V(w,h,w),L(sx*9.35,Y+h/2,z),WHITE,nil,solid)
			b("CornerTop",V(w-.3,.06,w-.3),L(sx*9.35,Y+h+.03,z),hex("E4E6EC"),nil,false)
			b("CornerBand",V(w+.06,h-.1,.3),L(sx*9.35,Y+h/2,z-(z>0 and 1 or -1)*(w/2-.1)),ORANGE,nil,solid)
		end
	end
	-- cuoi san: tuong thap xanh dam, 2 mang soc cam-trang
	local BZ,WH,WT=-21.95,1.45,.9
	for _,sx in ipairs({-1,1})do for k=0,1 do
		local x0,x1=sx*(1.1+k*3.8),sx*(1.1+(k+1)*3.8)
		b("BackWall",V(math.abs(x1-x0)-.08,WH,WT),L((x0+x1)/2,Y+WH/2,BZ),BLUE_D)
	end end
	for _,sx in ipairs({-1,1})do
		local cx=sx*6.6
		b("WallPanel",V(1.3,1.1,.04),L(cx+sx*1.05,Y+WH/2,BZ+WT/2+.02),ORANGE,nil,false)
		for _,k in ipairs({-.85,-.25})do
			b("WallStripe",V(.3,1.05,.04),L(cx+sx*k,Y+WH/2,BZ+WT/2+.03)*A(0,0,-.55*sx),WHITE,nil,false)
		end
	end
end

local function proHoop(h,H,s)
	local BLUE,WHITE=s.Support,s.Paint
	local PZ=-2.0
	-- cot ngan boc dem trang 2 khuc, tren la cot xanh + tay chu Y do bang
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.CFrame=V(1.0,4.4,1.0),BLUE,H(0,5.4,PZ) end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(2.4,.45,2.2),BLUE,H(0,.22,PZ) end
	for _,y in ipairs({1.15,2.6})do
		local pad=p(h,"PolePadding",V(1.6,1.35,1.5),H(0,.45+y-.45,PZ),WHITE);pad.CanTouch=false
	end
	p(h,"PadCollar",V(1.7,.35,1.6),H(0,3.65,PZ),BLUE).CanTouch=false
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	for _,sx in ipairs({-1,1})do
		local a,c=(H(0,7.4,PZ)).Position,(H(sx*1.5,8.75,-2.25)).Position
		local o=p(h,"YArm",V(.6,.6,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),BLUE);o.CanTouch=false
	end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Color=BLUE end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=BLUE end end
end

-- Theme "Hardwood" = san 07 (docs/reference/plot_redesign/slot_courts/07_hardwood.webp):
-- san go vang bong (van doc), vach trang, khung go gu, mat truoc co thanh vang + bien so den vien vang,
-- 4 mu goc vang; o nem khung vang long den hinh qua bong; cuoi san: be den hinh qua bong vang o chan cot,
-- 2 canh den soc vang, 2 tru goc den mu vang; bang kinh vien vang.
local function ballEmblem(detail,cf,r,gold,dark) -- qua bong vang tren mat phang (truc phap tuyen = Y cua cf)
	local disc=p(detail,"BallEmblem",V(.04,r*2,r*2),cf*A(0,0,math.pi/2),gold);disc.Shape=Enum.PartType.Cylinder
	disc.CanCollide,disc.CanTouch=false,false
	local function bar(a,c,w) -- thanh mong trong mat phang XZ cua cf (khong dung lookAt: mat dung van dung huong)
		local dx,dz=c[1]-a[1],c[2]-a[2]
		local o=p(detail,"BallLine",V(w,.02,math.sqrt(dx*dx+dz*dz)+w*.4),cf*CFrame.new((a[1]+c[1])/2,.03,(a[2]+c[2])/2)*A(0,(math.atan2 or math.atan)(dx,dz),0),dark)
		o.CanCollide,o.CanTouch=false,false
	end
	bar({-r*.95,0},{r*.95,0},.09)
	bar({0,-r*.95},{0,r*.95},.09)
	for _,sx in ipairs({-1,1})do -- 2 duong cong (xap xi 4 doan)
		local pts={}
		for i=0,4 do local t=-1+i*.5;table.insert(pts,{sx*(.4+.35*t*t)*r,t*.85*r})end
		for i=1,4 do bar(pts[i],pts[i+1],.08)end
	end
end
local function buildHardwood(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local MAHO,MAHO_T,GOLD,GOLD_D,BLACK,WHITE=hex("6B3A22"),hex("80462A"),s.Accent,hex("C99522"),s.Support,s.Paint
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,h)
		local o=p(detail,name,V(w,h or .03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- van doc san + moi noi so le
	local joint=hex("B9782A")
	for x=-8.25,8.3,1.1 do flat("PlankJoint",P(x,Y+.01,-20.5),P(x,Y+.01,20.1),.05,joint)end
	local k=0
	for x=-7.7,7.8,2.2 do
		k=k+1
		for z=-19+(k%2)*1.6,19.5,3.3 do flat("PlankJoint",P(x-.55,Y+.01,z),P(x+.55,Y+.01,z),.05,joint)end
	end
	-- vach trang
	local IX,IZ0,IZ1=8.75,-20.6,20.2
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.3,WHITE)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.3,WHITE)
	local KW,K1=7.6,-11.8
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,K1),.3,WHITE)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.3,WHITE)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.4,-16.1,-13.8})do
		local t=p(detail,"KeyTick",V(.9,.03,.28),L(x*(KW/2+.5),Y+.02,z),WHITE);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.3,WHITE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,WHITE)
	end
	-- o nem: khung vang (StandingPad), long den + qua bong vang, 4 nut goc vang
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=BLACK,V(4.8,.05,4.8) end
	for _,x in ipairs({-2.85,2.85})do for _,z in ipairs({13.35,19.05})do
		b("PadNub",V(.75,.32,.75),L(x,.78,z),GOLD,nil,false)
	end end
	ballEmblem(detail,L(0,.725,16.2),1.25,GOLD,BLACK)
	-- khung go gu 2 ben
	local RX2,RH,RT=10.15-.45,.95,.9
	for _,sx in ipairs({-1,1})do
		b("SideRail",V(RT,RH,40.6),L(sx*RX2,Y+RH/2,-.55),MAHO,M.Wood)
		b("SideRailTop",V(RT-.2,.05,40.6),L(sx*RX2,Y+RH+.025,-.55),MAHO_T,M.Wood,false)
	end
	-- mat truoc: tuong go gu + 2 thanh vang, bien so den vien vang chu vang (khong va cham: loi vao)
	local FZ,FH,FT=21.15,1.45,1.1
	b("FrontWall",V(16.8,FH,FT),L(0,Y+FH/2,FZ),MAHO,M.Wood,false)
	for _,sx in ipairs({-1,1})do b("GoldInlay",V(5.6,.24,.05),L(sx*5.0,Y+FH*.48,FZ+FT/2+.02),GOLD,nil,false)end
	b("NumberBorder",V(3.0,1.2,.1),L(0,Y+FH/2,FZ+FT/2+.05),GOLD,nil,false)
	local plate=b("Number",V(2.55,.9,.1),L(0,Y+FH/2,FZ+FT/2+.1),BLACK,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,GOLD)
	for _,sx in ipairs({-1,1})do
		local x=sx*9.3
		b("CornerBase",V(1.8,1.35,1.8),L(x,Y+.675,20.9),MAHO,M.Wood,false)
		b("CornerCap",V(1.7,.45,1.7),L(x,Y+1.35+.22,20.9),GOLD,nil,false)
		b("CornerCapTop",V(1.15,.16,1.15),L(x,Y+1.8+.08,20.9),GOLD_D,nil,false)
	end
	-- cuoi san: 2 canh den (mep tren doc xuong phia be cot, vien vang theo mep), mat truoc co dai vang
	-- hinh "gay khuc" + dai go gu song song ben duoi; 2 tru goc den de/mu vang (be chan cot o hardwoodHoop)
	local BZ,WT=-21.55,.85
	local atan2=math.atan2 or math.atan
	for _,sx in ipairs({-1,1})do
		local U0,U1,SL=2.3,8.55,1.7          -- u: khoang cach tu tam (x = sx*u); doan doc dai SL ben trong
		local y0,yL,yH=Y+.45,Y+1.45,Y+2.15   -- day, dinh thap (sat be), dinh cao
		local function X(u) return sx*u end
		local function face(name,u0,y0_,u1,y1_,th,color) -- thanh tren mat truoc tu (u0,y0) toi (u1,y1)
			local dx,dy=X(u1)-X(u0),y1_-y0_
			b(name,V(math.sqrt(dx*dx+dy*dy)+th*.35,th,.05),L((X(u0)+X(u1))/2,(y0_+y1_)/2,BZ+WT/2+.02)*A(0,0,atan2(dy,dx)),color,nil,false)
		end
		b("WingBase",V(U1-U0+.3,.45,1.1),L(X((U0+U1)/2),Y+.225,BZ),MAHO,M.Wood)
		b("WingPanel",V(U1-U0,yL-y0,WT),L(X((U0+U1)/2),(y0+yL)/2,BZ),BLACK)
		b("WingPanel",V(U1-U0-SL,yH-yL,WT),L(X((U0+SL+U1)/2),(yL+yH)/2,BZ),BLACK)
		local w=Instance.new("WedgePart");w.Name="WingSlope";w.Size=V(WT,yH-yL,SL)
		w.CFrame=L(X(U0+SL/2),(yL+yH)/2,BZ)*A(0,sx*math.pi/2,0)
		w.Color,w.Anchored,w.CanTouch=BLACK,true,false
		w.TopSurface,w.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		w.Parent=detail
		-- vien vang tren mep: doan bang + doan doc
		b("WingCap",V(U1-U0-SL,.16,WT+.1),L(X((U0+SL+U1)/2),yH+.08,BZ),GOLD,nil,false)
		local dx,dy=X(U0+SL)-X(U0),yH-yL
		b("WingCap",V(math.sqrt(dx*dx+dy*dy),.16,WT+.1),L((X(U0)+X(U0+SL))/2,(yL+yH)/2+.08,BZ)*A(0,0,atan2(dy,dx)),GOLD,nil,false)
		-- dai vang gay khuc: ngang o tren roi doc xuong phia be
		face("WingGold",U0+1.9,Y+1.55,U1-.35,Y+1.55,.42,GOLD)
		face("WingGold",U0+.7,Y+.8,U0+1.9,Y+1.55,.42,GOLD)
		-- dai go gu song song ben duoi, dau trong vat cheo theo dai vang
		face("WingWood",U0+2.4,Y+.95,U1-.35,Y+.95,.36,MAHO_T)
		face("WingWood",U0+2.0,Y+.7,U0+2.4,Y+.95,.36,MAHO_T)
		-- tru goc: de vang, than den, mu vang
		local x=sx*9.35
		b("PillarBase",V(1.85,.38,1.85),L(x,Y+.19,BZ),GOLD)
		b("CornerPillar",V(1.6,2.0,1.6),L(x,Y+.38+1.0,BZ),BLACK)
		b("PillarCap",V(1.85,.45,1.85),L(x,Y+2.38+.22,BZ),GOLD)
		b("PillarCapTop",V(1.2,.16,1.2),L(x,Y+2.83+.08,BZ),GOLD_D)
	end
end

local function hardwoodHoop(h,H,s)
	local GOLD,BLACK,WHITE=s.Accent,s.Support,s.Paint
	local PZ=-1.55
	local function bp(name,size,cf,color) local o=p(h,name,size,cf,color);o.CanTouch=false;return o end
	-- be den chan cot: de vang, than den, vien vang, qua bong vang mat truoc
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.9,.35,2.9),GOLD,H(0,.17,PZ) end
	bp("Pedestal",V(3.3,2.3,2.4),H(0,.35+1.15,PZ),BLACK)
	bp("PedestalTop",V(3.5,.3,2.6),H(0,2.8,PZ),GOLD)
	for _,sx in ipairs({-1,1})do bp("PedestalShoulder",V(.55,1.75,2.1),H(sx*1.9,.35+.87,PZ),BLACK)end
	-- mat truoc be huong +Z station = -Z cua H
	local face=H(0,1.5,PZ-1.22)*A(-math.pi/2,0,0)
	ballEmblem(h,face,.85,GOLD,BLACK)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.CFrame=V(1.15,5.4,1.15),BLACK,H(0,2.95+2.7,PZ) end
	bp("PoleCollar",V(1.45,.3,1.45),H(0,3.2,PZ),GOLD)
	bp("PoleCollar",V(1.45,.3,1.45),H(0,8.1,PZ),GOLD)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Size,arm.Color,arm.CFrame=V(.9,.9,1.0),BLACK,H(0,8.55,-1.75) end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Color=GOLD end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=WHITE end end
end

-- Theme "Steel" = san 08 (docs/reference/plot_redesign/slot_courts/08_steel.webp):
-- mat san den, tuong ton xanh gan song + ray/tru thep tan dinh, den vang tren tuong, mat truoc soc vang-den + bien so thep,
-- 4 khoi goc thep; cuoi san: tuong ton, vach soc tren san, thung go, thung phuy, khung gian thep + 2 den long.
local function buildSteel(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local BLUE,RIB,STEEL,STEEL_D,STEEL_L=hex("4D6B93"),hex("3A5578"),s.Support,hex("5B6068"),hex("A9AEB5")
	local HAZ,INK,GLOW,WOOD,WHITE=s.Accent,hex("2A2B2E"),hex("FFC94A"),hex("E9A42A"),s.Paint
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function rivet(cf) local o=b("Rivet",V(.22,.22,.22),cf,STEEL_L,M.Metal,false);o.Shape=Enum.PartType.Ball;return o end
	-- vach trang: 2 duong bien doc, key + vach cham, cung 3 diem (cuoi san la vach soc)
	local IX,IZ0,IZ1=8.75,-20.55,20.2
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.28,WHITE)end
	local KW,K1=6.8,-12.4
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,K1),.28,WHITE)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.28,WHITE)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.2,-16,-13.8})do
		local t=p(detail,"KeyTick",V(.8,.03,.26),L(x*(KW/2+.45),Y+.02,z),WHITE);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.28,WHITE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.28,WHITE)
	end
	-- o nem: de thep, khung vang vat goc, tam thep van, 4 bulong
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	b("PadBase",V(6.5,.12,6.5),L(0,.56,16.2),STEEL_D,M.Metal)
	for _,x in ipairs({-3,3})do for _,z in ipairs({13.2,19.2})do
		b("PadChamfer",V(.75,.2,.75),L(x,.575,z)*A(0,math.pi/4,0),STEEL_D,M.Metal,false)
	end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Material,inset.Size,inset.CFrame=hex("8E9198"),M.DiamondPlate,V(4.7,.08,4.7),L(0,.71,16.2) end
	for _,x in ipairs({-1.85,1.85})do for _,z in ipairs({14.35,18.05})do rivet(L(x,.77,z))end end
	-- tuong ton 2 ben: ray tren tan dinh, tru thep, gan song + den vang ca 2 mat
	local WH,T,SX=1.45,.7,9.8
	local WZ0,WZ1=-20.0,19.85
	local posts={-13.4,-5.0,3.4,11.8}
	local lights={-16.7,-9.2,-.8,7.6,15.8}
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,WH,WZ1-WZ0),L(sx*SX,Y+WH/2,(WZ0+WZ1)/2),BLUE,M.Metal)
		b("WallRail",V(T+.2,.22,WZ1-WZ0),L(sx*SX,Y+WH+.11,(WZ0+WZ1)/2),STEEL,M.Metal)
		for z=WZ0+1.1,WZ1-.5,2.2 do rivet(L(sx*SX,Y+WH+.24,z))end
		for _,face in ipairs({-1,1})do -- -1 mat trong, 1 mat ngoai
			local fx,d=sx*(SX+face*T/2),sx*face
			for z=WZ0+.65,WZ1-.3,1.3 do
				local near=false
				for _,pz in ipairs(posts)do if math.abs(z-pz)<.75 then near=true end end
				for _,lz in ipairs(lights)do if math.abs(z-lz)<.85 then near=true end end
				if not near then b("Rib",V(.08,WH-.2,.18),L(fx+d*.04,Y+WH/2,z),RIB,M.Metal,false)end
			end
			for _,lz in ipairs(lights)do
				b("LightFrame",V(.14,.7,1.45),L(fx+d*.07,Y+.78,lz),STEEL_D,M.Metal,false)
				b("LightGlow",V(.06,.46,1.15),L(fx+d*.16,Y+.78,lz),GLOW,M.Neon,false)
			end
			for _,pz in ipairs(posts)do for _,y in ipairs({Y+.4,Y+1.25})do rivet(L(fx+d*.22,y,pz))end end
		end
		for _,pz in ipairs(posts)do b("WallPost",V(T+.36,WH+.32,.8),L(sx*SX,Y+(WH+.32)/2,pz),STEEL,M.Metal)end
		-- khoi goc truoc
		local x,z=sx*9.25,20.85
		b("CornerBlock",V(1.9,WH+.55,1.9),L(x,Y+(WH+.55)/2,z),STEEL,M.Metal,false)
		for _,a in ipairs({-.6,.6})do
			for _,y in ipairs({Y+.4,Y+1.6})do
				rivet(L(x+a,y,z+.97));rivet(L(x+sx*.97,y,z+a))
			end
			for _,c in ipairs({-.6,.6})do rivet(L(x+a,Y+WH+.57,z+c))end
		end
	end
	-- mat truoc: tuong ton, ray tan dinh, dai soc vang-den, bien so thep (khong va cham: loi vao)
	local FZ,FT=21.2,.8
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,WH,FT),L(0,Y+WH/2,FZ),BLUE,M.Metal,false)
	b("FrontRail",V(16.6,.22,FT+.2),L(0,Y+WH+.11,FZ),STEEL,M.Metal,false)
	for x=-7.5,7.6,1.5 do rivet(L(x,Y+WH+.24,FZ))end
	for x=-7.8,7.85,1.2 do
		if math.abs(x)>1.75 then b("Rib",V(.18,.68,.08),L(x,Y+1.06,fo+.04),RIB,M.Metal,false)end
		b("Rib",V(.18,WH-.2,.08),L(x,Y+WH/2,FZ-FT/2-.04),RIB,M.Metal,false)
	end
	for _,sx in ipairs({-1,1})do
		local xm,len=sx*(1.75+8.3)/2,8.3-1.75
		b("HazardBand",V(len,.4,.04),L(xm,Y+.42,fo+.02),INK,nil,false)
		for k=0,8 do b("HazardStripe",V(.3,.62,.03),L(sx*(2.1+k*.7),Y+.42,fo+.045)*A(0,0,.75),HAZ,nil,false)end
		b("HazardLip",V(len,.16,.1),L(xm,Y+.68,fo+.05),BLUE,M.Metal,false)
		b("HazardLip",V(len,.16,.1),L(xm,Y+.16,fo+.05),BLUE,M.Metal,false)
	end
	b("NumberFrame",V(3.0,1.3,.14),L(0,Y+.75,fo+.07),STEEL_D,M.Metal,false)
	for _,x in ipairs({-1.27,1.27})do for _,y in ipairs({Y+.3,Y+1.2})do rivet(L(x,y,fo+.16))end end
	local plate=b("Number",V(2.3,.85,.1),L(0,Y+.75,fo+.19),INK,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,WHITE)
	-- cuoi san: 2 nua tuong ton, vach soc tren san, khoi goc + cot khung gian, xa ngang, thanh giang, den long
	local BZ,BT,BH=-21.7,.7,2.2
	for _,sx in ipairs({-1,1})do
		local x0,x1=1.85,8.3
		local xm,len=sx*(x0+x1)/2,x1-x0
		b("BackWall",V(len,BH,BT),L(xm,Y+BH/2,BZ),BLUE,M.Metal)
		b("BackRail",V(len,.2,BT+.2),L(xm,Y+BH+.1,BZ),STEEL,M.Metal)
		for u=x0+.5,x1-.3,1.2 do b("Rib",V(.18,BH-.2,.08),L(sx*u,Y+BH/2,BZ+BT/2+.04),RIB,M.Metal,false)end
		b("HazardFloor",V(len,.03,.8),L(xm,Y+.015,-20.95),INK,nil,false)
		for u=x0+.45,x1-.4,.75 do b("HazardStripe",V(.32,.03,1.0),L(sx*u,Y+.035,-20.95)*A(0,.75,0),HAZ,nil,false)end
		b("HazardLip",V(len,.08,.24),L(xm,Y+.04,-20.55),hex("5F7896"),M.Metal,false)
		local x,z=sx*9.25,-21.0
		b("BackCorner",V(1.9,BH+.2,1.9),L(x,Y+(BH+.2)/2,z),STEEL,M.Metal)
		for _,a in ipairs({-.6,.6})do for _,y in ipairs({Y+.45,Y+1.95})do
			rivet(L(x+a,y,z+.97));rivet(L(x+sx*.97,y,z+a))
		end end
		local cy0=Y+BH+.2
		b("GantryColumn",V(1.0,11.9-cy0,1.0),L(x,(cy0+11.9)/2,z),STEEL,M.Metal)
		b("ColumnCollar",V(1.3,.35,1.3),L(x,cy0+.17,z),STEEL_D,M.Metal)
		b("ColumnBracket",V(1.45,1.3,1.45),L(x,11.5,z),STEEL,M.Metal)
		for _,a in ipairs({-.38,.38})do for _,dy in ipairs({-.35,.35})do rivet(L(x+a,11.5+dy,z+.74))end end
		for _,a in ipairs({6.6,7.6})do rivet(L(sx*a,11.5,z+.42))end
		local a,c=P(sx*7.3,11.1,-21.15),P(sx*1.05,7.6,-21.3)
		b("Brace",V(.55,.55,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),STEEL,M.Metal)
		local lx,ly=sx*10.55,9.6
		b("LanternArm",V(.9,.2,.2),L(sx*10.1,ly+.82,z),STEEL_D,M.Metal,false)
		b("LanternCap",V(.95,.28,.95),L(lx,ly+.72,z),INK,M.Metal,false)
		b("LanternCapTop",V(.45,.2,.45),L(lx,ly+.95,z),INK,M.Metal,false)
		cylY(detail,"LanternGlow",.42,1.1,L(lx,ly,z),GLOW,M.Neon).CanCollide=false
		for _,dy in ipairs({-.3,0,.3})do cylY(detail,"LanternCage",.46,.07,L(lx,ly+dy,z),INK,M.Metal).CanCollide=false end
		b("LanternBase",V(.75,.16,.75),L(lx,ly-.63,z),INK,M.Metal,false)
	end
	b("GantryBeam",V(17.5,.8,.8),L(0,11.5,-21.0),STEEL,M.Metal)
	-- thung go (goc trai) + thung phuy (goc phai)
	local function crate(cx,cy,cz,sz,rot)
		local c=L(cx,cy,cz)*A(0,rot,0)
		b("Crate",V(sz-.1,sz-.1,sz-.1),c,hex("4A4E55"))
		local e,hs=.2,sz/2-.1
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b("CrateEdge",V(sz,e,e),c*CF(0,u*hs,v*hs),WOOD)
			b("CrateEdge",V(e,sz,e),c*CF(u*hs,0,v*hs),WOOD)
			b("CrateEdge",V(e,e,sz),c*CF(u*hs,v*hs,0),WOOD)
		end end
		local dl=(sz-.4)*1.414
		for _,r in ipairs({math.pi/4,-math.pi/4})do
			b("CrateBrace",V(.18,dl,.06),c*CF(0,0,sz/2-.05)*A(0,0,r),WOOD,nil,false)
			b("CrateBrace",V(.06,dl,.18),c*CF(sz/2-.05,0,0)*A(r,0,0),WOOD,nil,false)
		end
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do for _,w in ipairs({-1,1})do
			b("CrateCorner",V(.34,.34,.34),c*CF(u*(sz/2-.08),v*(sz/2-.08),w*(sz/2-.08)),STEEL,M.Metal,false)
		end end end
	end
	crate(-7.15,Y+1.0,-20.3,2.0,0)
	crate(-7.3,Y+2.0+.72,-20.55,1.45,.12)
	local function barrel(x,z,r,hh)
		cylY(detail,"Barrel",r,hh,L(x,Y+hh/2,z),hex("5C6068"),M.Metal)
		cylY(detail,"BarrelBand",r+.02,hh*.24,L(x,Y+hh*.5,z),HAZ).CanCollide=false
		for _,f in ipairs({.2,.8})do cylY(detail,"BarrelRim",r+.035,.08,L(x,Y+hh*f,z),STEEL_D,M.Metal).CanCollide=false end
		cylY(detail,"BarrelLid",r-.08,.04,L(x,Y+hh+.02,z),hex("6E737B"),M.Metal).CanCollide=false
	end
	barrel(5.9,-20.55,.72,2.0)
	barrel(7.4,-19.95,.62,1.6)
end

local function steelHoop(h,H,s)
	local hex=Color3.fromHex
	local STEEL,STEEL_D,STEEL_L,HAZ,INK=s.Support,hex("5B6068"),hex("A9AEB5"),s.Accent,hex("2A2B2E")
	local PZ=-1.55
	local function bp(name,size,cf,color,mat) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;return o end
	local function rivet(cf) local o=bp("Rivet",V(.22,.22,.22),cf,STEEL_L,M.Metal);o.Shape=Enum.PartType.Ball;o.CanCollide=false end
	-- be: de thep tan dinh, 2 dem vang xep chong co khoa den, cot thep chu I tan dinh
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(3.7,.45,3.0),STEEL,M.Metal,H(0,.225,PZ) end
	for _,x in ipairs({-1.4,-.47,.47,1.4})do rivet(H(x,.225,PZ-1.52))end
	for _,y in ipairs({.45+.58,.45+1.78})do
		bp("Cushion",V(2.7,1.15,2.3),H(0,y,PZ),HAZ)
		for _,sx in ipairs({-1,1})do bp("Clasp",V(.2,.55,.45),H(sx*1.4,y,PZ-.6),INK).CanCollide=false end
	end
	bp("PoleCollar",V(2.3,.22,1.7),H(0,2.92,PZ),STEEL_D,M.Metal)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.9,7.4,1.2),STEEL,M.Metal,H(0,6.73,PZ) end
	for _,sx in ipairs({-1,1})do
		bp("PoleFlange",V(.4,7.4,.1),H(sx*.72,6.73,PZ-.65),hex("858A92"),M.Metal).CanCollide=false
		for y=3.7,7.4,1.2 do rivet(H(sx*.72,y,PZ-.72))end
	end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	-- vien bang den soc vang (soc nam tren mat truoc vien, phan trong khuat sau bang)
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(9.2,5.7,.4),INK end
	local th,w,l=.75,.38,1.3
	local ey=(l/2)*math.cos(th)+(w/2)*math.sin(th)
	local ex=(l/2)*math.sin(th)+(w/2)*math.cos(th)
	for x=-3.95,3.96,.79 do for _,sy in ipairs({-1,1})do
		bp("HazardStripe",V(w,l,.03),H(x,10.7+sy*(2.85-ey),-2.52)*A(0,0,th),HAZ).CanCollide=false
	end end
	for y=8.5,12.51,.8 do for _,sx in ipairs({-1,1})do
		bp("HazardStripe",V(w,l,.03),H(sx*(4.6-ex),y,-2.52)*A(0,0,th),HAZ).CanCollide=false
	end end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=INK end end
end

local function wedge(parent,name,size,cf,color,mat)
	local w=Instance.new("WedgePart");w.Name=name;w.Size=size;w.CFrame=cf
	w.Color,w.Material,w.Anchored,w.CanTouch,w.CanCollide=color,mat or M.SmoothPlastic,true,false,false
	w.TopSurface,w.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	w.Parent=parent;return w
end
-- tam giac vuong nam trong mat phang XY cua cf (Z = phap tuyen); corner = vi tri goc vuong (BR/BL/TR/TL); (x,y) = tam khung w x h
local function tri(parent,name,cf,x,y,w,h,t,corner,color)
	local rot=({BR=A(0,math.pi/2,0),BL=A(0,-math.pi/2,0),TL=A(0,0,math.pi)*A(0,math.pi/2,0),TR=A(0,0,math.pi)*A(0,-math.pi/2,0)})[corner]
	return wedge(parent,name,V(t,h,w),cf*CF(x,y,0)*rot,color)
end
-- vuong mien phang: day o y=0 cua cf, X ngang, Y len, Z huong ra ngoai
local function crown(parent,cf,sc,color,t,tipColor)
	t=t or .06
	local band=p(parent,"CrownBand",V(2.3*sc,.45*sc,t),cf*CF(0,.225*sc,0),color);band.CanCollide,band.CanTouch=false,false
	for i,x in ipairs({-.72,0,.72})do
		local h,w=(i==2 and 1.0 or .78)*sc,.46*sc
		tri(parent,"CrownProng",cf,x*sc-w/2,.45*sc+h/2,w,h,t,"BR",color)
		tri(parent,"CrownProng",cf,x*sc+w/2,.45*sc+h/2,w,h,t,"BL",color)
		local d=math.max(.26*sc,t)
		local tip=p(parent,"CrownTip",V(d,d,d),cf*CF(x*sc,.45*sc+h,0),tipColor or color)
		tip.Shape,tip.CanCollide,tip.CanTouch=Enum.PartType.Ball,false,false
	end
end

-- Theme "Royal" = san 09 (docs/reference/plot_redesign/slot_courts/09_royal.webp):
-- san xanh navy ke o, vach vang; o nem vien vang long kem + vuong mien; tuong 2 ben kem vien vang + khien navy vuong mien,
-- tru den long navy/vang; mat truoc vang long navy + 2 thanh vang xien + bien so bat giac; cuoi san tuong navy bac thang.
local function buildRoyal(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local NAVY,GOLD,GOLD_D,CREAM,GLOW,GRID=s.Support,s.Accent,hex("D39A1C"),s.Paint,hex("FFD46A"),hex("23245E")
	local Y=.5
	local atan2=math.atan2 or math.atan
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- ke o
	for x=-7.7,7.71,2.2 do flat("TileJoint",P(x,Y+.01,-20.9),P(x,Y+.01,20.3),.07,GRID)end
	for z=-19.8,19.81,2.2 do flat("TileJoint",P(-9.3,Y+.01,z),P(9.3,Y+.01,z),.07,GRID)end
	-- vach vang
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.3,GOLD)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.3,GOLD)
	local KW,K1=7.2,-12.2
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,K1),.3,GOLD)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.3,GOLD)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.3,-16.1,-13.9})do
		local t=p(detail,"KeyTick",V(.85,.03,.3),L(x*(KW/2+.45),Y+.02,z),GOLD);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.3,GOLD)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,GOLD)
	end
	-- o nem: vien vang day, long kem, vuong mien vang (dinh huong ve ro)
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	b("PadBevel",V(6.35,.14,6.35),L(0,.57,16.2),GOLD_D)
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size,inset.CFrame=CREAM,V(4.7,.06,4.7),L(0,.69,16.2) end
	crown(detail,L(0,.73,16.2+.75)*A(-math.pi/2,0,0),1.05,GOLD,.04)
	-- tru den long
	local function lanternPost(x,z,bodyH,wd)
		wd=wd or 1.4
		b("PostBase",V(wd+.3,.35,wd+.3),L(x,Y+.175,z),GOLD)
		b("PostBody",V(wd,bodyH,wd),L(x,Y+.35+bodyH/2,z),NAVY)
		local yc=Y+.35+bodyH*.45
		for _,f in ipairs({-1,1})do
			b("PostInset",V(wd*.5,bodyH*.55,.06),L(x,yc,z+f*(wd/2+.03)),CREAM,nil,false)
			b("PostInset",V(.06,bodyH*.55,wd*.5),L(x+f*(wd/2+.03),yc,z),CREAM,nil,false)
		end
		local yt=Y+.35+bodyH
		b("PostBand",V(wd+.3,.35,wd+.3),L(x,yt+.175,z),GOLD)
		b("LampPlinth",V(wd-.2,.15,wd-.2),L(x,yt+.425,z),GOLD_D)
		b("LampGlow",V(wd-.45,.65,wd-.45),L(x,yt+.5+.325,z),GLOW,M.Neon)
		b("LampCap",V(wd-.15,.2,wd-.15),L(x,yt+1.25,z),GOLD)
		b("LampCapTop",V(wd-.6,.12,wd-.6),L(x,yt+1.41,z),GOLD_D)
	end
	-- tuong 2 ben: panel kem, de + ray vang; khien navy vuong mien tren khoi vang; tru den o giua
	local SX,WZ0,WZ1=9.85,-20.2,20.05
	for _,sx in ipairs({-1,1})do
		local zc,len=(WZ0+WZ1)/2,WZ1-WZ0
		b("WallBase",V(.75,.22,len),L(sx*SX,Y+.11,zc),GOLD)
		b("WallPanel",V(.42,1.05,len),L(sx*SX,Y+.22+.525,zc),CREAM)
		b("WallRail",V(.8,.26,len),L(sx*SX,Y+1.27+.13,zc),GOLD)
		for _,z in ipairs({-10.5,10.5})do
			b("ShieldBlock",V(.45,2.0,2.1),L(sx*9.5,Y+1.25,z),GOLD)
			local cf=L(sx*9.27,Y+1.35,z)*A(0,-sx*math.pi/2,0)
			local g=p(detail,"Shield",V(1.7,1.1,.06),cf*CF(0,.15,0),GOLD);g.CanCollide,g.CanTouch=false,false
			tri(detail,"ShieldPoint",cf,-.425,-.675,.85,.55,.06,"TR",GOLD)
			tri(detail,"ShieldPoint",cf,.425,-.675,.85,.55,.06,"TL",GOLD)
			local n=p(detail,"Shield",V(1.4,.9,.06),cf*CF(0,.17,.05),NAVY);n.CanCollide,n.CanTouch=false,false
			tri(detail,"ShieldPoint",cf*CF(0,0,.05),-.35,-.505,.7,.45,.06,"TR",NAVY)
			tri(detail,"ShieldPoint",cf*CF(0,0,.05),.35,-.505,.7,.45,.06,"TL",NAVY)
			crown(detail,cf*CF(0,-.22,.1),.36,GOLD,.05)
		end
		lanternPost(sx*SX,0,1.15,1.2)
		lanternPost(sx*9.3,20.85,1.35)
		lanternPost(sx*9.3,-21.0,1.35)
	end
	-- mat truoc: khoi vang long navy, 2 thanh vang xien, bien so bat giac (khong va cham: loi vao)
	local FZ,FT=21.2,.8
	local fo=FZ+FT/2
	b("FrontWall",V(17.0,1.05,FT),L(0,Y+.525,FZ),GOLD,nil,false)
	b("FrontInset",V(15.6,.62,.06),L(0,Y+.53,fo+.03),NAVY,nil,false)
	local fcf=L(0,Y+.53,fo+.07)
	local bh,d=.24,.4
	for _,sx in ipairs({-1,1})do
		local x0,x1=2.2,6.9 -- day thanh tu x0 toi x1 (tinh tu tam), dinh lech ra ngoai d
		local inner,outer=sx*x0,sx*x1
		local lo,hi=math.min(inner,outer),math.max(inner,outer)
		if sx<0 then -- dinh lech trai
			local r=p(detail,"GoldBar",V(hi-d-lo,bh,.06),fcf*CF((lo+hi-d)/2,0,0),GOLD);r.CanCollide,r.CanTouch=false,false
			tri(detail,"GoldBar",fcf,lo-d/2,0,d,bh,.06,"TR",GOLD)
			tri(detail,"GoldBar",fcf,hi-d/2,0,d,bh,.06,"BL",GOLD)
		else -- dinh lech phai
			local r=p(detail,"GoldBar",V(hi-lo-d,bh,.06),fcf*CF((lo+d+hi)/2,0,0),GOLD);r.CanCollide,r.CanTouch=false,false
			tri(detail,"GoldBar",fcf,hi+d/2,0,d,bh,.06,"TL",GOLD)
			tri(detail,"GoldBar",fcf,lo+d/2,0,d,bh,.06,"BR",GOLD)
		end
	end
	local py=Y+.6
	b("NumberFrame",V(2.0,1.25,.2),L(0,py,fo+.1),GOLD,nil,false)
	for _,x in ipairs({-1,1})do b("NumberFrame",V(.9,.9,.2),L(x*1.0,py,fo+.1)*A(0,0,math.pi/4),GOLD,nil,false)end
	local plate=b("Number",V(1.75,.95,.1),L(0,py,fo+.22),NAVY,nil,false)
	for _,x in ipairs({-1,1})do b("NumberPlate",V(.68,.68,.1),L(x*.87,py,fo+.22)*A(0,0,math.pi/4),NAVY,nil,false)end
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,CREAM)
	-- cuoi san: tuong navy, mep vang bac thang cao dan ve phia be cot
	local BZ,BT=-21.55,.55
	for _,sx in ipairs({-1,1})do
		local yL,yH=Y+1.25,Y+1.8
		b("BackBase",V(6.2,.22,BT+.2),L(sx*5.35,Y+.11,BZ),GOLD)
		b("BackPanel",V(4.0,yL-Y-.22,BT),L(sx*6.4,(Y+.22+yL)/2,BZ),NAVY)
		b("BackPanel",V(1.55,yH-Y-.22,BT),L(sx*3.025,(Y+.22+yH)/2,BZ),NAVY)
		local w=wedge(detail,"BackSlope",V(BT,yH-yL,.6),L(sx*4.1,(yL+yH)/2,BZ)*A(0,-sx*math.pi/2,0),NAVY)
		w.CanCollide=true
		b("BackPanel",V(.6,yL-Y-.22,BT),L(sx*4.1,(Y+.22+yL)/2,BZ),NAVY)
		b("BackCap",V(4.0,.22,BT+.2),L(sx*6.4,yL+.11,BZ),GOLD,nil,false)
		b("BackCap",V(1.55,.22,BT+.2),L(sx*3.025,yH+.11,BZ),GOLD,nil,false)
		local dx,dy=-sx*.6,yH-yL
		b("BackCap",V(math.sqrt(dx*dx+dy*dy)+.05,.22,BT+.2),L(sx*4.1,(yL+yH)/2+.11,BZ)*A(0,0,atan2(dy,dx)),GOLD,nil,false)
		b("BackInlay",V(3.4,.1,.04),L(sx*6.4,Y+.95,BZ+BT/2+.02),GOLD,nil,false)
	end
end

local function royalHoop(h,H,s)
	local hex=Color3.fromHex
	local NAVY,GOLD,GOLD_D,CREAM=s.Support,s.Accent,hex("D39A1C"),s.Paint
	local PZ=-1.55
	local function bp(name,size,cf,color,solid) local o=p(h,name,size,cf,color);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be vang 3 bac
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(4.2,.45,3.4),GOLD,H(0,.225,PZ) end
	bp("PedestalTier",V(3.3,.5,2.7),H(0,.7,PZ),GOLD)
	bp("PedestalTier",V(2.5,.3,2.0),H(0,1.1,PZ),GOLD_D)
	-- cot navy vien vang, vuong mien mat truoc, dau cot loe ra do bang
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.8,6.0,1.4),NAVY,M.SmoothPlastic,H(0,4.25,PZ) end
	for _,sx in ipairs({-1,1})do bp("PoleEdge",V(.2,6.0,.2),H(sx*.9,4.25,PZ-.7),GOLD,false)end
	crown(h,H(0,2.75,PZ-.72)*A(0,math.pi,0),.5,GOLD,.06)
	bp("PoleNeck",V(1.8,1.2,1.4),H(0,7.6,PZ),NAVY)
	for _,sx in ipairs({-1,1})do
		bp("PoleFlare",V(1.0,2.2,1.3),H(sx*1.25,8.0,PZ)*A(0,0,-sx*.5),NAVY)
		bp("FlareEdge",V(.2,2.2,.2),H(sx*1.25,8.0,PZ-.66)*A(0,0,-sx*.5)*CF(sx*.45,0,0),GOLD,false)
	end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	-- bang kem vien vang day; thanh navy tren dinh, 2 khoi vang, vuong mien vang + da navy
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(9.0,5.3,.5),GOLD end
	bp("CrownBar",V(6.6,.6,.45),H(0,13.65,-2.3),NAVY)
	for _,sx in ipairs({-1,1})do
		bp("CrownBarEnd",V(1.3,.75,.65),H(sx*3.75,13.72,-2.3),GOLD)
		bp("CrownBarEndTop",V(.9,.12,.45),H(sx*3.75,14.15,-2.3),GOLD_D)
	end
	local ccf=H(0,13.5,-2.45)*A(0,math.pi,0)
	crown(h,ccf,1.25,GOLD,.3)
	bp("CrownGem",V(.5,.5,.1),ccf*CF(0,.3*1.25,.18)*A(0,0,math.pi/4),NAVY,false)
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=GOLD end end
end

-- hinh pixel (sinh vat pixel tu ve): X = o sang; cf: X ngang, Y len, Z huong ra ngoai; tam hinh o goc cf
local PIXEL_BUG={
	"...XXX...",
	".XXXXXXX.",
	"XX.XXX.XX",
	"XXXXXXXXX",
	".X.X.X.X.",
	"X.......X",
}
local function pixelArt(parent,cf,px,color,rows,t)
	rows=rows or PIXEL_BUG;t=t or .06
	local W,Hh=#rows[1],#rows
	for r,row in ipairs(rows)do
		local c=1
		while c<=W do
			if row:sub(c,c)=="X" then
				local e=c
				while e<W and row:sub(e+1,e+1)=="X" do e=e+1 end
				local o=p(parent,"Pixel",V((e-c+1)*px,px,t),cf*CF(((c+e)/2-(W+1)/2)*px,((Hh+1)/2-r)*px,0),color)
				o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
				c=e+1
			else c=c+1 end
		end
	end
end

-- Theme "Arcade" = san 10 (docs/reference/plot_redesign/slot_courts/10_arcade.webp):
-- san tim ke o, key hong, vach trang; o nem khung cyan long hong + sinh vat pixel; ray hong, tuong tim gan o xien cam/cyan,
-- 4 khoi goc (truoc cyan, sau tim); mat truoc tim + 2 cap thanh cam + bien so hong; cuoi san la tu may arcade (cabinet).
local function buildArcade(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local CYAN,PINK,ORANGE,WALLP,DARK,WHITE,GRID=s.Accent,hex("EE3FA6"),hex("FF9A1F"),hex("7A28B0"),s.Support,s.Paint,hex("7B2CB2")
	local Y=.5
	local atan2=math.atan2 or math.atan
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- ke o
	for x=-7.7,7.71,2.2 do flat("TileJoint",P(x,Y+.01,-20.9),P(x,Y+.01,20.3),.07,GRID)end
	for z=-19.8,19.81,2.2 do flat("TileJoint",P(-9.3,Y+.01,z),P(9.3,Y+.01,z),.07,GRID)end
	-- key hong + vach trang bao quanh san
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	local KW,K1=7.4,-12.3
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),PINK);key.CanCollide=false
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.3,WHITE)end
	for _,z in ipairs({IZ0,IZ1})do flat("Paint",P(-IX,Y+.02,z),P(IX,Y+.02,z),.3,WHITE)end
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.3,WHITE)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.3,WHITE)
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.3,WHITE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,WHITE)
	end
	-- o nem: khung cyan vat goc, long hong, sinh vat pixel cyan (dau huong ve ro)
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	for _,x in ipairs({-3,3})do for _,z in ipairs({13.2,19.2})do
		b("PadChamfer",V(.8,.22,.8),L(x,.585,z)*A(0,math.pi/4,0),s.Floor,nil,false)
	end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size,inset.CFrame=PINK,V(4.8,.06,4.8),L(0,.69,16.2) end
	pixelArt(detail,L(0,.73,16.2)*A(-math.pi/2,0,0),.4,CYAN,nil,.04)
	-- tuong 2 ben: than tim, ray hong, o xien cam/cyan ca 2 mat
	local SX,WZ0,WZ1=9.75,-20.0,19.85
	local zc,len=(WZ0+WZ1)/2,WZ1-WZ0
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(.8,1.15,len),L(sx*SX,Y+.575,zc),WALLP)
		b("SideRail",V(.95,.42,len),L(sx*SX,Y+1.15+.21,zc),PINK)
		for i,z in ipairs({-16.5,-11.6,-6.7,-1.8,3.1,8.0,12.9,17.6})do
			local col=(i%3==2) and CYAN or ORANGE
			for _,f in ipairs({-1,1})do -- o hinh binh hanh (dinh lech ve phia truoc san)
				local cf=L(sx*(SX+f*.42),Y+.62,z)*A(0,f*sx*math.pi/2,0)
				local r=p(detail,"WallTile",V(1.2,.98,.06),cf,col);r.CanCollide,r.CanTouch=false,false
				tri(detail,"WallTile",cf,-.6-.275,0,.55,.98,.06,"TR",col)
				tri(detail,"WallTile",cf,.6+.275,0,.55,.98,.06,"BL",col)
			end
		end
		-- khoi goc truoc cyan, sau tim
		b("CornerBlock",V(2.0,1.95,2.0),L(sx*9.25,Y+.975,20.85),CYAN,nil,false)
		b("CornerCap",V(1.6,.22,1.6),L(sx*9.25,Y+2.06,20.85),hex("6FEAF0"),nil,false)
		b("BackShoulder",V(1.9,2.1,1.9),L(sx*9.3,Y+1.05,-21.0),WALLP)
		b("BackShoulderCap",V(1.55,.22,1.55),L(sx*9.3,Y+2.2,-21.0),hex("8E3BC4"))
	end
	-- mat truoc: tuong tim, 2 cap thanh cam, bien so hong vat goc (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.45,FT),L(0,Y+.725,FZ),WALLP,nil,false)
	b("FrontLip",V(16.6,.16,FT+.04),L(0,Y+1.45+.08,FZ),hex("8E3BC4"),nil,false)
	for _,sx in ipairs({-1,1})do for _,y in ipairs({Y+.5,Y+.95})do
		b("OrangeBar",V(4.4,.28,.08),L(sx*5.0,y,fo+.04),ORANGE,nil,false)
	end end
	local py=Y+.72
	-- khung bat giac = 2 hinh chu nhat cheo + 4 hinh thoi o goc
	b("NumberFrame",V(2.6,.75,.2),L(0,py,fo+.1),PINK,nil,false)
	b("NumberFrame",V(2.0,1.35,.2),L(0,py,fo+.1),PINK,nil,false)
	for _,x in ipairs({-1.0,1.0})do for _,y in ipairs({-.375,.375})do
		b("NumberFrame",V(.424,.424,.2),L(x,py+y,fo+.1)*A(0,0,math.pi/4),PINK,nil,false)
	end end
	local plate=b("Number",V(1.95,.9,.1),L(0,py,fo+.22),DARK,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,WHITE)
	-- cuoi san: tu may arcade - than tim, vien hong bac vai, vien cyan song song, mai hong + 3 o cam, 2 sinh vat pixel
	local ZF,CT=-21.0,.8
	local zm=ZF-CT/2
	b("Cabinet",V(17.2,6.5,CT),L(0,Y+3.25,zm),WALLP)
	b("Cabinet",V(12.6,7.0,CT),L(0,7.0+3.5,zm),WALLP)
	local base=L(0,0,zm)
	for _,sx in ipairs({-1,1})do
		tri(detail,"Cabinet",base,sx*7.45,8.0,2.3,2.0,CT,sx>0 and "BL" or "BR",WALLP).CanCollide=true
		-- vien hong ngoai
		b("CabinetEdge",V(.7,4.8,CT+.3),L(sx*8.55,4.6,zm),PINK)
		local dx,dy=-sx*2.3,2.0
		b("CabinetEdge",V(math.sqrt(dx*dx+dy*dy)+.35,.7,CT+.3),L(sx*7.4,8.0,zm)*A(0,0,atan2(dy,dx)),PINK)
		b("CabinetEdge",V(.7,5.0,CT+.3),L(sx*6.25,11.5,zm),PINK)
		-- vien cyan trong
		b("CabinetTrim",V(.38,4.4,.2),L(sx*7.75,4.6,ZF+.1),CYAN,nil,false)
		b("CabinetTrim",V(math.sqrt(dx*dx+dy*dy)+.2,.38,.2),L(sx*6.6,7.8,ZF+.1)*A(0,0,atan2(dy,dx)),CYAN,nil,false)
		b("CabinetTrim",V(.38,4.6,.2),L(sx*5.45,11.1,ZF+.1),CYAN,nil,false)
		-- sinh vat pixel + o cam
		pixelArt(detail,L(sx*5.1,Y+6.4,ZF+.04),.3,CYAN)
		for _,q in ipairs({{-1.0,-1.35},{-.4,-1.65},{.5,-1.35},{1.1,-1.65}})do
			b("Pixel",V(.3,.3,.06),L(sx*5.1+q[1],Y+6.4+q[2],ZF+.04),ORANGE,nil,false)
		end
	end
	b("CabinetHeader",V(14.4,1.9,CT+.5),L(0,14.95,zm+.15),PINK)
	local hz=zm+.15+(CT+.5)/2
	b("HeaderInset",V(12.6,1.0,.06),L(0,14.95,hz+.03),WALLP,nil,false)
	local hcf=L(0,14.95,hz+.07)
	for _,x in ipairs({-3.8,0,3.8})do
		local r=p(detail,"HeaderLight",V(1.8,.6,.06),hcf*CF(x,0,0),ORANGE);r.CanCollide,r.CanTouch=false,false
		tri(detail,"HeaderLight",hcf,x-.9-.175,0,.35,.6,.06,"TR",ORANGE)
		tri(detail,"HeaderLight",hcf,x+.9+.175,0,.35,.6,.06,"TL",ORANGE)
	end
end

local function arcadeHoop(h,H,s)
	local hex=Color3.fromHex
	local CYAN,PINK,ORANGE,DARK=s.Accent,hex("EE3FA6"),hex("FF9A1F"),hex("4A1A78")
	local function bp(name,size,cf,color,solid) local o=p(h,name,size,cf,color);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- chan chu A cyan + tam tim giua co 3 vach cam
	local foot=h:FindFirstChild("Foot")
	for i,sx in ipairs({-1,1})do
		local f=i==1 and foot or bp("Foot",V(1,1,1),H(0,0,0),CYAN)
		f.Size,f.Color,f.CFrame=V(1.7,1.4,1.5),CYAN,H(sx*2.3,.7,-2.25)
		local a,c=H(sx*2.2,1.3,-2.25).Position,H(sx*1.25,8.35,-2.25).Position
		bp("Leg",V(.7,.7,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),CYAN)
	end
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(2.5,6.9,.4),DARK,M.SmoothPlastic,H(0,4.55,-2.05) end
	for _,y in ipairs({2.3,2.75,3.2})do bp("OrangeBar",V(1.3,.28,.06),H(0,y,-2.28),ORANGE,false)end
	local arm=h:FindFirstChild("Arm")
	if arm then arm:Destroy() end
	-- bang trang vien hong, khung cyan day, o ngam hong
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(9.2,5.4,.45),CYAN end
	bp("BoardBorder",V(8.3,5.0,.46),H(0,10.7,-2.55),PINK,false)
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=PINK end end
end

-- hinh binh hanh trong mat phang XY cua cf (Z = phap tuyen): day [x0,x1] o y-h/2, dinh lech d theo X
local function para(parent,name,cf,x0,x1,h,d,t,color,mat)
	local lo,hi=math.min(x0,x1),math.max(x0,x1)
	local list={}
	if d<0 then -- dinh lech trai
		list[1]=p(parent,name,V(hi+d-lo,h,t),cf*CF((lo+hi+d)/2,0,0),color,mat)
		list[2]=tri(parent,name,cf,lo+d/2,0,-d,h,t,"TR",color)
		list[3]=tri(parent,name,cf,hi+d/2,0,-d,h,t,"BL",color)
	else
		list[1]=p(parent,name,V(hi-lo-d,h,t),cf*CF((lo+d+hi)/2,0,0),color,mat)
		list[2]=tri(parent,name,cf,hi+d/2,0,d,h,t,"TL",color)
		list[3]=tri(parent,name,cf,lo+d/2,0,d,h,t,"BR",color)
	end
	for _,o in ipairs(list)do o.Material=mat or o.Material;o.CanCollide,o.CanTouch=false,false end
	return list
end

-- Theme "Cyber" = san 11 (docs/reference/plot_redesign/slot_courts/11_cyber.webp):
-- san den, vach neon cyan + key neon hong; tuong khoi xam dam vat goc, dai neon cyan doc mep + o neon hong;
-- mat truoc dai neon hong gay khuc + bien so luc giac vien cyan; cuoi san 2 vay cao + khoi thap o neon hong.
local function buildCyber(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local CYAN,MAG,DARK,DARK_L,FLOOR=s.Accent,s.Paint,s.Support,hex("4A4E58"),s.Floor
	local Y=.5
	local NEON=M.Neon
	local atan2=math.atan2 or math.atan
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- khoi vat 8 canh (2 hinh chu nhat cheo + 4 tru vat goc)
	local function octo(name,x,y,z,w,h,dpt,c,color)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color)
		local sq=c*1.414
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(sq,h,sq),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color)
		end end
	end
	-- vach neon
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.22,CYAN,NEON)end
	for _,z in ipairs({IZ0,IZ1})do flat("Paint",P(-IX,Y+.02,z),P(IX,Y+.02,z),.22,CYAN,NEON)end
	local KW,K1=7.0,-12.6
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.22,MAG,NEON)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.22,MAG,NEON)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.6,-16.4,-14.2})do
		local t=p(detail,"KeyTick",V(.9,.03,.2),L(x*(KW/2+.5),Y+.025,z),MAG,NEON);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.22,CYAN,NEON)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.22,CYAN,NEON)
	end
	-- o nem: de toi, vien neon cyan vuong tren mat, vach neon hong o mat truoc/ben
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=DARK
	b("PadLip",V(6.6,.14,6.6),L(0,.57,16.2),DARK_L)
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size,inset.CFrame=FLOOR,V(5.3,.05,5.3),L(0,.7,16.2) end
	for _,q in ipairs({{0,-2.1,4.42,.22},{0,2.1,4.42,.22},{-2.1,0,.22,4.42},{2.1,0,.22,4.42}})do
		b("PadNeon",V(q[3],.03,q[4]),L(q[1],.735,16.2+q[2]),CYAN,NEON,false)
	end
	for _,x in ipairs({-1.6,1.6})do b("PadNeon",V(1.4,.09,.04),L(x,.58,19.22),MAG,NEON,false)end
	for _,sx in ipairs({-1,1})do b("PadNeon",V(.04,.09,1.4),L(sx*3.02,.58,16.2),MAG,NEON,false)end
	-- tuong 2 ben: than xam dam, nap sang, dai neon cyan sat mep tren; 3 khoi cao co o neon hong (ca 2 mat)
	local SX,WZ0,WZ1=9.75,-20.0,19.85
	local zc,len=(WZ0+WZ1)/2,WZ1-WZ0
	local pods={-13.5,-2.5,8.5}
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(.8,1.0,len),L(sx*SX,Y+.5,zc),DARK)
		b("SideCap",V(.6,.12,len),L(sx*SX,Y+1.06,zc),DARK_L)
		for _,f in ipairs({-1,1})do b("WallNeon",V(.05,.16,len-.4),L(sx*(SX+f*.42),Y+.82,zc),CYAN,NEON,false)end
		for _,z in ipairs(pods)do
			b("WallPod",V(1.0,1.4,3.4),L(sx*SX,Y+.7,z),DARK)
			b("WallPodCap",V(.8,.14,3.1),L(sx*SX,Y+1.47,z),DARK_L)
			for _,f in ipairs({-1,1})do
				local cf=L(sx*(SX+f*.52),Y+.75,z)*A(0,f*sx*math.pi/2,0)
				para(detail,"PodNeon",cf,-1.0,1.0,.5,-.45,.05,MAG,NEON)
			end
		end
		-- khoi goc truoc vat 8 canh + dai neon cyan doc
		local x,z=sx*9.3,20.85
		octo("CornerBlock",x,Y+.75,z,1.9,1.5,1.9,.4,DARK)
		b("CornerCap",V(1.3,.14,1.3),L(x,Y+1.57,z),DARK_L)
		b("CornerNeon",V(.14,1.0,.05),L(x+sx*.55,Y+.75,z+.97),CYAN,NEON,false)
		b("CornerNeon",V(.05,1.0,.14),L(x+sx*.97,Y+.75,z-.55),CYAN,NEON,false)
		-- vay cao cuoi san: de vat, than dung, dinh vat; o neon hong + dai cyan gay khuc mat truoc
		local fx,fz=sx*8.5,-21.2
		octo("FinBase",fx,Y+.6,fz,2.2,1.2,1.8,.35,DARK)
		b("Fin",V(1.4,3.6,.8),L(fx,Y+1.2+1.8,fz-.2),DARK)
		wedge(detail,"FinTop",V(.8,.9,1.4),L(fx,Y+4.8+.45,fz-.2)*A(0,-sx*math.pi/2,0),DARK).CanCollide=true
		local fcf=L(fx,0,fz-.2+.42)
		para(detail,"FinNeon",fcf*CF(0,Y+3.6,0),-.4,.4,1.2,-sx*.3,.05,MAG,NEON)
		b("FinNeon",V(.18,1.3,.05),L(fx-sx*.25,Y+1.95,fz+.22),CYAN,NEON,false)
		local a,c=V(fx-sx*.25,Y+2.6,0),V(fx+sx*.05,Y+3.0,0)
		local dx,dy=c.X-a.X,c.Y-a.Y
		b("FinNeon",V(.18,math.sqrt(dx*dx+dy*dy)+.15,.05),L((a.X+c.X)/2,(a.Y+c.Y)/2,fz+.22)*A(0,0,-atan2(dx,dy)),CYAN,NEON,false)
		-- khoi thap giua vay va be cot, o neon hong tren mat tren
		local bx=sx*5.0
		b("BackBlock",V(4.4,1.0,1.4),L(bx,Y+.5,-21.1),DARK)
		b("BackBlockCap",V(4.2,.12,1.1),L(bx,Y+1.06,-21.1),DARK_L)
		para(detail,"BackNeon",L(bx,Y+1.13,-21.1)*A(-math.pi/2,0,0),-1.4,1.4,.5,sx*.4,.03,MAG,NEON)
	end
	-- mat truoc: 2 khoi toi, dai neon hong gay khuc, khoi luc giac bien so vien neon cyan (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	for _,sx in ipairs({-1,1})do
		b("FrontWall",V(6.0,1.15,FT),L(sx*5.25,Y+.575,FZ),DARK,nil,false)
		b("FrontCap",V(5.8,.12,FT-.2),L(sx*5.25,Y+1.21,FZ),DARK_L,nil,false)
		-- ‾‾\ (trai) va /‾‾ (phai): doan ngang o ngoai, doan xien xuong phia giua
		b("FrontNeon",V(3.0,.2,.05),L(sx*6.0,Y+.82,fo+.03),MAG,NEON,false)
		local a,c=V(sx*4.5,Y+.82,0),V(sx*3.6,Y+.4,0)
		local dx,dy=c.X-a.X,c.Y-a.Y
		b("FrontNeon",V(math.sqrt(dx*dx+dy*dy)+.12,.2,.05),L((a.X+c.X)/2,(a.Y+c.Y)/2,fo+.03)*A(0,0,atan2(dy,dx)),MAG,NEON,false)
	end
	local py=Y+.7
	b("NumberBlock",V(2.4,1.4,1.1),L(0,py,FZ+.05),DARK,nil,false)
	for _,sx in ipairs({-1,1})do b("NumberBlock",V(.99,.99,1.1),L(sx*1.2,py,FZ+.05)*A(0,0,math.pi/4),DARK,nil,false)end
	local zo=FZ+.05+.55+.02
	for _,y in ipairs({-.38,.38})do b("NumberNeon",V(1.8,.08,.04),L(0,py+y,zo),CYAN,NEON,false)end
	for _,sx in ipairs({-1,1})do for _,sy in ipairs({-1,1})do
		b("NumberNeon",V(.08,.6,.04),L(sx*1.09,py+sy*.19,zo)*A(0,0,sx*sy*.785),CYAN,NEON,false)
	end end
	local plate=b("Number",V(1.6,.62,.04),L(0,py,zo),DARK,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,CYAN)
end

local function cyberHoop(h,H,s)
	local hex=Color3.fromHex
	local CYAN,MAG,DARK,DARK_L=s.Accent,s.Paint,s.Support,hex("4A4E58")
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be toi 2 bac + 2 khoi xien hai ben
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.6,.6,3.0),DARK,H(0,.3,PZ) end
	bp("PedestalStep",V(2.6,.6,2.3),H(0,.9,PZ),DARK_L)
	for _,sx in ipairs({-1,1})do wedge(h,"PedestalWing",V(2.2,1.6,1.1),H(sx*2.3,.8,PZ)*A(0,-sx*math.pi/2,0),DARK).CanCollide=true end
	-- cot toi nhieu dot, dai neon cyan mat truoc, 2 tam giap ben
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.3,7.0,1.2),DARK,M.SmoothPlastic,H(0,4.7,PZ) end
	for _,y in ipairs({2.9,5.1})do bp("PoleNeon",V(.38,1.6,.06),H(0,y,PZ-.62),CYAN,M.Neon,false)end
	for _,sx in ipairs({-1,1})do
		bp("PoleArmor",V(.45,4.6,1.0),H(sx*.86,5.3,PZ+.1),DARK_L)
		bp("ArmorNeon",V(.12,1.3,.05),H(sx*.86,6.6,PZ-.43),CYAN,M.Neon,false)
	end
	-- song lung sau kinh len tren bang, tay noi bang
	bp("Spine",V(1.2,6.2,.8),H(0,10.9,PZ+.1),DARK)
	bp("SpineCap",V(1.5,.5,1.0),H(0,14.15,PZ+.1),DARK_L)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Size,arm.Color,arm.CFrame=V(.8,.8,.9),DARK,H(0,10.7,-1.95) end
	-- bang kinh trong, khung toi 4 thanh, vien neon cyan, o ngam cyan, 2 soc neon hong o goc
	local board=h:FindFirstChild("Backboard")
	if board then board.Color,board.Material,board.Transparency=hex("9FB6CC"),M.Glass,.6 end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color,trim.CFrame=V(8.6,.35,.55),DARK,H(0,10.7+2.42,-2.57) end
	bp("BoardFrame",V(8.6,.35,.55),H(0,10.7-2.42,-2.57),DARK)
	for _,sx in ipairs({-1,1})do bp("BoardFrame",V(.35,5.2,.55),H(sx*4.12,10.7,-2.57),DARK)end
	for _,y in ipairs({-2.0,2.0})do bp("BoardNeon",V(7.3,.1,.04),H(0,10.7+y,-2.83),CYAN,M.Neon,false)end
	for _,sx in ipairs({-1,1})do bp("BoardNeon",V(.1,4.1,.04),H(sx*3.65,10.7,-2.83),CYAN,M.Neon,false)end
	bp("BoardStripe",V(.3,1.5,.04),H(3.05,12.15,-2.84)*A(0,0,math.pi/4),MAG,M.Neon,false)
	bp("BoardStripe",V(.3,1.5,.04),H(-3.05,9.25,-2.84)*A(0,0,math.pi/4),MAG,M.Neon,false)
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color,o.Material=CYAN,M.Neon end end
end

-- tinh the: than lang tru + chop nhon (2 wedge), cf: goc o day, Y = truc tinh the, Z = mat truoc
local function crystal(parent,cf,w,h,tipH,color,light,mat)
	mat=mat or M.Ice
	local d=w*.8
	local shaft=p(parent,"Crystal",V(w,h,d),cf*CF(0,h/2,0),color,mat);shaft.CanTouch=false;shaft.Transparency=.08
	for _,q in ipairs({{-w/4,"BR"},{w/4,"BL"}})do
		local t=tri(parent,"CrystalTip",cf,q[1],h+tipH/2,w/2,tipH,d,q[2],color);t.Material=mat;t.Transparency=.08
	end
	if light then
		local f=p(parent,"CrystalFacet",V(w*.28,h*.85,.04),cf*CF(-w*.12,h*.5,d/2+.02),light,mat)
		f.CanCollide,f.CanTouch=false,false
	end
end
-- hinh thoi dung trong mat phang XY cua cf (4 tam giac vuong)
local function diamondXY(parent,name,cf,w,h,t,color,mat)
	for _,q in ipairs({{-w/4,h/4,"BR"},{w/4,h/4,"BL"},{-w/4,-h/4,"TR"},{w/4,-h/4,"TL"}})do
		local o=tri(parent,name,cf,q[1],q[2],w/2,h/2,t,q[3],color);if mat then o.Material=mat end
	end
end

-- Theme "Ice" = san 12 (docs/reference/plot_redesign/slot_courts/12_ice.webp):
-- mat bang xanh, key bang mo vien trang, dai sang cyan sat chan tuong; tuong khoi bang + nap tuyet trang, o bang phat sang;
-- o nem khung tuyet + bong tuyet; cuoi san khoi bang phu tuyet + 2 cum tinh the; cot bang co tinh the bao quanh.
local function buildIce(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local ICE,ICE_L,ICE_D,SNOW,GLOW,FROST,CRYS=s.Support,hex("8ED3F5"),hex("3E95D6"),s.Paint,s.Accent,hex("CFE3F0"),hex("7FD3FF")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function octo(name,x,y,z,w,h,dpt,c,color,mat)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color,mat)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color,mat)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,h,c*1.414),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color,mat)
		end end
	end
	-- dai sang cyan sat chan tuong (2 ben + truoc), key bang mo, vach trang
	local GX,IZ0,IZ1=9.2,-20.55,20.6
	for _,x in ipairs({-GX,GX})do flat("GlowStrip",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.3,GLOW,M.Neon)end
	flat("GlowStrip",P(-GX,Y+.02,IZ1),P(GX,Y+.02,IZ1),.3,GLOW,M.Neon)
	local KW,K1=7.4,-12.2
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),FROST,M.Ice);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.3,SNOW)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.3,SNOW)
	flat("Paint",P(-8.8,Y+.025,IZ0),P(8.8,Y+.025,IZ0),.3,SNOW)
	local RX,RZ,AZ=8.2,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.3,hex("BFEFFF"))end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,hex("BFEFFF"))
	end
	-- o nem: khung tuyet (StandingPad), long bang, vien sang cyan, 4 nut goc tuyet, bong tuyet trang
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=SNOW
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Material,inset.Size,inset.CFrame=hex("8CC9EE"),M.Ice,V(4.9,.05,4.9),L(0,.69,16.2) end
	for _,q in ipairs({{0,-2.35,4.5,.16},{0,2.35,4.5,.16},{-2.35,0,.16,4.5},{2.35,0,.16,4.5}})do
		b("PadGlow",V(q[3],.03,q[4]),L(q[1],.72,16.2+q[2]),GLOW,M.Neon,false)
	end
	for _,x in ipairs({-2.65,2.65})do for _,z in ipairs({13.55,18.85})do
		b("PadCornerCap",V(1.0,.3,1.0),L(x,.73,z),SNOW,nil,false)
		b("PadCornerTop",V(.7,.08,.7),L(x,.92,z),hex("E3EEF5"),nil,false)
	end end
	local fy=.73
	for k=0,2 do b("Snowflake",V(.2,.03,3.0),L(0,fy,16.2)*A(0,k*math.pi/3,0),SNOW,nil,false)end
	for k=0,5 do
		local a=k*math.pi/3
		local px,pz=math.sin(a)*.95,math.cos(a)*.95
		for _,o in ipairs({-.75,.75})do
			local ba=a+o
			b("Snowflake",V(.16,.03,.6),L(px+math.sin(ba)*.28,fy,16.2+pz+math.cos(ba)*.28)*A(0,ba,0),SNOW,nil,false)
		end
	end
	-- tuong 2 ben: 5 khoi bang + nap tuyet, khoi le co o bang phat sang mat ngoai
	local SX,WZ0,WZ1=9.75,-20.1,19.85
	local n=5
	for _,sx in ipairs({-1,1})do
		for i=0,n-1 do
			local z0=WZ0+(WZ1-WZ0)*i/n
			local z1=WZ0+(WZ1-WZ0)*(i+1)/n
			local zm,ln=(z0+z1)/2,z1-z0
			b("WallIce",V(.8,.72,ln-.08),L(sx*SX,Y+.36,zm),ICE,M.Ice)
			b("WallSnow",V(.95,.32,ln-.14),L(sx*SX,Y+.72+.16,zm),SNOW)
			if i%2==0 then b("WallGlow",V(.05,.48,ln-1.0),L(sx*(SX+.42),Y+.36,zm),hex("6FE0FF"),M.Neon,false)end
		end
		-- khoi goc truoc + sau: bang 8 canh, nap sang
		for _,z in ipairs({20.85,-21.0})do
			octo("CornerIce",sx*9.3,Y+.7,z,1.9,1.4,1.9,.4,ICE_L,M.Ice)
			b("CornerCap",V(1.2,.14,1.2),L(sx*9.3,Y+1.47,z),hex("BDE9FB"),M.Ice)
		end
	end
	-- mat truoc: khoi bang (ngoai co o phat sang) + nap tuyet, bien so bang 8 canh vien trang (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	for _,sx in ipairs({-1,1})do
		for _,q in ipairs({{1.5,4.9,false},{4.95,8.35,true}})do
			local xm,w=sx*(q[1]+q[2])/2,q[2]-q[1]
			b("FrontIce",V(w-.06,.72,FT),L(xm,Y+.36,FZ),ICE,M.Ice,false)
			b("FrontSnow",V(w-.12,.32,FT+.1),L(xm,Y+.72+.16,FZ),SNOW,nil,false)
			if q[3] then b("FrontGlow",V(w-.5,.48,.05),L(xm,Y+.36,fo+.02),hex("6FE0FF"),M.Neon,false)end
		end
	end
	local py=Y+.65
	local function oct2(name,w,h,c,dz,dpt,color,mat)
		b(name,V(w,h-2*c,dpt),L(0,py,dz),color,mat,false)
		b(name,V(w-2*c,h,dpt),L(0,py,dz),color,mat,false)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,c*1.414,dpt),L(u*(w/2-c),py+v*(h/2-c),dz)*A(0,0,math.pi/4),color,mat,false)
		end end
	end
	oct2("NumberFrame",2.9,1.5,.35,FZ+.15,1.0,SNOW)
	oct2("NumberIce",2.55,1.2,.3,FZ+.22,1.0,ICE_D,M.Ice)
	local plate=b("Number",V(2.0,.8,.04),L(0,py,FZ+.74),ICE_D,M.Ice,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,SNOW)
	-- cuoi san: khoi bang phu tuyet + 2 cum tinh the
	local BZ=-21.2
	for _,sx in ipairs({-1,1})do
		b("BackIce",V(6.2,.8,1.2),L(sx*5.4,Y+.4,BZ),ICE,M.Ice)
		for i,q in ipairs({{3.1,1.8,.36},{4.6,1.3,.3},{6.2,1.9,.4},{7.7,1.2,.32}})do
			b("SnowLump",V(q[2],q[3],1.35-(i%2)*.15),L(sx*q[1],Y+.8+q[3]/2,BZ+(i%2)*.05),SNOW)
		end
		local cx=sx*5.6
		local base=L(cx,Y+.8,BZ-.1)
		crystal(detail,base*A(0,sx*.25,0),1.4,3.3,1.4,CRYS,hex("C8F1FF"))
		crystal(detail,base*CF(-sx*1.35,0,.25)*A(0,sx*.4,sx*.35),.8,1.7,.8,CRYS,hex("C8F1FF"))
		crystal(detail,base*CF(sx*1.3,0,.15)*A(0,-sx*.3,-sx*.42),.9,2.1,.9,CRYS,hex("C8F1FF"))
		crystal(detail,base*CF(sx*.4,0,.65)*A(.25,0,-sx*.2),.6,1.0,.6,CRYS)
	end
end

local function iceHoop(h,H,s)
	local hex=Color3.fromHex
	local ICE,ICE_L,SNOW,CRYS,GEM=s.Support,hex("8ED3F5"),s.Paint,hex("7FD3FF"),hex("BFF4FF")
	local PZ=-1.55
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be bang 2 tang + hinh thoi sang mat truoc, tinh the 2 ben
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(3.8,.4,3.0),ICE,M.Ice,H(0,.2,PZ) end
	bp("PedestalIce",V(3.1,1.3,2.6),H(0,1.05,PZ),ICE_L,M.Ice)
	diamondXY(h,"PedestalGem",H(0,1.05,PZ-1.31)*A(0,math.pi,0),.75,.95,.06,GEM,M.Neon)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.5,5.4,1.3),ICE,M.Ice,H(0,4.4,PZ) end
	bp("PoleFlare",V(2.3,1.3,1.4),H(0,7.6,PZ),ICE_L,M.Ice)
	diamondXY(h,"PoleGem",H(0,4.7,PZ-.66)*A(0,math.pi,0),.6,1.3,.06,GEM,M.Neon)
	for _,sx in ipairs({-1,1})do
		crystal(h,H(sx*1.25,1.7,PZ-.2)*A(0,math.pi,0)*A(0,0,sx*.22),.85,2.4,.85,CRYS,hex("C8F1FF"))
		crystal(h,H(sx*1.65,1.7,PZ+.5)*A(0,math.pi,0)*A(0,0,sx*.4),.6,1.4,.6,CRYS)
	end
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color,arm.Material=ICE_L,M.Ice end
	-- bang bang trong, khung bang day, o ngam trang
	local board=h:FindFirstChild("Backboard")
	if board then board.Color,board.Material,board.Transparency=hex("A9DDF6"),M.Glass,.3 end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color,trim.Material=V(9.0,5.4,.55),hex("6EC3F0"),M.Ice end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=SNOW end end
end

-- duong nut dung nham (neon) tren mat phang XY cua cf: 1 duong zic-zac ngang + 2 nhanh len/xuong; Lg x hh la kich thuoc mat
local function lavaCracks(parent,cf,Lg,hh,k,w,color,simple)
	local atan2=math.atan2 or math.atan
	local sg=(k%2==0) and 1 or -1
	local m={{-Lg/2+.12,.1*hh*sg},{-Lg*.22,-.2*hh*sg},{Lg*.02,.14*hh*sg},{Lg*.24,-.16*hh*sg},{Lg/2-.12,.08*hh*sg}}
	local lines={m,{m[2],{-Lg*.32,-(hh/2-.06)*sg}},{m[2],{-Lg*.1,-(hh/2-.06)*sg}},{m[4],{Lg*.34,(hh/2-.06)*sg}}}
	if simple then lines={m,{m[3],{Lg*.12,-(hh/2-.1)*sg}}} end
	for _,pts in ipairs(lines)do
		for i=1,#pts-1 do
			local a,c=pts[i],pts[i+1]
			local dx,dy=c[1]-a[1],c[2]-a[2]
			local o=p(parent,"LavaCrack",V(math.sqrt(dx*dx+dy*dy)+w*.6,w,.04),cf*CF((a[1]+c[1])/2,(a[2]+c[2])/2,0)*A(0,0,atan2(dy,dx)),color,M.Neon)
			o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
		end
	end
end

-- Theme "Lava" = san 13 (docs/reference/plot_redesign/slot_courts/13_lava.webp):
-- san da toi ke o, vach trang; o nem khung cam + goc chu L sang; tuong da bazan nut dung nham sang;
-- 4 khoi goc 8 canh co vien ngoc cam; cuoi san tang da nut sang + 2 lo lua; cot da co thanh sang, bang toi vien cam.
local function buildLava(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local GLOW,STONE,STONE_L,WHITE,GRID,GOLDGLOW=s.Accent,s.Support,hex("4A4446"),s.Paint,hex("2A2628"),hex("FFC24A")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function octo(name,x,y,z,w,h,dpt,c,color,mat)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color,mat)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color,mat)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,h,c*1.414),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color,mat)
		end end
	end
	-- ke o da + vach trang
	for x=-6.6,6.61,2.2 do flat("TileJoint",P(x,Y+.01,-20.9),P(x,Y+.01,20.3),.07,GRID)end
	for z=-19.8,19.81,2.2 do flat("TileJoint",P(-9.3,Y+.01,z),P(9.3,Y+.01,z),.07,GRID)end
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.28,WHITE)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.28,WHITE)
	local KW,K1=7.0,-12.4
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,K1),.28,WHITE)end
	flat("Paint",P(-KW/2,Y+.02,K1),P(KW/2,Y+.02,K1),.28,WHITE)
	for _,x in ipairs({-1,1})do for _,z in ipairs({-18.4,-16.2,-14.0})do
		local t=p(detail,"KeyTick",V(.85,.03,.26),L(x*(KW/2+.45),Y+.02,z),WHITE);t.CanCollide=false
	end end
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.28,WHITE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.28,WHITE)
	end
	-- o nem: de da, khung cam (StandingPad), long toi, 4 goc chu L sang
	b("PadBase",V(6.6,.12,6.6),L(0,.56,16.2),STONE)
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=s.Floor,V(5.0,.05,5.0) end
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o.Color,o.Material=GLOW,M.Neon end end
	-- tuong da 2 ben: 5 khoi, nut sang tren mat tren + mat trong
	local SX,T,WZ0,WZ1=9.75,.9,-20.0,19.85
	local n=5
	for _,sx in ipairs({-1,1})do
		for i=0,n-1 do
			local z0,z1=WZ0+(WZ1-WZ0)*i/n,WZ0+(WZ1-WZ0)*(i+1)/n
			local zm,ln=(z0+z1)/2,z1-z0-.1
			local hh=1.1+((i+(sx>0 and 1 or 0))%2)*.12
			b("StoneWall",V(T,hh,ln),L(sx*SX,Y+hh/2,zm),STONE,M.Slate)
			lavaCracks(detail,L(sx*SX,Y+hh+.01,zm)*A(0,math.pi/2,0)*A(-math.pi/2,0,0),ln,T-.1,i,.15,GLOW)
			lavaCracks(detail,L(sx*(SX-T/2-.01),Y+hh/2,zm)*A(0,-sx*math.pi/2,0),ln,hh-.15,i+1,.13,GLOW)
		end
		-- khoi goc 8 canh + vien ngoc cam tren dinh
		for _,z in ipairs({20.85,-21.0})do
			octo("CornerStone",sx*9.3,Y+.8,z,1.9,1.6,1.9,.4,STONE,M.Slate)
			b("CornerGemRim",V(.95,.1,.95),L(sx*9.3,Y+1.63,z)*A(0,math.pi/4,0),STONE_L,M.Slate,false)
			b("CornerGem",V(.7,.14,.7),L(sx*9.3,Y+1.67,z)*A(0,math.pi/4,0),GLOW,M.Neon,false)
		end
	end
	-- mat truoc: 2 khoi da nut sang, khoi bien so vien neon cam 8 canh (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	for _,sx in ipairs({-1,1})do
		local xm,w=sx*(1.65+8.35)/2,8.35-1.65
		b("FrontStone",V(w,1.15,FT),L(xm,Y+.575,FZ),STONE,M.Slate,false)
		b("FrontFoot",V(w,.25,FT+.2),L(xm,Y+.125,FZ+.05),hex("27232A"),M.Slate,false)
		lavaCracks(detail,L(xm,Y+.65,fo+.01),w,.95,sx>0 and 1 or 0,.14,GLOW)
	end
	local py=Y+.72
	b("NumberStone",V(3.2,1.45,1.1),L(0,py,FZ+.05),STONE_L,M.Slate,false)
	local zo=FZ+.6+.02
	local W,Hh,c=2.3,.95,.22
	for _,y in ipairs({-Hh/2,Hh/2})do b("NumberGlow",V(W-2*c,.1,.04),L(0,py+y,zo),GLOW,M.Neon,false)end
	for _,x in ipairs({-W/2,W/2})do b("NumberGlow",V(.1,Hh-2*c,.04),L(x,py,zo),GLOW,M.Neon,false)end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		b("NumberGlow",V(.1,c*1.414+.05,.04),L(u*(W/2-c/2),py+v*(Hh/2-c/2),zo)*A(0,0,u*v*math.pi/4),GLOW,M.Neon,false)
	end end
	local plate=b("Number",V(1.8,.75,.04),L(0,py,zo),STONE_L,M.Slate,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,GOLDGLOW)
	-- cuoi san: bac da thap, tang da nut sang 2 ben be cot, 2 lo lua o goc
	local BZ=-21.25
	b("BackStep",V(16.6,.35,1.5),L(0,Y+.175,BZ),hex("27232A"),M.Slate)
	for _,sx in ipairs({-1,1})do
		for k,q in ipairs({{3.1,2.6,2.6,1.9,.2},{4.9,2.2,2.1,1.7,-.25}})do
			local cf=L(sx*q[1],Y+.35+q[3]/2-.1,BZ+(k==2 and .2 or 0))*A(.06*k,sx*q[5],sx*.05*k)
			b("Boulder",V(q[2],q[3],q[4]),cf,STONE,M.Slate)
			b("Boulder",V(q[2]*.78,q[3]*.3,q[4]*.8),cf*CF(0,q[3]/2+q[3]*.1,0)*A(0,.4,0),STONE_L,M.Slate)
			b("Boulder",V(q[2]*.5,q[3]*.55,q[4]*.7),cf*CF(-sx*q[2]*.45,-q[3]*.2,.15)*A(0,.5,.2),STONE,M.Slate)
			lavaCracks(detail,cf*CF(0,-.1,q[4]/2+.01),q[2]*.85,q[3]*.7,k,.16,GLOW,true)
		end
		-- lo lua
		local x=sx*7.6
		b("BrazierRock",V(2.0,1.3,1.7),L(x,Y+.35+.65,BZ),STONE,M.Slate)
		b("Brazier",V(1.5,.9,1.3),L(x,Y+1.65+.45,BZ),STONE_L,M.Slate)
		b("BrazierRim",V(1.65,.18,1.45),L(x,Y+2.6+.09,BZ),STONE,M.Slate)
		for _,dx in ipairs({-.38,.38})do b("BrazierWindow",V(.48,.32,.05),L(x+dx,Y+2.1,BZ+.66),GLOW,M.Neon,false)end
		for _,dz in ipairs({-.3,.3})do b("BrazierWindow",V(.05,.32,.45),L(x+sx*.76,Y+2.1,BZ+dz),GLOW,M.Neon,false)end
		local fcf=L(x,Y+2.78,BZ)
		crystal(detail,fcf,.62,.35,.95,GOLDGLOW,nil,M.Neon)
		crystal(detail,fcf*CF(-.36,0,.05)*A(0,0,.35),.42,.25,.6,GLOW,nil,M.Neon)
		crystal(detail,fcf*CF(.36,0,-.05)*A(0,0,-.35),.42,.25,.6,GLOW,nil,M.Neon)
	end
end

local function lavaHoop(h,H,s)
	local hex=Color3.fromHex
	local GLOW,STONE,STONE_L,GOLDGLOW=s.Accent,s.Support,hex("4A4446"),hex("FFC24A")
	local PZ=-1.55
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be da 2 bac co thanh sang mat truoc
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(3.2,.5,2.8),STONE,M.Slate,H(0,.25,PZ) end
	bp("Plinth",V(2.6,1.3,2.3),H(0,1.15,PZ),STONE_L,M.Slate)
	bp("PlinthGlow",V(1.6,.35,.05),H(0,1.0,PZ-1.17),GLOW,M.Neon,false)
	for _,sx in ipairs({-1,1})do bp("PlinthGlow",V(.05,.35,.5),H(sx*1.31,1.0,PZ-.7),GLOW,M.Neon,false)end
	-- cot da, thanh sang doc mat truoc, dai da
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.4,6.4,1.3),STONE,M.Slate,H(0,5.0,PZ) end
	bp("PoleGlow",V(.5,4.0,.06),H(0,4.3,PZ-.67),GLOW,M.Neon,false)
	for _,y in ipairs({2.0,6.6,7.9})do bp("PoleCollar",V(1.7,.35,1.6),H(0,y,PZ),STONE_L,M.Slate)end
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color,arm.Material=STONE,M.Slate end
	-- bang toi, khung da, vien neon cam, o ngam vang cam sang
	local board=h:FindFirstChild("Backboard")
	if board then board.Color,board.Material,board.Transparency=hex("2E2A2C"),M.Slate,0 end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color,trim.Material=V(9.0,5.5,.5),hex("3A3537"),M.Slate end
	for _,sx in ipairs({-1,1})do bp("TrimFoot",V(1.0,.9,.62),H(sx*4.3,8.2,-2.3),STONE,M.Slate,false)end
	for _,y in ipairs({-1.95,1.95})do bp("BoardGlow",V(7.2,.2,.04),H(0,10.7+y,-2.83),GLOW,M.Neon,false)end
	for _,sx in ipairs({-1,1})do bp("BoardGlow",V(.2,4.1,.04),H(sx*3.5,10.7,-2.83),GLOW,M.Neon,false)end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color,o.Material=GOLDGLOW,M.Neon end end
end

-- Theme "Toxic" = san 14 (docs/reference/plot_redesign/slot_courts/14_toxic.webp):
-- san xam xanh dam, vach + key xanh chanh; o nem khung toi co den xanh, long xanh oliu + bieu tuong phong xa;
-- tuong toi gan o den xanh chanh, 4 khoi goc xanh vat; mat truoc soc xien sang; cuoi san 2 bon phan ung kinh xanh + ong.
local function buildToxic(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local LIME,LIME_D,OLIVE,PADIN,DARK,DARK_L,GLASS=s.Accent,hex("7DB52E"),hex("4F7A2A"),hex("6E9E2E"),s.Support,hex("4A5362"),hex("8EF43A")
	local Y=.5
	local NEON=M.Neon
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function octo(name,x,y,z,w,h,dpt,c,color,mat)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color,mat)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color,mat)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,h,c*1.414),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color,mat)
		end end
	end
	local function pipe(name,a,c,r,color) -- ong tron thang tu a toi c
		local o=p(detail,name,V((c-a).Magnitude,r*2,r*2),CFrame.lookAt((a+c)/2,c)*A(0,math.pi/2,0),color,M.Metal)
		o.Shape,o.CanTouch=Enum.PartType.Cylinder,false
		return o
	end
	-- vach xanh chanh, key oliu
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	local KW,K1=7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),OLIVE);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.26,LIME)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.26,LIME)
	local RX,RZ,AZ=IX-.6,9.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.26,LIME)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.26,LIME)
	end
	-- o nem: khung toi vat goc + den xanh o goc/giua canh, long oliu sang, bieu tuong phong xa
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=DARK_L
	for _,x in ipairs({-3,3})do for _,z in ipairs({13.2,19.2})do
		b("PadChamfer",V(.8,.22,.8),L(x,.585,z)*A(0,math.pi/4,0),s.Floor,nil,false)
	end end
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=PADIN,V(4.7,.05,4.7) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		b("PadGlow",V(.9,.05,.28),L(u*2.05,.69,16.2+v*2.72),LIME,NEON,false)
		b("PadGlow",V(.28,.05,.9),L(u*2.72,.69,16.2+v*2.05),LIME,NEON,false)
	end end
	for _,u in ipairs({-1,1})do
		b("PadGlow",V(.28,.05,1.2),L(u*2.72,.69,16.2),LIME,NEON,false)
		b("PadGlow",V(1.2,.05,.28),L(0,.69,16.2+u*2.72),LIME,NEON,false)
	end
	-- bieu tuong phong xa: 3 canh hinh thang + cham giua (1 canh chi ve phia truoc)
	local cy=.72
	for k=0,2 do
		local a=math.pi+k*2*math.pi/3
		local cf=L(0,cy,16.2)*A(0,a,0)*A(-math.pi/2,0,0)
		local r0,r1=.5,1.45
		local rc=b("Trefoil",V(.5,r1-r0,.03),cf*CF(0,(r0+r1)/2,0),LIME,nil,false)
		tri(detail,"Trefoil",cf,-.5,(r0+r1)/2,.5,r1-r0,.03,"TR",LIME)
		tri(detail,"Trefoil",cf,.5,(r0+r1)/2,.5,r1-r0,.03,"TL",LIME)
	end
	cylY(detail,"TrefoilCore",.3,.03,L(0,cy,16.2),LIME).CanCollide=false
	-- tuong toi 2 ben + 5 o den xanh chanh vat qua mat tren/mat trong
	local SX,T,WZ0,WZ1=9.75,.85,-20.1,19.85
	local zc,len=(WZ0+WZ1)/2,WZ1-WZ0
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,1.0,len),L(sx*SX,Y+.5,zc),DARK)
		for _,z in ipairs({-15.6,-7.8,0,7.8,15.6})do
			b("LightFrame",V(T+.06,.72,2.4),L(sx*SX,Y+.66,z),LIME_D)
			b("LightCore",V(T+.1,.52,2.0),L(sx*SX,Y+.68,z),LIME,NEON,false)
		end
		for _,z in ipairs({20.85,-21.0})do
			octo("CornerBlock",sx*9.3,Y+.7,z,1.9,1.4,1.9,.42,LIME_D)
			b("CornerTop",V(1.3,.1,1.3),L(sx*9.3,Y+1.45,z),hex("98D24A"))
		end
	end
	-- mat truoc: tuong toi, 3 soc xien sang moi ben, bien so khung xanh (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.15,FT),L(0,Y+.575,FZ),DARK,nil,false)
	b("FrontCap",V(16.6,.1,FT+.04),L(0,Y+1.2,FZ),DARK_L,nil,false)
	local fcf=L(0,Y+.55,fo+.03)
	for _,sx in ipairs({-1,1})do for _,x in ipairs({2.75,4.55,6.35})do
		para(detail,"HazardGlow",fcf,sx*x-.7,sx*x+.7,.62,.5,.05,LIME,NEON)
	end end
	b("NumberFrame",V(2.6,1.5,.2),L(0,Y+.68,fo+.1),LIME_D,nil,false)
	local plate=b("Number",V(2.15,1.12,.08),L(0,Y+.68,fo+.22),hex("1F2630"),nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,LIME)
	-- cuoi san: ray xanh chanh thap, 2 bon phan ung (de toi + soc sang, bon kinh xanh, nap toi co cua so sang) + ong cong
	b("BackRail",V(16.6,.5,.6),L(0,Y+.25,-20.75),LIME_D)
	local BZ=-21.35
	for _,sx in ipairs({-1,1})do
		local x=sx*5.0
		b("TankBase",V(3.3,1.6,2.7),L(x,Y+.8,BZ),DARK)
		b("TankPanel",V(2.0,.85,.05),L(x,Y+.75,BZ+1.22),hex("2A313B"),nil,false)
		para(detail,"TankGlow",L(x,Y+.75,BZ+1.25),-.85,.85,.55,.3*sx,.04,LIME,NEON)
		for _,dx in ipairs({-.4,.4})do b("TankPanel",V(.12,.6,.06),L(x+dx,Y+.75,BZ+1.27)*A(0,0,.5*sx),hex("2A313B"),nil,false)end
		b("TankLink",V(1.2,1.3,1.6),L(sx*2.75,Y+.65,BZ),DARK_L)
		local ty=Y+1.6
		cylY(detail,"TankRing",1.32,.28,L(x,ty+.14,BZ),DARK,M.Metal)
		local glass=cylY(detail,"TankGlass",1.2,1.9,L(x,ty+.28+.95,BZ),GLASS,NEON);glass.Transparency=.15
		cylY(detail,"TankCollar",1.32,.55,L(x,ty+2.18+.275,BZ),DARK,M.Metal)
		for _,a in ipairs({0,.6,-.6,math.pi/2,-math.pi/2})do
			b("TankWindow",V(.34,.2,.06),L(x+math.sin(a)*1.33,ty+2.45,BZ+math.cos(a)*1.33)*A(0,a,0),LIME,NEON,false)
		end
		cylY(detail,"TankCap",1.15,.35,L(x,ty+2.73+.175,BZ),DARK_L,M.Metal)
		cylY(detail,"TankLid",.75,.15,L(x,ty+3.08+.075,BZ),DARK,M.Metal)
		-- ong cong ra ngoai roi xuong dat
		local py=ty+1.5
		local a,c=V(0,0,0),V(0,0,0)
		local pa,pc=P(x+sx*1.1,py,BZ),P(x+sx*2.55,py,BZ)
		pipe("Pipe",pa,pc,.28,DARK)
		local elbow=b("PipeElbow",V(.58,.58,.58),L(x+sx*2.55,py,BZ),DARK,M.Metal);elbow.Shape=Enum.PartType.Ball
		cylY(detail,"Pipe",.28,py-Y-.3,L(x+sx*2.55,(py+Y+.3)/2,BZ),DARK,M.Metal)
		cylY(detail,"PipeFoot",.42,.3,L(x+sx*2.55,Y+.15,BZ),DARK_L,M.Metal)
		for _,y in ipairs({Y+.8,Y+1.25})do cylY(detail,"PipeRing",.32,.12,L(x+sx*2.55,y,BZ),LIME,NEON).CanCollide=false end
		local ring=pipe("PipeRing",P(x+sx*1.8,py,BZ),P(x+sx*1.92,py,BZ),.32,LIME);ring.Material,ring.CanCollide=NEON,false
	end
end

local function toxicHoop(h,H,s)
	local hex=Color3.fromHex
	local LIME,LIME_D,DARK,DARK_L=s.Accent,hex("7DB52E"),s.Support,hex("4A5362")
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be: de toi, khoi xanh vat, dai toi, vanh xanh, cot toi
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.4,.45,2.8),DARK,H(0,.22,PZ) end
	bp("PedestalLime",V(2.9,1.5,2.3),H(0,.45+.75,PZ),LIME_D)
	for _,sx in ipairs({-1,1})do wedge(h,"PedestalBevel",V(2.3,.5,.4),H(sx*1.25,1.95+.25,PZ)*A(0,-sx*math.pi/2,0),LIME_D).CanCollide=true end
	bp("PedestalTop",V(2.1,.5,1.9),H(0,2.2,PZ),LIME_D)
	bp("PoleCollar",V(1.9,.45,1.8),H(0,2.67,PZ),DARK)
	bp("PoleBand",V(1.5,1.0,1.45),H(0,3.4,PZ),LIME_D)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.3,6.6,1.25),DARK,M.SmoothPlastic,H(0,5.0,PZ) end
	bp("PoleGlow",V(.12,3.0,.06),H(.4,6.2,PZ-.64),LIME,M.Neon,false)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color=DARK end
	-- bang toi vien neon xanh chanh, o ngam xanh sang
	local board=h:FindFirstChild("Backboard")
	if board then board.Color,board.Material,board.Transparency=hex("2B313A"),M.SmoothPlastic,0 end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(8.8,5.3,.48),hex("333A44") end
	for _,y in ipairs({-1.95,1.95})do bp("BoardGlow",V(7.3,.22,.04),H(0,10.7+y,-2.83),LIME,M.Neon,false)end
	for _,sx in ipairs({-1,1})do bp("BoardGlow",V(.22,4.1,.04),H(sx*3.55,10.7,-2.83),LIME,M.Neon,false)end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color,o.Material=LIME,M.Neon end end
end

-- tam giac bat ky trong mat phang XY cua cf (a,b,c = {x,y}), ghep tu 2 WedgePart vuong; Z cua cf = phap tuyen
local function tri3(parent,name,cf,a,b,c,t,color,mat)
	local Q={V(a[1],a[2],0),V(b[1],b[2],0),V(c[1],c[2],0)}
	local best,bi=-1,1
	for i=1,3 do local d=(Q[i%3+1]-Q[i]).Magnitude;if d>best then best,bi=d,i end end
	local A0,B0,C0=Q[bi],Q[bi%3+1],Q[(bi+1)%3+1]
	local base=(B0-A0).Unit
	local F=A0+base*((C0-A0):Dot(base))
	local hv=C0-F
	local hgt=hv.Magnitude
	local out={}
	if hgt<1e-3 then return out end
	local yd=hv.Unit
	for _,Bv in ipairs({A0,B0})do
		local dv=F-Bv
		local d=dv.Magnitude
		if d>1e-3 then
			local zd=dv.Unit
			out[#out+1]=wedge(parent,name,V(t,hgt,d),cf*CFrame.fromMatrix(F+yd*(hgt/2)-zd*(d/2),yd:Cross(zd),yd,zd),color,mat)
		end
	end
	return out
end
-- tia set: diem tren phai, mui nhon duoi trai; cao 2*sy, rong ~.9*sx (mat phang XY cua cf)
local BOLT={{-.25,1},{.5,1},{.15,.2},{.5,.2},{-.4,-1},{-.12,-.08},{-.5,-.08}}
local BOLT_TRI={{1,2,3},{1,3,7},{3,4,5},{3,5,6},{3,6,7}}
-- tia set nam ngang (mat truoc san 15): mui trai, mui phai, mui duoi; rong 2*sx, cao ~.9*sy
local HBOLT={pts={{-1,.29},{-.12,.14},{-.33,.45},{.2,.42},{1,-.2},{.07,-.02},{.31,-.44}},tris={{3,4,6},{3,6,2},{4,5,6},{1,2,7},{2,6,7}}}
local function bolt(parent,name,cf,sx,sy,t,color,mat,shape)
	local pts,tris=shape and shape.pts or BOLT,shape and shape.tris or BOLT_TRI
	for _,tr in ipairs(tris)do
		local q={}
		for k=1,3 do local pt=pts[tr[k]];q[k]={pt[1]*sx,pt[2]*sy}end
		tri3(parent,name,cf,q[1],q[2],q[3],t,color,mat)
	end
end
-- luc giac dep (2 dau nhon trai/phai) trong mat phang XY cua cf; tra ve phan chu nhat giua
local function hexPlate(parent,name,cf,w,h,pd,t,color,mat)
	local mid=p(parent,name,V(w-2*pd,h,t),cf,color,mat);mid.CanCollide,mid.CanTouch=false,false
	for _,sx in ipairs({-1,1})do
		tri3(parent,name,cf,{sx*w/2,0},{sx*(w/2-pd),h/2},{sx*(w/2-pd),-h/2},t,color,mat)
	end
	return mid
end

-- Theme "Storm" = san 15 (docs/reference/plot_redesign/slot_courts/15_storm.webp):
-- san cham tim xanh, key xanh sang vien trang co vach gach; tia set lon + vet nut xanh lo giua san;
-- o nem khung trang, long xanh co tia set, 4 goc xanh co den; tuong trang + cot xanh + dai den lo;
-- mat truoc xanh nap trang, bien so luc giac, tia set sang; cuoi san 2 tuong tia set tren be xanh, da xam o goc.
local function buildStorm(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local GLOW,WHITE,BLUE,BLUE_L,KEYC,BOLTC,ROCK=s.Accent,s.Paint,s.Support,hex("3F78E8"),hex("3F80EA"),hex("8FE6FF"),hex("8A909E")
	local Y=.5
	local NEON=M.Neon
	local atan2=math.atan2 or math.atan
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function octo(name,x,y,z,w,h,dpt,c,color,mat)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color,mat)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color,mat)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,h,c*1.414),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color,mat)
		end end
	end
	-- key xanh sang vien trang + vach gach, vong cung trang
	local IZ0,KW,K1=-20.6,7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),KEYC);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.26,WHITE)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.26,WHITE)
	for _,sx in ipairs({-1,1})do for _,z in ipairs({-18.2,-16.4,-14.6})do
		flat("KeyTick",P(sx*(KW/2+.1),Y+.025,z),P(sx*(KW/2+.75),Y+.025,z),.22,WHITE)
	end end
	local RX,RZ,AZ=7.9,8.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.26,WHITE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.26,WHITE)
	end
	-- tia set lon giua san + vet nut (ve tren mat san: x = X, y = -Z)
	local FP=L(0,Y+.025,0)*A(-math.pi/2,0,0)
	bolt(detail,"FloorBolt",FP*CF(.6,1.2,0)*A(0,0,-1.03),3.0,5.2,.03,BOLTC)
	local cracks={
		{{-8.4,3.6},{-6.3,1.9},{-4.6,2.5},{-2.7,.4}},{{-6.3,1.9},{-6.8,-.5}},{{-4.6,2.5},{-3.7,4.4}},{{-2.7,.4},{-1.7,-1.2}},
		{{8.4,-2.4},{6.9,-.3},{7.3,1.7},{5.7,4.1},{6.3,6.4}},{{6.9,-.3},{5.3,-1.1}},{{5.7,4.1},{4.1,4.5}},
		{{.9,10.4},{2.4,8.2},{3.7,7.5},{4.7,5.7}},{{3.7,7.5},{5.9,8.3}},
		{{-3.8,-3.8},{-2.4,-2.7},{-1.5,-3.9}},
	}
	for _,pts in ipairs(cracks)do
		for i=1,#pts-1 do
			local a,c=pts[i],pts[i+1]
			local dx,dz=c[1]-a[1],c[2]-a[2]
			local o=p(detail,"Crack",V(math.sqrt(dx*dx+dz*dz)+.12,.03,.2),L((a[1]+c[1])/2,Y+.024,(a[2]+c[2])/2)*A(0,-atan2(dz,dx),0),BOLTC)
			o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		end
	end
	-- o nem: khung trang, long xanh, tia set, 4 goc xanh co den lo
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=WHITE
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=KEYC,V(4.4,.05,4.4) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		local cx,cz=u*2.55,16.2+v*2.55
		b("PadCornerCap",V(1.3,.32,1.3),L(cx,.76,cz),BLUE)
		b("PadCornerCap",V(1.0,.32,1.0),L(cx,.76,cz)*A(0,math.pi/4,0),BLUE)
		b("PadGlow",V(.14,.05,1.1),L(u*1.95,.93,cz),GLOW,NEON,false)
		b("PadGlow",V(1.1,.05,.14),L(cx,.93,16.2+v*1.95),GLOW,NEON,false)
	end end
	bolt(detail,"PadBolt",L(0,.725,16.2)*A(-math.pi/2,0,0)*A(0,0,-.35),1.25,1.3,.03,BOLTC,NEON)
	-- tuong trang 2 ben, cot xanh, dai den lo o mat trong
	local SX,T,WZ0,WZ1=9.75,.85,-20.1,19.9
	local posts={-13.5,-4.5,4.5,13.5}
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,1.0,WZ1-WZ0),L(sx*SX,Y+.5,(WZ0+WZ1)/2),WHITE)
		for _,z in ipairs(posts)do
			b("WallPost",V(1.25,1.4,1.5),L(sx*SX,Y+.7,z),BLUE)
			b("WallPostCap",V(1.05,.1,1.3),L(sx*SX,Y+1.44,z),BLUE_L)
		end
		local edges={WZ0+.3,-13.5,-4.5,4.5,13.5,19.85}
		for i=1,#edges-1 do
			local z0,z1=edges[i]+(i>1 and .85 or 0),edges[i+1]-(i<#edges-1 and .85 or 1.1)
			b("WallGlow",V(.08,.34,z1-z0),L(sx*(SX-T/2-.03),Y+.45,(z0+z1)/2),GLOW,NEON,false)
		end
		octo("CornerBlock",sx*9.3,Y+.85,20.85,2.0,1.7,2.0,.42,BLUE)
		b("CornerTop",V(1.4,.1,1.4),L(sx*9.3,Y+1.74,20.85),BLUE_L)
	end
	-- mat truoc: than xanh, nap trang, tia set sang, bien so luc giac (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.1,FT),L(0,Y+.55,FZ),BLUE,nil,false)
	b("FrontCap",V(16.6,.3,FT+.04),L(0,Y+1.25,FZ),WHITE,nil,false)
	for _,sx in ipairs({-1,1})do
		-- 2 tia set doi xung guong qua bien so (ben phai lat ngang)
		bolt(detail,"FrontBolt",L(sx*4.75,Y+.55,fo+.02),-sx*1.5,1.05,.05,GLOW,NEON,HBOLT)
	end
	hexPlate(detail,"NumberFrame",L(0,Y+.72,fo+.08),3.4,1.55,.62,.18,WHITE)
	local plate=hexPlate(detail,"Number",L(0,Y+.72,fo+.2),2.9,1.12,.45,.08,BLUE)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,WHITE)
	-- cuoi san: ray xanh nap trang co den lo, 2 tuong tia set tren be xanh, da xam o 2 goc
	b("BackRail",V(16.6,.8,.8),L(0,Y+.4,-20.8),BLUE)
	b("BackRailCap",V(16.6,.12,.84),L(0,Y+.86,-20.8),WHITE)
	for _,x in ipairs({-7.0,-2.6,2.6,7.0})do b("RailGlow",V(2.0,.3,.05),L(x,Y+.42,-20.38),GLOW,NEON,false)end
	for _,sx in ipairs({-1,1})do
		local x=sx*4.7
		b("BoltBase",V(2.8,1.3,1.8),L(x,Y+.65,-21.55),BLUE)
		b("BoltBaseCap",V(2.5,.12,1.6),L(x,Y+1.36,-21.55),BLUE_L)
		b("BoltBaseGlow",V(1.9,.26,.05),L(x,Y+1.08,-20.63),GLOW,NEON,false)
		local bf=L(x,Y+1.3+2.45,-21.55)*A(0,0,-.12)
		bolt(detail,"BoltStatue",bf,2.15,2.6,.45,BLUE)
		bolt(detail,"BoltStatueGlow",bf*CF(.04,0,.25),1.72,2.18,.08,BOLTC,NEON)
		for _,r in ipairs({{8.4,.85,-21.2,2.3,1.7,1.9,.1,.35,.12},{6.9,.6,-21.75,1.7,1.2,1.4,-.15,.6,.1},{9.2,.7,-19.7,1.4,1.4,1.5,.2,-.3,-.12}})do
			b("Rock",V(r[4],r[5],r[6]),L(sx*r[1],Y+r[2],r[3])*A(r[7],sx*r[8],sx*r[9]),ROCK,M.Slate)
		end
	end
end

local function stormHoop(h,H,s)
	local hex=Color3.fromHex
	local GLOW,WHITE,BLUE=s.Accent,s.Paint,s.Support
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.4,.6,2.8),BLUE,H(0,.3,PZ) end
	bp("Pedestal",V(2.5,1.5,2.1),H(0,1.35,PZ),WHITE)
	bp("PedestalBand",V(2.6,.25,2.2),H(0,2.2,PZ),BLUE)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.4,6.4,1.3),WHITE,M.SmoothPlastic,H(0,5.5,PZ) end
	bp("PoleSlot",V(.6,5.4,.06),H(0,5.6,PZ-.67),BLUE,nil,false)
	for _,y in ipairs({3.9,5.6,7.3})do bp("PoleGlow",V(.32,1.3,.08),H(0,y,PZ-.7),GLOW,M.Neon,false)end
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color=WHITE end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(8.5,5.2,.48),BLUE end
end

-- hoa anh dao 5 canh dat phang trong mat phang XY cua cf (Z = phap tuyen): canh tron + khia dau canh + nhuy
local function sakuraFlower(parent,cf,r,t,petal,core,notch)
	local function disc(name,rad,c,color)
		local o=p(parent,name,V(t,rad*2,rad*2),c*A(0,math.pi/2,0),color);o.Shape=Enum.PartType.Cylinder
		o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
		return o
	end
	for k=0,4 do
		local a=math.pi/2+k*2*math.pi/5
		local c,sn=math.cos(a),math.sin(a)
		disc("Petal",r*.4,cf*CF(c*r*.56,sn*r*.56,0),petal)
		local o=p(parent,"Petal",V(r*.34,r*.5,t),cf*CF(c*r*.3,sn*r*.3,0)*A(0,0,a-math.pi/2),petal)
		o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
		if notch then
			local o=p(parent,"PetalNotch",V(r*.17,r*.17,t*1.2),cf*CF(c*r*.93,sn*r*.93,0)*A(0,0,a+math.pi/4),notch)
			o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
			local st=p(parent,"Stamen",V(r*.05,r*.4,t*1.3),cf*CF(c*r*.32,sn*r*.32,0)*A(0,0,a-math.pi/2),core)
			st.CanCollide,st.CanTouch,st.CastShadow=false,false,false
		end
	end
	disc("FlowerCore",r*.17,cf*CF(0,0,t*.15),core)
end

-- Theme "Sakura" = san 16 (docs/reference/plot_redesign/slot_courts/16_sakura.webp):
-- san go kem dao ghep van, key hong vien kem + vach gach, vong cung hong; o nem kem long hong + hoa anh dao;
-- tuong hong thap, goc kem vat; mat truoc hong 2 soc kem doi + bien so kem co hoa; cuoi san 2 chau cay anh dao.
local function buildSakura(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local ROSE,ROSE_D,CREAM,WOOD,SEAM=s.Accent,hex("B9566C"),s.Paint,s.Support,hex("E2BD99")
	local PINK,PINK_L,PINK_D,BARK,LEAF,LEAF_D=hex("F4A3BF"),hex("F9C6D7"),hex("E584A6"),hex("8A4A3A"),hex("6AAE45"),hex("4E8A35")
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function octo(name,x,y,z,w,h,dpt,c,color,mat)
		b(name,V(w,h,dpt-2*c),L(x,y,z),color,mat)
		b(name,V(w-2*c,h,dpt),L(x,y,z),color,mat)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			b(name,V(c*1.414,h,c*1.414),L(x+u*(w/2-c),y,z+v*(dpt/2-c))*A(0,math.pi/4,0),color,mat)
		end end
	end
	-- duong ghep van ngang + moi noi so le
	local row=0
	for z=-20.4,20.5,1.45 do
		row=row+1
		flat("PlankSeam",P(-9.3,Y+.006,z),P(9.3,Y+.006,z),.05,SEAM)
		for x=-8.6+(row%3)*2.1,9,6.3 do
			if x>-9.2 and x<9.2 then flat("PlankJoint",P(x,Y+.006,z),P(x,Y+.006,z+1.45),.05,SEAM)end
		end
	end
	-- key hong vien kem, vach gach ra ngoai, goc chu L ben trong; vong cung hong
	local IZ0,KW,K1=-20.6,7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),ROSE);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.4,CREAM)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.4,CREAM)
	for _,sx in ipairs({-1,1})do
		for _,z in ipairs({-18.4,-16.4,-14.4})do flat("KeyTick",P(sx*(KW/2+.15),Y+.025,z),P(sx*(KW/2+.95),Y+.025,z),.24,CREAM)end
		for _,zc in ipairs({{-20.1,1},{-12.95,-1}})do
			local x0=sx*(KW/2-.55)
			flat("KeyCorner",P(x0,Y+.027,zc[1]),P(x0-sx*.7,Y+.027,zc[1]),.18,CREAM)
			flat("KeyCorner",P(x0,Y+.027,zc[1]),P(x0,Y+.027,zc[1]+zc[2]*.7),.18,CREAM)
		end
	end
	local RX,RZ,AZ=7.9,8.4,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.4,ROSE)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.4,ROSE)
	end
	-- o nem: tam kem noi, long hong, 4 goc chu L kem, hoa anh dao kem giua
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=CREAM
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=ROSE,V(4.9,.05,4.9) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		local cx,cz=u*1.95,16.2+v*1.95
		b("PadBracket",V(.75,.03,.16),L(cx-u*.3,.735,cz),CREAM,nil,false)
		b("PadBracket",V(.16,.03,.75),L(cx,.735,cz-v*.3),CREAM,nil,false)
	end end
	sakuraFlower(detail,L(0,.735,16.2)*A(-math.pi/2,0,0),1.3,.03,CREAM,ROSE,ROSE)
	-- tuong hong thap 2 ben, goc truoc kem vat, goc sau kem thap
	local SX,T,WZ0,WZ1=9.8,.75,-20.3,19.9
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,.75,WZ1-WZ0),L(sx*SX,Y+.375,(WZ0+WZ1)/2),ROSE)
		b("SideWallBase",V(T+.06,.18,WZ1-WZ0),L(sx*SX,Y+.09,(WZ0+WZ1)/2),ROSE_D)
		octo("CornerBlock",sx*9.3,Y+.7,20.85,2.0,1.4,2.0,.45,CREAM)
		b("CornerTop",V(1.3,.08,1.3),L(sx*9.3,Y+1.43,20.85),hex("FFF6E8"))
		b("BackCorner",V(1.5,.55,1.5),L(sx*9.35,Y+.275,-20.9),CREAM)
	end
	-- mat truoc: than hong, 2 soc kem doi moi ben, bien so kem vat goc co hoa (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.1,FT),L(0,Y+.55,FZ),ROSE,nil,false)
	b("FrontBase",V(16.6,.2,FT+.06),L(0,Y+.1,FZ),ROSE_D,nil,false)
	for _,sx in ipairs({-1,1})do
		b("FrontStripe",V(4.3,.17,.06),L(sx*5.3,Y+.74,fo+.02),CREAM,nil,false)
		b("FrontStripe",V(3.5,.17,.06),L(sx*4.9,Y+.44,fo+.02),CREAM,nil,false)
	end
	local pw,ph,pc=3.5,1.3,.28
	local pcf=L(0,Y+.6,fo+.1)
	b("NumberPlate",V(pw,ph-2*pc,.2),pcf,CREAM,nil,false)
	local plate=b("Number",V(pw-2*pc,ph,.2),pcf,CREAM,nil,false)
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		tri3(detail,"NumberPlate",pcf,{u*(pw/2-pc),v*ph/2},{u*pw/2,v*(ph/2-pc)},{u*(pw/2-pc),v*(ph/2-pc)},.2,CREAM)
		sakuraFlower(detail,pcf*CF(u*1.25,0,.11),.38,.04,PINK_D,ROSE)
	end end
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,hex("8E3D4C"))
	-- cuoi san: go hong thap + 2 chau cay anh dao (de hong, chau kem, bui xanh, cay hoa hong tim nhieu mat)
	b("BackRail",V(16.6,.45,.6),L(0,Y+.225,-20.75),ROSE)
	for _,sx in ipairs({-1,1})do
		local x,z=sx*5.4,-21.2
		b("PlanterBase",V(3.9,.55,2.5),L(x,Y+.275,z),ROSE)
		b("Planter",V(3.5,.6,2.2),L(x,Y+.85,z),CREAM)
		b("PlanterSoil",V(3.1,.1,1.8),L(x,Y+1.12,z),hex("6B4636"),nil,false)
		for i,q in ipairs({{-1.1,-.4},{-.5,.45},{.6,-.5},{1.15,.35},{0,.1}})do
			b("Shrub",V(.75,.55,.75),L(x+q[1],Y+1.35,z+q[2])*A(0,.5*i,0),i%2==0 and LEAF or LEAF_D)
		end
		b("CherryTrunk",V(.42,1.8,.42),L(x,Y+2.0,z),BARK)
		for _,d in ipairs({-1,1})do
			b("CherryBranch",V(.28,1.3,.28),L(x+d*.45,Y+2.8,z)*A(0,0,-d*.7),BARK)
		end
		local puffs={{0,3.55,0,1.15},{-1.05,3.2,.15,.95},{1.05,3.25,-.1,.95},{-.55,3.95,-.35,.85},{.6,3.95,.3,.85},{0,3.3,.6,.8},{0,3.3,-.6,.8},{-1.5,2.85,-.2,.7},{1.5,2.9,.2,.7}}
		for i,q in ipairs(puffs)do
			local c=L(x+q[1]*sx,Y+q[2],z+q[3])
			local r=q[4]
			b("Blossom",V(r,r,r),c*A(.4*i,.7*i,.3),i%3==0 and PINK_L or PINK)
			b("Blossom",V(r*.9,r*.9,r*.9),c*A(.9+.2*i,.3,.8*i),i%2==0 and PINK or PINK_D)
		end
	end
end

local function sakuraHoop(h,H,s)
	local hex=Color3.fromHex
	local ROSE,CREAM,WOOD,BARK,PINK=s.Accent,s.Paint,s.Support,hex("8A4A3A"),hex("F0A0BC")
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be kem, dai hong, cot go do nau co ranh, 2 thanh chong cheo len bang
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.3,.5,2.7),CREAM,H(0,.25,PZ) end
	bp("PoleCollar",V(2.2,.45,1.9),H(0,.72,PZ),ROSE)
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.4,7.7,1.3),WOOD,M.SmoothPlastic,H(0,4.8,PZ) end
	bp("PoleSeam",V(.08,7.0,.04),H(.15,4.9,PZ-.66),hex("8E4638"),nil,false)
	for _,sx in ipairs({-1,1})do
		local a,c=H(sx*.4,6.4,PZ).Position,H(sx*2.9,8.75,-2.25).Position
		bp("Brace",V(.55,.55,(c-a).Magnitude+.3),CFrame.lookAt((a+c)/2,c),WOOD)
	end
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color=WOOD end
	-- bang kem vien hong, o ngam hong, canh hoa anh dao 2 goc tren
	local board=h:FindFirstChild("Backboard")
	if board then board.Color=hex("FAE8D2") end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(8.5,5.2,.45),ROSE end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=ROSE end end
	local face=H(0,10.7,-2.83)*A(0,math.pi,0) -- mat phang huong ve san: X sang phai (nhin tu san), Y len
	for _,sx in ipairs({-1,1})do
		local pts={{sx*3.55,1.35},{sx*2.75,.95},{sx*2.1,.7}}
		for i=1,#pts-1 do
			local a,c=pts[i],pts[i+1]
			local dx,dy=c[1]-a[1],c[2]-a[2]
			bp("BoardBranch",V(math.sqrt(dx*dx+dy*dy)+.1,.13,.04),face*CF((a[1]+c[1])/2,(a[2]+c[2])/2,0)*A(0,0,(math.atan2 or math.atan)(dy,dx)),BARK,nil,false)
		end
		bp("BoardBranch",V(.55,.1,.04),face*CF(sx*2.85,1.3,0)*A(0,0,sx*.9),BARK,nil,false)
		for _,f in ipairs({{3.35,1.7,.3},{2.4,1.55,.27},{2.05,.95,.24}})do
			sakuraFlower(h,face*CF(sx*f[1],f[2],.02),f[3]*2,.04,PINK,ROSE)
		end
		for _,pt in ipairs({{2.6,.2},{3.5,.45}})do
			local o=bp("BoardPetal",V(.04,.26,.18),face*CF(sx*pt[1],pt[2],.02)*A(0,math.pi/2,0)*A(.6,0,0),PINK,nil,false)
			o.Shape=Enum.PartType.Cylinder
		end
	end
end

-- duong gap khuc (hoa van xoan vuong...) trong mat phang XY cua cf; pts = {{x,y},...}
local function polyline(parent,name,cf,pts,w,t,color,mat)
	local atan2=math.atan2 or math.atan
	for i=1,#pts-1 do
		local a,c=pts[i],pts[i+1]
		local dx,dy=c[1]-a[1],c[2]-a[2]
		local o=p(parent,name,V(math.sqrt(dx*dx+dy*dy)+w,w,t),cf*CF((a[1]+c[1])/2,(a[2]+c[2])/2,0)*A(0,0,atan2(dy,dx)),color,mat)
		o.CanCollide,o.CanTouch,o.CastShadow=false,false,false
	end
end
local function scalePts(pts,sx,sy,ox,oy)
	local out={}
	for i,q in ipairs(pts)do out[i]={q[1]*sx+(ox or 0),q[2]*(sy or sx)+(oy or 0)}end
	return out
end
-- la (chuoi/duong xi) trong mat phang XY cua cf: goc o (0,0), mui o (0,len), rong nhat w tai 40%
-- droop: nua ngoai cua la cup xuong them goc nay (la chuoi cong)
local function leaf(parent,cf,len,w,color,rib,droop)
	local m=len*.4
	local cf2=cf*CF(0,m,0)*A(-(droop or 0),0,0)
	for _,sx in ipairs({-1,1})do
		tri3(parent,"Leaf",cf,{0,0},{sx*w/2,m},{0,m},.06,color)
		tri3(parent,"Leaf",cf2,{0,0},{sx*w/2,0},{0,len-m},.06,color)
	end
	if rib then
		local o=p(parent,"LeafRib",V(.07,m,.08),cf*CF(0,m/2,0),rib);o.CanCollide,o.CanTouch=false,false
		o=p(parent,"LeafRib",V(.07,(len-m)*.8,.08),cf2*CF(0,(len-m)*.4,0),rib);o.CanCollide,o.CanTouch=false,false
	end
end
local MEANDER={{-.5,.5},{.5,.5},{.5,-.5},{-.5,-.5},{-.5,.2},{.2,.2},{.2,-.2},{-.15,-.2}}

-- Theme "Jungle" = san 18 (docs/reference/plot_redesign/slot_courts/18_jungle.webp):
-- san xanh rung, vach kem; o nem khung kem, 4 khoi da co o ngoc sang, hoa van xoan ngoc giua;
-- tuong da tung vien phu reu, 4 goc da co hoa van ngoc; mat truoc hoa van ngoc + bien so da;
-- cuoi san tuong da do nat, 2 cot da co khe sang, cay chuoi + duong xi; cot da reu, bang khung da co day leo.
local function buildJungle(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local JADE,CREAM,STONE=s.Accent,s.Paint,s.Support
	local STONES={hex("9C9481"),hex("A8A08B"),hex("8E8774"),hex("A39A84")}
	local STONE_L,MOSS,MOSS_D,LEAF,LEAF_D,FOREST=hex("B3AA93"),hex("7FBF3B"),hex("5E9E2E"),hex("4FA83C"),hex("3C8A2E"),hex("245A33")
	local Y=.5
	local NEON=M.Neon
	local SL=M.Slate
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local k=0
	local function stone() k=k+1;return STONES[k%#STONES+1] end
	-- tuong da: chia vien dai ~len, khe nho giua cac vien; axis "z" (2 ben) hoac "x" (truoc/sau)
	local function stoneWall(name,axis,c0,c1,fixed,y0,h,T,solid)
		local n=math.max(1,math.floor((c1-c0)/2.3+.5))
		local seg=(c1-c0)/n
		for i=0,n-1 do
			local m=c0+seg*(i+.5)
			local hh=h*(1-.06*((i*7)%3))
			local cf=axis=="z" and L(fixed,y0+hh/2,m) or L(m,y0+hh/2,fixed)
			local size=axis=="z" and V(T,hh,seg-.08) or V(seg-.08,hh,T)
			b(name,size,cf,stone(),SL,solid)
		end
	end
	local function moss(x,y,z,w,d,drapeX,drapeZ)
		b("Moss",V(w,.1,d),L(x,y+.05,z),MOSS,M.Grass,false)
		b("Moss",V(w*.6,.12,d*.7),L(x+w*.15,y+.1,z-d*.1),MOSS_D,M.Grass,false)
		if drapeX then b("Moss",V(.1,.55,d*.8),L(drapeX,y-.25,z),MOSS,M.Grass,false)end
		if drapeZ then b("Moss",V(w*.8,.55,.1),L(x,y-.25,drapeZ),MOSS,M.Grass,false)end
	end
	-- vach kem: bien san, key (khong to), vong cung
	local IX,IZ0,IZ1=8.8,-20.6,20.25
	local KW,K1=7.2,-12.4
	for _,x in ipairs({-IX,IX})do flat("Paint",P(x,Y+.02,IZ0),P(x,Y+.02,IZ1),.3,CREAM)end
	flat("Paint",P(-IX,Y+.02,IZ0),P(IX,Y+.02,IZ0),.3,CREAM)
	flat("Paint",P(-IX,Y+.02,IZ1),P(IX,Y+.02,IZ1),.3,CREAM)
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.3,CREAM)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.3,CREAM)
	local RX,RZ,AZ=IX-.6,9.0,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.3,CREAM)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.3,CREAM)
	end
	-- o nem: khung kem, long xanh rung, 4 khoi da goc co o ngoc sang, hoa van xoan ngoc
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=hex("E6D6AA")
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=FOREST,V(4.6,.05,4.6) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		b("PadStone",V(1.2,.42,1.2),L(u*2.6,.82,16.2+v*2.6),STONE_L,SL)
		b("PadGem",V(.62,.05,.62),L(u*2.6,1.04,16.2+v*2.6),JADE,NEON,false)
	end end
	local padM={{.95,.45},{-.65,.45},{-.65,-.5},{.45,-.5},{.45,.05},{-.2,.05},{-.2,-.2}}
	polyline(detail,"PadGlyph",L(0,.735,16.2)*A(-math.pi/2,0,0),scalePts(padM,1.15),.22,.03,JADE,NEON)
	-- tuong da 2 ben + reu
	local SX,T=9.75,.9
	for _,sx in ipairs({-1,1})do
		stoneWall("SideWall","z",-20.1,19.85,sx*SX,Y,.95,T)
		for i,z in ipairs({-15.5,-6.5,3.5,12.0})do
			if (i+(sx>0 and 1 or 0))%2==0 then moss(sx*SX,Y+.95,z,T+.06,2.0,sx*(SX-T/2-.05),nil)
			else moss(sx*SX,Y+.95,z+1.2,T+.06,1.4,nil,nil)end
		end
		-- goc truoc: khoi da vuong co hoa van ngoc o mat truoc, mat ngoai, mat tren
		local cx,cz=sx*9.3,20.85
		b("CornerBlock",V(2.0,1.6,2.0),L(cx,Y+.8,cz),STONE_L,SL)
		polyline(detail,"CornerGlyph",L(cx,Y+.8,cz+1.01),scalePts(MEANDER,1.1),.13,.04,JADE,NEON)
		polyline(detail,"CornerGlyph",L(cx+sx*1.01,Y+.8,cz)*A(0,sx*math.pi/2,0),scalePts(MEANDER,1.1),.13,.04,JADE,NEON)
		polyline(detail,"CornerGlyph",L(cx,Y+1.61,cz)*A(-math.pi/2,0,0),scalePts(MEANDER,1.1),.13,.03,JADE,NEON)
		moss(cx+sx*.55,Y+1.6,cz-.6,.8,.7,nil,nil)
		-- o da nho co ngoc o goc cuoi san
		b("BackTile",V(1.1,.25,1.1),L(sx*8.35,Y+.125,-19.9),STONE_L,SL,false)
		b("BackTileGem",V(.55,.04,.55),L(sx*8.35,Y+.26,-19.9),JADE,NEON,false)
	end
	moss(-7.6,Y+.95,20.3,1.6,.6,nil,nil)
	-- mat truoc: tuong da, hoa van ngoc doi xung, bien so da (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	stoneWall("FrontWall","x",-8.3,-1.35,FZ,Y,1.05,FT,false)
	stoneWall("FrontWall","x",1.35,8.3,FZ,Y,1.05,FT,false)
	local frontM={{-7.1,.42},{-3.75,.42},{-3.75,.88},{-2.65,.88},{-2.65,.15},{-3.35,.15},{-3.35,.6},{-3.0,.6}}
	for _,sx in ipairs({-1,1})do
		polyline(detail,"FrontGlyph",L(0,Y,fo+.02),scalePts(frontM,-sx,1),.15,.05,JADE,NEON)
	end
	moss(6.4,Y+1.0,FZ,1.8,FT+.06,nil,fo+.04)
	local pw,ph,pc=2.6,1.5,.3
	local pcf=L(0,Y+.62,fo+.05)
	b("NumberStone",V(pw,ph-2*pc,FT+.12),pcf*CF(0,0,-FT/2),STONE_L,SL,false)
	b("NumberStone",V(pw-2*pc,ph,FT+.12),pcf*CF(0,0,-FT/2),STONE_L,SL,false)
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		tri3(detail,"NumberStone",pcf*CF(0,0,-FT/2),{u*(pw/2-pc),v*ph/2},{u*pw/2,v*(ph/2-pc)},{u*(pw/2-pc),v*(ph/2-pc)},FT+.12,STONE_L,SL)
	end end
	local plate=b("Number",V(1.9,1.0,.08),pcf*CF(0,0,.04),FOREST,nil,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,CREAM)
	-- cuoi san: tuong da do nat bac thang, 2 cot da co khe ngoc, cay chuoi + duong xi
	for _,sx in ipairs({-1,1})do
		local courses={{2.3,.8},{3.4,.8},{4.5,.8},{5.6,.8},{6.7,.8},{7.6,.8}}
		local tops={.8,1.25,1.0,1.5,1.2,1.9}
		for i,q in ipairs(courses)do
			local x=sx*q[1]
			b("RuinBlock",V(1.05,.8,.9),L(x,Y+.4,-21.3),stone(),SL)
			if tops[i]>.9 then b("RuinBlock",V(.95,tops[i]-.8,.85),L(x+sx*.05,Y+.8+(tops[i]-.8)/2,-21.35),stone(),SL)end
		end
		moss(sx*4.0,Y+1.25,-21.3,1.3,.7,nil,-20.85)
		local px=sx*8.7
		for j,y in ipairs({.4,1.2,2.0})do b("Pillar",V(1.5-.05*j,.78,1.5-.05*j),L(px,Y+y,-21.2),stone(),SL)end
		b("PillarCap",V(1.75,.4,1.75),L(px,Y+2.6,-21.2),STONE_L,SL)
		b("PillarSlot",V(.5,1.0,.06),L(px,Y+1.25,-20.43),JADE,NEON,false)
		b("PillarSlot",V(.06,1.0,.5),L(px-sx*.76,Y+1.25,-21.2),JADE,NEON,false)
		moss(px,Y+2.8,-21.2,1.2,1.0,nil,nil)
		-- cay chuoi sau tuong
		local bx,bz=sx*5.3,-22.3
		for _,d in ipairs({-.3,.3})do b("BananaStem",V(.3,2.2,.3),L(bx+d,Y+1.1,bz)*A(0,0,d*.4),LEAF_D,nil,false)end
		for i=0,6 do
			local yaw=i*2*math.pi/7+.3
			leaf(detail,L(bx,Y+2.1,bz)*A(0,yaw,0)*A(-.42+.15*(i%2),0,0),3.6,1.8,i%2==0 and LEAF or hex("5BB848"),LEAF_D,.55)
		end
		-- duong xi thap o goc
		for _,q in ipairs({{sx*9.9,-20.6},{sx*2.0,-22.1}})do
			for i=0,5 do leaf(detail,L(q[1],Y+.1,q[2])*A(0,i*math.pi/3,0)*A(-.8,0,0),1.5,.6,LEAF,nil,.6)end
		end
	end
end

local function jungleHoop(h,H,s)
	local hex=Color3.fromHex
	local JADE,STONE=s.Accent,s.Support
	local STONE_L,STONE_D,MOSS,MOSS_D,LEAF,VINE=hex("B3AA93"),hex("7E7766"),hex("7FBF3B"),hex("5E9E2E"),hex("4FA83C"),hex("3C7A2A")
	local PZ=-1.6
	local SL=M.Slate
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be: khoi da lon + bac da 2 ben, reu phu
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(3.8,1.3,3.0),STONE,SL,H(0,.65,PZ) end
	for _,sx in ipairs({-1,1})do
		bp("BaseStep",V(1.3,.8,1.8),H(sx*2.5,.4,PZ+.2),hex("A39A84"),SL)
		bp("BaseStep",V(1.0,.5,1.2),H(sx*2.4,1.05,PZ+.4),hex("8E8774"),SL)
	end
	bp("Moss",V(2.6,.12,1.2),H(-.3,1.36,PZ-.9),MOSS,M.Grass,false)
	bp("Moss",V(1.8,.6,.1),H(-.4,1.05,PZ-1.52),MOSS,M.Grass,false)
	-- cot da xep chong, hoa van xoan ngoc mat truoc, reu
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.9,7.2,1.7),STONE,SL,H(0,4.9,PZ) end
	for _,y in ipairs({2.9,4.7,6.5})do bp("PoleSeam",V(1.95,.07,1.75),H(0,y,PZ),STONE_D,SL,false)end
	local face=H(0,3.8,PZ-.87)*A(0,math.pi,0)
	polyline(h,"PoleGlyph",face,scalePts({{.35,.7},{-.3,.7},{-.3,-.6},{.3,-.6},{.3,0},{-.05,0},{-.05,-.3}},1.2),.16,.04,JADE,M.Neon)
	bp("Moss",V(.1,1.1,1.0),H(.96,5.6,PZ-.2),MOSS,M.Grass,false)
	bp("Moss",V(1.2,.1,.1),H(.2,6.6,PZ-.87),MOSS_D,M.Grass,false)
	bp("Moss",V(.9,.7,.1),H(.4,5.0,PZ-.87),MOSS,M.Grass,false)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color,arm.Material=STONE,SL end
	-- bang trang, o ngam xanh rung, khung da tung vien, reu + day leo la tim
	local board=h:FindFirstChild("Backboard")
	if board then board.Color=hex("F3F0E8") end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=hex("1E5B36") end end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color,trim.Material=V(9.6,6.1,.7),STONE,SL end
	local cols={hex("9C9481"),hex("A8A08B"),hex("8E8774"),hex("A39A84")}
	local n=0
	for _,y in ipairs({13.35,8.05})do for x=-4.05,4.06,1.62 do
		n=n+1;bp("FrameStone",V(1.55,.72,.4),H(x,y,-2.75),cols[n%4+1],SL)
	end end
	for _,sx in ipairs({-1,1})do for _,y in ipairs({9.4,10.7,12.0})do
		n=n+1;bp("FrameStone",V(.75,1.25,.4),H(sx*4.42,y,-2.75),cols[n%4+1],SL)
	end end
	for _,q in ipairs({{-3.4,2.0},{3.3,1.6}})do
		bp("Moss",V(q[2],.14,.9),H(q[1],13.75,-2.6),MOSS,M.Grass,false)
		bp("Moss",V(q[2]*.7,.5,.1),H(q[1],13.45,-2.98),MOSS,M.Grass,false)
	end
	bp("Moss",V(.12,1.2,.6),H(4.82,8.6,-2.7),MOSS,M.Grass,false)
	-- day leo la tim: goc tren (nhin tu san: ben trai) va canh ben phai
	local fcf=H(0,10.7,-3.0)*A(0,math.pi,0)
	local vines={{{-4.3,2.9},{-4.6,1.8},{-4.4,.6},{-4.65,-.4}},{{4.5,2.9},{4.75,1.9},{4.55,.9},{4.8,-.6}},{{-3.6,3.0},{-3.3,2.3}}}
	for _,v in ipairs(vines)do
		polyline(h,"Vine",fcf,v,.08,.06,VINE)
		for i=2,#v do
			local q=v[i]
			for _,d in ipairs({-1,1})do
				local lc=fcf*CF(q[1]+d*.38,q[2]+.05,.03)*A(0,0,d*.6)
				tri3(h,"VineLeaf",lc,{0,-.42},{.33,.12},{-.33,.12},.05,LEAF)
				tri3(h,"VineLeaf",lc,{.33,.12},{-.33,.12},{0,.36},.05,LEAF)
			end
		end
	end
end

-- ngoi sao 4 canh nhon trong mat phang XY cua cf
local function sparkle(parent,cf,r,t,color,mat)
	for _,q in ipairs({{0,1},{1,0},{0,-1},{-1,0}})do
		local tip={q[1]*r,q[2]*r}
		local s1={q[2]*r*.22,-q[1]*r*.22}
		local s2={-q[2]*r*.22,q[1]*r*.22}
		tri3(parent,"Sparkle",cf,tip,s1,s2,t,color,mat)
	end
	local c=p(parent,"Sparkle",V(r*.32,r*.32,t),cf*A(0,0,math.pi/4),color,mat);c.CanCollide,c.CanTouch=false,false
end
-- vanh phang (dai rong w, day t) nam trong mat XZ cua cf
local function flatRing(parent,name,cf,r,w,t,color,mat,n)
	n=n or 28
	for i=1,n do
		local a,b=(i-1)*2*math.pi/n,i*2*math.pi/n
		local pa,pb=(cf*CF(math.cos(a)*r,0,math.sin(a)*r)).Position,(cf*CF(math.cos(b)*r,0,math.sin(b)*r)).Position
		local up=(cf*CF(0,1,0)).Position-(cf*CF(0,0,0)).Position
		local mid=(pa+pb)/2
		local o=p(parent,name,V(w,t,(pb-pa).Magnitude+.04),CFrame.lookAt(mid,pb),color,mat)
		o.CFrame=CFrame.fromMatrix(mid,up:Cross((pb-pa).Unit).Unit*-1,up,((pb-pa).Unit)*-1)
		o.CanCollide,o.CanTouch=false,false
	end
end

-- Theme "Galaxy" = san 19 (docs/reference/plot_redesign/slot_courts/19_galaxy.webp):
-- san tim vu tru lam tam sao + sao 4 canh + dai thien ha; key tim nhat vien trang tim; o nem tim nhat goc L xanh lo;
-- tuong toi co mu tim nhat + dai neon xanh lo; mat truoc 2 thanh neon + bien so bat giac;
-- cuoi san thien thach toi, hanh tinh soc + vanh quy dao quanh cot thon, bang kinh tim.
local function buildGalaxy(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local CYAN,LAV,DARK=s.Accent,s.Paint,s.Support
	local LILAC,LILAC_L,PURP,KEYC,STAR,NEB,ROCK=hex("B48BF0"),hex("CDB0FA"),hex("5A32B0"),hex("8A66DA"),hex("F2E8FF"),hex("7A56D8"),hex("3C3552")
	local Y=.5
	local NEON=M.Neon
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- key tim nhat vien trang tim + vach gach; vong cung
	local IZ0,KW,K1=-20.6,7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),KEYC);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Paint",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.28,LAV)end
	flat("Paint",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.28,LAV)
	for _,sx in ipairs({-1,1})do for _,z in ipairs({-18.2,-16.4,-14.6})do
		flat("KeyTick",P(sx*(KW/2+.1),Y+.025,z),P(sx*(KW/2+.75),Y+.025,z),.22,LAV)
	end end
	local RX,RZ,AZ=8.0,8.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Arc",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.28,LAV)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Arc",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.28,LAV)
	end
	-- bau troi sao: cham sao nho rai deu (gia ngau nhien co dinh), 3 sao 4 canh, dai thien ha xoan
	for i=1,70 do
		local x=((i*37)%173)/173*17-8.5
		local z=((i*91)%311)/311*40-20
		if not (math.abs(x)<3.2 and z>12.8 and z<19.6) then
			local sz=(i%5==0) and .16 or .09
			b("Star",V(sz,.02,sz),L(x,Y+.012,z)*A(0,.7,0),i%3==0 and LILAC_L or STAR,NEON,false)
		end
	end
	local FP=L(0,Y+.024,0)*A(-math.pi/2,0,0)
	for _,q in ipairs({{-4.2,-2.6,.75},{-6.6,-12.0,.55},{5.6,-14.2,.6}})do sparkle(detail,FP*CF(q[1],q[2],0),q[3],.03,LILAC_L,NEON)end
	-- thien ha: loi sang + 2 canh xoan
	local gx,gz=3.6,4.6
	cylY(detail,"GalaxyGlow",1.1,.02,L(gx,Y+.012,gz),NEB).CanCollide=false
	cylY(detail,"GalaxyCore",.32,.025,L(gx,Y+.016,gz),LILAC_L,NEON).CanCollide=false
	for _,ph in ipairs({0,math.pi})do
		local pts={}
		for j=0,12 do
			local t=j/12
			local a=ph+t*3.2
			local r=.35+t*2.6
			pts[#pts+1]={gx+math.cos(a)*r*1.5,-(gz+math.sin(a)*r*.7)}
		end
		polyline(detail,"GalaxyArm",FP,pts,.32,.02,NEB)
	end
	-- o nem: tam tim nhat, long tim, goc L neon xanh lo
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=LILAC
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=PURP,V(4.8,.05,4.8) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		local cx,cz=u*1.75,16.2+v*1.75
		b("PadGlow",V(1.0,.05,.24),L(cx-u*.38,.74,cz),CYAN,NEON,false)
		b("PadGlow",V(.24,.05,1.0),L(cx,.74,cz-v*.38),CYAN,NEON,false)
	end end
	-- tuong toi 2 ben, cot co mu tim nhat, dai neon xanh lo tren mat tren
	local SX,T,WZ0,WZ1=9.75,.9,-20.1,19.9
	local posts={-12.0,-1.5,9.0}
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,1.0,WZ1-WZ0),L(sx*SX,Y+.5,(WZ0+WZ1)/2),DARK)
		b("SideWallBand",V(T+.04,.16,WZ1-WZ0),L(sx*SX,Y+.12,(WZ0+WZ1)/2),PURP)
		for _,z in ipairs(posts)do
			b("WallPost",V(1.15,1.25,1.4),L(sx*SX,Y+.62,z),DARK)
			b("WallPostCap",V(1.3,.3,1.55),L(sx*SX,Y+1.38,z),LILAC)
		end
		local edges={-20.6,-12.0,-1.5,9.0,20.85}
		for i=1,#edges-1 do
			local z0,z1=edges[i]+1.05,edges[i+1]-1.05
			b("WallGlow",V(.36,.08,z1-z0),L(sx*SX,Y+1.02,(z0+z1)/2),CYAN,NEON,false)
		end
		for _,z in ipairs({20.85,-20.6})do
			b("CornerBlock",V(1.9,1.35,1.9),L(sx*9.3,Y+.675,z),DARK)
			b("CornerCap",V(1.95,.35,1.95),L(sx*9.3,Y+1.5,z),LILAC)
			b("CornerCapTop",V(1.4,.06,1.4),L(sx*9.3,Y+1.7,z),LILAC_L)
		end
	end
	-- mat truoc: tuong toi, dai tim duoi, 2 thanh neon xanh lo, bien so bat giac (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.15,FT),L(0,Y+.575,FZ),DARK,nil,false)
	b("FrontBand",V(16.6,.16,FT+.04),L(0,Y+.12,FZ),PURP,nil,false)
	for _,sx in ipairs({-1,1})do
		b("FrontGlowFrame",V(4.4,.5,.06),L(sx*4.9,Y+.62,fo+.02),hex("1F1A33"),nil,false)
		b("FrontGlow",V(4.1,.3,.08),L(sx*4.9,Y+.62,fo+.04),CYAN,NEON,false)
	end
	local function octPlate(name,cf,w,h,c,t,color)
		b(name,V(w,h-2*c,t),cf,color,nil,false)
		local mid=b(name,V(w-2*c,h,t),cf,color,nil,false)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			tri3(detail,name,cf,{u*(w/2-c),v*h/2},{u*w/2,v*(h/2-c)},{u*(w/2-c),v*(h/2-c)},t,color)
		end end
		return mid
	end
	octPlate("NumberFrame",L(0,Y+.68,fo+.1),2.7,1.55,.36,.2,LILAC)
	local plate=octPlate("Number",L(0,Y+.68,fo+.22),2.2,1.12,.26,.08,hex("3A2470"))
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,hex("F4EEFF"))
	-- cuoi san: ray toi, thien thach, hanh tinh soc, vanh quy dao quanh cot
	b("BackRail",V(16.6,.55,.6),L(0,Y+.275,-20.75),DARK)
	for _,r in ipairs({{-7.2,.6,1.5,1.1,1.2},{-5.6,.5,1.1,.9,1.0},{-3.0,.55,1.4,1.0,1.1},{3.1,.5,1.2,.9,1.0},{5.0,.6,1.5,1.1,1.2},{6.8,.5,1.1,.85,.9}})do
		b("Asteroid",V(r[3],r[4],r[5]),L(r[1],Y+r[2],-21.4)*A(.25*r[1],.4*r[1],.15),ROCK)
		b("Asteroid",V(r[3]*.7,r[4]*.8,r[5]*.7),L(r[1]+.35,Y+r[2]+.25,-21.6)*A(.6,.3*r[1],.4),hex("4A4263"))
	end
	local pc=L(2.9,3.2,-23.4)
	local planet=b("Planet",V(3.4,3.4,3.4),pc,hex("6B3FC0"));planet.Shape=Enum.PartType.Ball
	for _,dy in ipairs({-.9,-.3,.35,.95})do
		local rr=math.sqrt(1.7*1.7-dy*dy)+.03
		cylY(detail,"PlanetBand",rr,.16,pc*CF(0,dy,0),hex("8457D6"),nil).CanCollide=false
	end
	local oc=L(0,3.6,-22.7)*A(.12,0,-.06)
	flatRing(detail,"OrbitRing",oc,4.6,.4,.16,hex("B892F2"),nil,32)
	for _,a in ipairs({math.pi*.95,.12})do
		local m=b("OrbitMoon",V(.55,.55,.55),oc*CF(math.cos(a)*4.6,.1,math.sin(a)*4.6),CYAN,NEON,false);m.Shape=Enum.PartType.Ball
	end
end

local function galaxyHoop(h,H,s)
	local hex=Color3.fromHex
	local CYAN,DARK=s.Accent,s.Support
	local LILAC,PURP=hex("B48BF0"),hex("7A3FD0")
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be: khoi toi, dai tim nhat, khoi toi, cot thon co dai neon xanh lo
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.CFrame=V(3.5,.85,3.0),DARK,H(0,.425,PZ) end
	bp("BaseBand",V(3.6,.35,3.1),H(0,1.02,PZ),LILAC)
	bp("BaseUpper",V(3.0,.75,2.6),H(0,1.57,PZ),DARK)
	for _,q in ipairs({{2.0,1.4,2.45},{1.7,1.4,3.85}})do bp("PoleTaper",V(q[1],q[2],q[1]*.9),H(0,q[3],PZ),DARK)end
	for _,sx in ipairs({-1,1})do
		wedge(h,"PoleTaper",V(1.5,2.6,.32),H(sx*1.0,3.0,PZ)*A(0,-sx*math.pi/2,0),DARK).CanCollide=true
	end
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.35,6.0,1.25),DARK,M.SmoothPlastic,H(0,5.6,PZ) end
	bp("PoleGlow",V(.26,5.2,.06),H(0,5.2,PZ-.9),CYAN,M.Neon,false)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color=DARK end
	-- bang kinh tim, vien tim dam, vien trong tim nhat, vet sang kinh
	local board=h:FindFirstChild("Backboard")
	if board then board.Color,board.Material,board.Transparency=hex("C9C0F2"),M.Glass,.2 end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(8.6,5.3,.45),PURP end
	for _,y in ipairs({-2.05,2.05})do bp("BoardInner",V(7.4,.14,.04),H(0,10.7+y,-2.83),hex("D9C2FF"),nil,false)end
	for _,sx in ipairs({-1,1})do bp("BoardInner",V(.14,4.2,.04),H(sx*3.63,10.7,-2.83),hex("D9C2FF"),nil,false)end
	for _,q in ipairs({{-2.2,11.6},{2.6,10.4}})do bp("GlassStreak",V(.12,2.2,.03),H(q[1],q[2],-2.84)*A(0,0,.6),hex("F4F0FF"),nil,false).Transparency=.3 end
	for _,o in ipairs(h:GetChildren())do if o.Name=="Target" then o.Color=hex("EFE6FF") end end
end

-- canh nguyet que trong mat phang XY cua cf: than cong tu (0,0) ra huong dir (+1/-1) va len; la doi xung 2 ben than
local function laurelBranch(parent,cf,dir,len,sc,color)
	local atan2=math.atan2 or math.atan
	local pts={}
	for j=0,6 do
		local t=j/6
		pts[#pts+1]={dir*len*t,sc*.55*math.sin(t*math.pi*.8)}
	end
	polyline(parent,"LaurelStem",cf,pts,.09*sc,.05,color)
	for j=1,6 do
		local a,c=pts[j],pts[j+1]
		local dx,dy=c[1]-a[1],c[2]-a[2]
		local m=math.sqrt(dx*dx+dy*dy)
		dx,dy=dx/m,dy/m
		for _,side in ipairs({1,-1})do
			local ux,uy=dx*.75-dy*side*.66*dir,dy*.75+dx*side*.66*dir
			if j<6 or side==1 then
				leaf(parent,cf*CF(c[1],c[2],0)*A(0,0,atan2(-ux,uy)),.62*sc,.28*sc,color)
			end
		end
	end
	leaf(parent,cf*CF(pts[7][1],pts[7][2],0)*A(0,0,atan2(-dir,.35)),.6*sc,.27*sc,color)
end
-- vong nguyet que (2 canh cong doi xung, mo o tren) trong mat phang XY cua cf
local function laurelWreath(parent,cf,r,color)
	local atan2=math.atan2 or math.atan
	for _,sx in ipairs({-1,1})do
		local prev
		for j=0,6 do
			local a=-math.pi/2+sx*(j/6)*math.pi*.8
			local x,y=math.cos(a)*r*(sx>0 and 1 or 1),math.sin(a)*r
			x=sx>0 and math.abs(x) or -math.abs(x)
			if j>0 then
				local dx,dy=x-prev[1],y-prev[2]
				leaf(parent,cf*CF(x,y,0)*A(0,0,atan2(-(dx*.6-sx*.5),dy*.6+.5)),.38*r,.2*r,color)
				leaf(parent,cf*CF(x,y,0)*A(0,0,atan2(-(dx*.6+sx*.6),dy*.6)),.34*r,.18*r,color)
			end
			prev={x,y}
		end
	end
end

-- Theme "Divine" = san 20 (docs/reference/plot_redesign/slot_courts/20_divine.webp):
-- san da cam thach kem chia o, vach vang phat sang; o nem khung vang co kep goc, vien vang sang;
-- tuong trang de vang + dai sang, 4 tru trang mu vang co ngoc sang; mat truoc canh nguyet que + bien so vang;
-- cuoi san be trang + khien cup vang, 2 canh thien than, 2 co nguyet que; cot trang, bang vien vang, hao quang.
local function buildDivine(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local GOLD,WHITE=s.Accent,s.Paint
	local GOLD_D,GLOW,MARBLE,GRID,KEYC,CREAM=hex("C9901F"),hex("FFD45A"),hex("F7F0E4"),hex("E0C6AF"),hex("E9CB92"),hex("FFF8EA")
	local Y=.5
	local NEON=M.Neon
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	-- duong ron o da cam thach
	for x=-6.5,6.6,2.6 do flat("TileSeam",P(x,Y+.006,-20.6),P(x,Y+.006,20.4),.05,GRID)end
	for z=-18.2,20.4,2.6 do flat("TileSeam",P(-9.3,Y+.006,z),P(9.3,Y+.006,z),.05,GRID)end
	-- key vang nhat, vien vang sang, vach dut ngang; vong cung vang sang
	local IZ0,KW,K1=-20.6,7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),KEYC);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("GlowLine",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.24,GLOW,NEON)end
	flat("GlowLine",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.24,GLOW,NEON)
	for x=-2.9,3.0,1.2 do flat("GlowDash",P(x-.35,Y+.026,-16.2),P(x+.35,Y+.026,-16.2),.16,GLOW,NEON)end
	local RX,RZ,AZ=7.9,8.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("GlowLine",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.24,GLOW,NEON)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("GlowLine",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.24,GLOW,NEON)
	end
	-- o nem: khung vang, kep goc vang noi, long cam thach, vien vuong vang sang
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=GOLD
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=s.Floor,V(4.9,.05,4.9) end
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		b("PadClip",V(1.5,.32,.55),L(u*2.55,.78,16.2+v*2.85),GOLD_D)
		b("PadClip",V(.55,.32,1.5),L(u*2.85,.78,16.2+v*2.55),GOLD_D)
		b("PadClipTop",V(1.3,.05,.4),L(u*2.55,.96,16.2+v*2.85),GOLD)
	end end
	for _,q in ipairs({{-1.9,-1.9,1.9,-1.9},{1.9,-1.9,1.9,1.9},{1.9,1.9,-1.9,1.9},{-1.9,1.9,-1.9,-1.9}})do
		flat("PadGlow",P(q[1],.74,16.2+q[2]),P(q[3],.74,16.2+q[4]),.2,GLOW,NEON)
	end
	-- tru goc: de vang, than trang, mu vang, ngoc vang sang bac thang
	local function pillar(x,z,h)
		b("PillarBase",V(2.15,.35,2.15),L(x,Y+.175,z),GOLD_D)
		b("Pillar",V(1.85,h,1.85),L(x,Y+.35+h/2,z),MARBLE,M.Marble)
		b("PillarCap",V(2.15,.32,2.15),L(x,Y+.35+h+.16,z),GOLD)
		b("PillarCap",V(1.75,.14,1.75),L(x,Y+.35+h+.39,z),GOLD_D)
		local top=Y+.35+h+.46
		for i,q in ipairs({{1.0,.3},{.68,.24},{.36,.2}})do
			local yy=top
			for j=1,i-1 do yy=yy+({.3,.24,.2})[j] end
			b("PillarGem",V(q[1],q[2],q[1]),L(x,yy+q[2]/2,z),GLOW,NEON,false)
		end
	end
	-- tuong trang 2 ben: de vang, dai vang sang mat trong, 1 kep vang giua
	local SX,T,WZ0,WZ1=9.75,.85,-20.1,19.9
	for _,sx in ipairs({-1,1})do
		b("SideWall",V(T,1.0,WZ1-WZ0),L(sx*SX,Y+.5,(WZ0+WZ1)/2),MARBLE,M.Marble)
		b("SideWallBase",V(T+.12,.28,WZ1-WZ0),L(sx*SX,Y+.14,(WZ0+WZ1)/2),GOLD_D)
		b("SideWallGlow",V(.06,.16,WZ1-WZ0-1),L(sx*(SX-T/2-.03),Y+.36,(WZ0+WZ1)/2),GLOW,NEON,false)
		b("SideWallTrim",V(.12,.1,WZ1-WZ0),L(sx*(SX-T/2+.02),Y+1.0,(WZ0+WZ1)/2),GOLD,nil,false)
		b("WallClip",V(1.1,1.25,1.0),L(sx*SX,Y+.62,-5.0),GOLD)
		b("WallClip",V(1.2,.18,1.1),L(sx*SX,Y+1.3,-5.0),GOLD_D)
		pillar(sx*9.3,20.85,1.35)
		pillar(sx*9.3,-20.7,1.0)
	end
	-- mat truoc: tuong trang de vang, tam vang xien 2 dau, canh nguyet que, bien so vang (khong va cham: loi vao)
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.2,FT),L(0,Y+.6,FZ),MARBLE,M.Marble,false)
	b("FrontBase",V(16.6,.3,FT+.1),L(0,Y+.15,FZ),GOLD_D,nil,false)
	b("FrontTrim",V(16.6,.1,FT+.04),L(0,Y+1.2,FZ),GOLD,nil,false)
	local fcf=L(0,Y,fo+.02)
	for _,sx in ipairs({-1,1})do
		tri3(detail,"FrontGoldPanel",fcf,{sx*8.2,.32},{sx*6.7,.32},{sx*8.2,1.1},.05,GOLD)
		laurelBranch(detail,fcf*CF(sx*1.55,.38,.02),sx,2.9,1.0,GOLD)
	end
	local function octPlate(name,cf,w,h,c,t,color)
		b(name,V(w,h-2*c,t),cf,color,nil,false)
		local mid=b(name,V(w-2*c,h,t),cf,color,nil,false)
		for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
			tri3(detail,name,cf,{u*(w/2-c),v*h/2},{u*w/2,v*(h/2-c)},{u*(w/2-c),v*(h/2-c)},t,color)
		end end
		return mid
	end
	octPlate("NumberFrame",L(0,Y+.7,fo+.1),2.6,1.45,.32,.2,GOLD_D)
	local plate=octPlate("Number",L(0,Y+.7,fo+.22),2.2,1.08,.24,.08,GOLD)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,hex("FFFDF6"))
	-- cuoi san: tuong trang thap + dai sang, bac trang canh be rao, canh thien than, co nguyet que
	b("BackRail",V(16.6,.6,.7),L(0,Y+.3,-20.8),MARBLE,M.Marble)
	b("BackRailGlow",V(16.0,.1,.05),L(0,Y+.3,-20.43),GLOW,NEON,false)
	for _,sx in ipairs({-1,1})do
		b("BackStep",V(1.4,1.1,1.4),L(sx*2.6,Y+.55,-21.6),MARBLE,M.Marble)
		b("BackStep",V(1.1,1.7,1.1),L(sx*2.35,Y+.85,-22.3),MARBLE,M.Marble)
		-- canh: be vang, cung vang cong len/ra ngoai, long vu trang xep 2 lop moc tu cung ra ngoai, anh sang duoi
		local atan2=math.atan2 or math.atan
		local rz=-21.7
		b("WingRoot",V(2.6,.6,1.4),L(sx*4.4,Y+.3,rz),GOLD_D)
		b("WingGlow",V(2.2,.14,.05),L(sx*4.4,Y+.5,rz+.72),GLOW,NEON,false)
		local arm={}
		for j=0,5 do
			local t=j/5
			arm[#arm+1]={sx*(3.3+1.3*(1-math.cos(t*1.3))),Y+.7+2.5*math.sin(t*1.25)}
		end
		for j=5,1,-1 do
			local q=arm[j+1]
			local e=math.rad(10+j*9)
			local dx,dy=sx*math.cos(e),math.sin(e)
			local len=2.7+j*.3
			-- long vu: than chu nhat + mui vat nhon (2 lop: lop sau dai trang, lop truoc ngan kem)
			for _,f in ipairs({{len,.7,.3,-.15,MARBLE},{len*.6,.62,.26,.2,CREAM}})do
				local fl,fw=f[1],f[2]
				local fcf=L(q[1],q[2],rz+f[4])*A(0,0,atan2(-dx,dy))
				local o=p(detail,"Feather",V(fw,fl*.78,f[3]),fcf*CF(0,fl*.39,0),f[5],M.Marble);o.CanTouch=false
				tri3(detail,"FeatherTip",fcf,{-fw/2,fl*.78},{fw/2,fl*.78},{fw/2*sx,fl},f[3],f[5],M.Marble)
			end
		end
		for j=1,#arm-1 do
			local a,c=arm[j],arm[j+1]
			local m=P((a[1]+c[1])/2,(a[2]+c[2])/2,rz+.42)
			local o=p(detail,"WingArc",V(.5,.42,(P(c[1],c[2],0)-P(a[1],a[2],0)).Magnitude+.2),CFrame.lookAt(m,P(c[1],c[2],rz+.42)),GOLD)
			o.CanCollide,o.CanTouch=false,false
		end
		-- co: cot vang, xa ngang co qua cau, la co trang vien vang + vong nguyet que
		local bx,bz=sx*5.7,-22.7
		cylY(detail,"BannerPole",.11,8.0,L(bx+sx*1.0,Y+4.0,bz),GOLD,M.Metal)
		b("BannerBar",V(2.3,.16,.16),L(bx,Y+7.9,bz),GOLD,M.Metal)
		for _,ex in ipairs({-1.2,1.2})do
			local f=b("BannerFinial",V(.3,.3,.3),L(bx+ex,Y+7.9,bz),GOLD,M.Metal);f.Shape=Enum.PartType.Ball
		end
		local f=b("BannerFinial",V(.34,.34,.34),L(bx+sx*1.0,Y+8.1,bz),GOLD,M.Metal);f.Shape=Enum.PartType.Ball
		b("Banner",V(2.0,3.4,.12),L(bx,Y+6.1,bz),MARBLE,nil,false)
		for _,q in ipairs({{0,1.62,2.0,.16},{0,-1.62,2.0,.16},{-.92,0,.16,3.4},{.92,0,.16,3.4}})do
			b("BannerTrim",V(q[3],q[4],.06),L(bx+q[1],Y+6.1+q[2],bz+.07),GOLD,nil,false)
		end
		laurelWreath(detail,L(bx,Y+6.3,bz+.1),.55,GOLD)
	end
end

local function divineHoop(h,H,s)
	local hex=Color3.fromHex
	local GOLD,MARBLE=s.Accent,hex("F7F0E4")
	local GOLD_D,GLOW,CREAM=hex("C9901F"),hex("FFD45A"),hex("FFF8EA")
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be bac thang trang, dai vang, khoi be, khien vang co cup + nguyet que
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(3.8,.8,3.2),MARBLE,M.Marble,H(0,.4,PZ) end
	bp("BaseStep",V(3.2,.7,2.7),H(0,1.15,PZ),MARBLE,M.Marble)
	bp("BaseTrim",V(3.3,.14,2.8),H(0,1.55,PZ),GOLD)
	bp("Pedestal",V(2.5,3.2,2.1),H(0,3.2,PZ),MARBLE,M.Marble)
	local face=H(0,3.4,PZ-1.07)*A(0,math.pi,0)
	-- khien: than chu nhat + mui nhon duoi
	local function shield(w,hh,tip,t,color,z)
		local o=p(h,"Shield",V(w,hh,t),face*CF(0,0,z),color);o.CanCollide,o.CanTouch=false,false
		tri3(h,"Shield",face*CF(0,0,z),{-w/2,-hh/2},{w/2,-hh/2},{0,-hh/2-tip},t,color)
	end
	shield(1.9,1.9,.7,.08,GOLD,0)
	shield(1.6,1.65,.55,.06,CREAM,.05)
	-- cup: mieng cup thang + than thon + 2 quai + chan de
	-- cup vang: mieng cup thon xuong, cuong, chan de 2 tang, 2 quai; canh nguyet que nho duoi chan
	local cup=face*CF(0,.2,.1)
	local o=p(h,"Trophy",V(1.0,.5,.06),cup*CF(0,.55,0),GOLD);o.CanCollide,o.CanTouch=false,false
	tri3(h,"Trophy",cup,{-.5,.31},{.5,.31},{0,-.25},.06,GOLD)
	o=p(h,"Trophy",V(.16,.4,.06),cup*CF(0,-.3,0),GOLD);o.CanCollide,o.CanTouch=false,false
	o=p(h,"Trophy",V(.5,.12,.06),cup*CF(0,-.52,0),GOLD);o.CanCollide,o.CanTouch=false,false
	o=p(h,"Trophy",V(.7,.14,.06),cup*CF(0,-.65,0),GOLD);o.CanCollide,o.CanTouch=false,false
	for _,sx in ipairs({-1,1})do
		o=p(h,"Trophy",V(.12,.42,.06),cup*CF(sx*.66,.5,0),GOLD);o.CanCollide,o.CanTouch=false,false
		o=p(h,"Trophy",V(.2,.12,.06),cup*CF(sx*.58,.31,0),GOLD);o.CanCollide,o.CanTouch=false,false
		o=p(h,"Trophy",V(.2,.12,.06),cup*CF(sx*.58,.7,0),GOLD);o.CanCollide,o.CanTouch=false,false
		laurelBranch(h,cup*CF(sx*.15,-.82,0),sx,.55,.35,GOLD)
	end
	-- cot trang, vien vang, bang trang, nap tren + hao quang vang sang
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.6,4.0,1.5),MARBLE,M.Marble,H(0,6.8,PZ) end
	bp("PoleTrim",V(1.75,.14,1.65),H(0,4.85,PZ),GOLD)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color=MARBLE end
	local board=h:FindFirstChild("Backboard")
	if board then board.Color=hex("FBF6EC") end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color=V(8.6,5.3,.5),GOLD end
	for _,t in ipairs(h:GetChildren())do if t.Name=="Target" then t.Color=GOLD end end
	bp("TopCap",V(1.6,1.3,1.3),H(0,13.95,-2.3),MARBLE,M.Marble)
	bp("TopCapSlot",V(.5,.35,.05),H(0,14.05,-2.97),hex("D8CBB4"),nil,false)
	flatRing(h,"Halo",H(0,14.55,-2.3)*A(0,0,0),2.7,.42,.18,GLOW,M.Neon,30)
end

-- Theme "Desert" = san 17 (khong co anh mau, tu thiet ke): den co sa mac.
-- san da sa thach xep gach so le, key ngoc lam vien kem, mat troi vang giua san; o nem kem, long ngoc, thoi vang;
-- tuong khoi sa thach co dai ngoc + chot vang, 4 goc kim tu thap bac thang dinh vang;
-- mat truoc hoa van bac thang ngoc, bien so hinh cartouche vang; cuoi san 2 cot Ai Cap dau loe, tuong den, xuong rong trong chau dat.
local function buildDesert(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local TURQ,CREAM=s.Accent,s.Paint
	local TURQ_D,GOLD,GOLD_D=hex("1F7F76"),hex("E8B23A"),hex("C48E25")
	local SAND_L,SAND,SAND_D,SEAM=hex("E8C690"),hex("D4A66E"),hex("B88A55"),hex("BC8D5B")
	local CACTUS,CACTUS_D,POT,POT_D=hex("5E9E48"),hex("4A7F38"),hex("C0673D"),hex("9C4F2C")
	local STONE=M.Sandstone
	local Y=.5
	local function b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false end
		return o
	end
	local function flat(name,a,c,w,color,mat)
		local o=p(detail,name,V(w,.03,(c-a).Magnitude+w*.5),CFrame.lookAt((a+c)/2,c),color,mat)
		o.CanCollide,o.CanTouch,o.CanQuery,o.CastShadow=false,false,false,false
		return o
	end
	local function disc(name,r,cf,color,mat) -- dia tron dung mat ve +Z cua cf
		local o=p(detail,name,V(.06,r*2,r*2),cf*A(0,math.pi/2,0),color,mat);o.Shape=Enum.PartType.Cylinder
		o.CanCollide,o.CanTouch=false,false
		return o
	end
	-- mach da sa thach: hang ngang moi 2.6, mach doc so le
	local row=0
	for z=-19.5,20.4,2.6 do
		flat("TileSeam",P(-9.3,Y+.006,z),P(9.3,Y+.006,z),.06,SEAM)
		local off=(row%2==0) and 0 or 1.7
		for x=-8.5+off,9.2,3.4 do
			if x>-9.2 then flat("TileSeam",P(x,Y+.006,z),P(x,Y+.006,math.min(z+2.6,20.4)),.06,SEAM)end
		end
		row=row+1
	end
	-- key ngoc lam vien kem, vach ngang; vong cung kem
	local IZ0,KW,K1=-20.6,7.2,-12.4
	local key=p(detail,"Key",V(KW,.02,K1-IZ0),L(0,Y+.015,(IZ0+K1)/2),TURQ);key.CanCollide=false
	for _,x in ipairs({-KW/2,KW/2})do flat("Line",P(x,Y+.025,IZ0),P(x,Y+.025,K1),.26,CREAM)end
	flat("Line",P(-KW/2,Y+.025,K1),P(KW/2,Y+.025,K1),.26,CREAM)
	for _,z in ipairs({-18.6,-16.6,-14.6})do flat("KeyBand",P(-KW/2+.4,Y+.024,z),P(KW/2-.4,Y+.024,z),.12,TURQ_D)end
	-- tam giac vang nho (kim tu thap) giua key
	local kf=L(0,Y+.03,-15.6)*A(-math.pi/2,0,0)
	tri3(detail,"KeyPyramid",kf,{-1.3,-.9},{1.3,-.9},{0,.9},.03,GOLD)
	tri3(detail,"KeyPyramid",kf*CF(0,0,.012),{-.7,-.55},{.7,-.55},{0,.4},.03,GOLD_D)
	local RX,RZ,AZ=7.9,8.6,-13.6
	for _,x in ipairs({-RX,RX})do flat("Line",P(x,Y+.02,IZ0),P(x,Y+.02,AZ),.26,CREAM)end
	for i=0,23 do
		local a0,a1=i*math.pi/24,(i+1)*math.pi/24
		flat("Line",P(math.cos(a0)*RX,Y+.02,AZ+math.sin(a0)*RZ),P(math.cos(a1)*RX,Y+.02,AZ+math.sin(a1)*RZ),.26,CREAM)
	end
	-- mat troi giua san: nen ngoc, dia vang, tam kem, vanh vang, 16 tia vang/ngoc xen ke
	local SZ=3
	cylY(detail,"SunBase",1.85,.03,L(0,Y+.012,SZ),TURQ).CanCollide=false
	cylY(detail,"Sun",1.4,.04,L(0,Y+.02,SZ),GOLD).CanCollide=false
	cylY(detail,"SunCore",.6,.05,L(0,Y+.025,SZ),CREAM).CanCollide=false
	flatRing(detail,"SunRing",L(0,Y+.02,SZ),2.2,.2,.03,GOLD,nil,28)
	local sf=L(0,Y+.02,SZ)*A(-math.pi/2,0,0)
	for i=0,15 do
		local a=i*math.pi/8
		local long=i%2==0
		local r0,r1,hw=2.45,long and 3.9 or 3.25,long and .34 or .26
		local c,sn=math.cos(a),math.sin(a)
		tri3(detail,"SunRay",sf,{c*r0-sn*hw,sn*r0+c*hw},{c*r0+sn*hw,sn*r0-c*hw},{c*r1,sn*r1},.03,long and GOLD or TURQ)
	end
	-- o nem: khung kem cat, long ngoc, thoi vang giua, 4 o vuong vang goc
	for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
	model.StandingPad.Color=hex("E6C089")
	local inset=detail:FindFirstChild("PadInset")
	if inset then inset.Color,inset.Size=TURQ,V(4.9,.05,4.9) end
	b("PadDiamond",V(2.0,.04,2.0),L(0,.735,16.2)*A(0,math.pi/4,0),GOLD,nil,false)
	b("PadDiamond",V(1.25,.05,1.25),L(0,.74,16.2)*A(0,math.pi/4,0),CREAM,nil,false)
	b("PadDiamond",V(.55,.06,.55),L(0,.745,16.2)*A(0,math.pi/4,0),TURQ_D,nil,false)
	for _,u in ipairs({-1,1})do for _,v in ipairs({-1,1})do
		b("PadStud",V(.7,.06,.7),L(u*1.95,.74,16.2+v*1.95),GOLD,nil,false)
		b("PadStud",V(.36,.07,.36),L(u*1.95,.75,16.2+v*1.95),TURQ_D,nil,false)
	end end
	-- kim tu thap bac thang o 4 goc, dinh vang, dai ngoc tang giua
	local function pyramid(x,z,sc)
		local yy=Y
		for i,q in ipairs({{2.15,.5,SAND_D},{1.65,.45,SAND},{1.15,.42,SAND_L}})do
			local w=q[1]*sc
			b("Pyramid",V(w,q[2],w),L(x,yy+q[2]/2,z),q[3],STONE)
			if i==2 then b("PyramidBand",V(w+.04,.12,w+.04),L(x,yy+q[2]/2,z),TURQ,nil,false)end
			yy=yy+q[2]
		end
		b("PyramidCap",V(.62*sc,.3,.62*sc),L(x,yy+.15,z),GOLD,M.Metal)
		b("PyramidCap",V(.32*sc,.18,.32*sc),L(x,yy+.39,z),GOLD_D,M.Metal)
	end
	-- tuong 2 ben: khoi sa thach dai ~4 co khe, nap dam, dai ngoc mat trong, chot vang o moi khe
	local SX,T,WZ0,WZ1=9.75,.9,-20.1,19.9
	local NB=10
	local bl=(WZ1-WZ0)/NB
	for _,sx in ipairs({-1,1})do
		for i=0,NB-1 do
			local z=WZ0+bl*(i+.5)
			b("SideWall",V(T,1.0,bl-.1),L(sx*SX,Y+.5,z),(i%2==0) and SAND_L or SAND,STONE)
			b("SideWallInlay",V(.05,.2,bl-.7),L(sx*(SX-T/2-.02),Y+.55,z),TURQ,nil,false)
			if i>0 then
				b("SideWallStud",V(.08,.32,.32),L(sx*(SX-T/2-.02),Y+.55,WZ0+bl*i),GOLD,nil,false)
			end
		end
		b("SideWallCap",V(T+.12,.16,WZ1-WZ0),L(sx*SX,Y+1.08,(WZ0+WZ1)/2),SAND_D,STONE)
		b("SideWallBase",V(T+.1,.18,WZ1-WZ0),L(sx*SX,Y+.09,(WZ0+WZ1)/2),SAND_D,STONE)
		pyramid(sx*9.3,20.85,1)
		pyramid(sx*9.3,-20.7,.9)
	end
	-- mat truoc: tuong sa thach (khong va cham: loi vao), vien vang tren/duoi, hoa van bac thang ngoc 2 ben
	local FZ,FT=21.2,.9
	local fo=FZ+FT/2
	b("FrontWall",V(16.6,1.2,FT),L(0,Y+.6,FZ),SAND_L,STONE,false)
	b("FrontBase",V(16.6,.3,FT+.1),L(0,Y+.15,FZ),SAND_D,STONE,false)
	b("FrontCap",V(16.8,.14,FT+.12),L(0,Y+1.24,FZ),SAND_D,STONE,false)
	for _,y in ipairs({.36,1.06})do b("FrontGold",V(16.6,.08,.05),L(0,Y+y,fo+.02),GOLD,nil,false)end
	local fcf=L(0,Y,fo+.03)
	for _,sx in ipairs({-1,1})do
		-- bac thang len xuong (rang cua kim tu thap)
		local pts={}
		local x0,x1=2.95,8.0
		local n=6
		local st=(x1-x0)/n
		for k=0,n-1 do
			local xa=x0+k*st
			pts[#pts+1]={sx*xa,.52}
			pts[#pts+1]={sx*(xa+st*.2),.52}
			pts[#pts+1]={sx*(xa+st*.2),.7}
			pts[#pts+1]={sx*(xa+st*.4),.7}
			pts[#pts+1]={sx*(xa+st*.4),.88}
			pts[#pts+1]={sx*(xa+st*.6),.88}
			pts[#pts+1]={sx*(xa+st*.6),.7}
			pts[#pts+1]={sx*(xa+st*.8),.7}
			pts[#pts+1]={sx*(xa+st*.8),.52}
		end
		pts[#pts+1]={sx*x1,.52}
		polyline(detail,"FrontFret",fcf,pts,.1,.05,TURQ)
		-- mat troi nho canh bien so
		disc("FrontSun",.32,L(sx*2.25,Y+.71,fo+.04),GOLD)
		disc("FrontSun",.16,L(sx*2.25,Y+.71,fo+.07),TURQ_D)
		for i=0,7 do
			local a=i*math.pi/4
			local c,sn=math.cos(a),math.sin(a)
			tri3(detail,"FrontSunRay",L(sx*2.25,Y+.71,fo+.04),{c*.38-sn*.08,sn*.38+c*.08},{c*.38+sn*.08,sn*.38-c*.08},{c*.55,sn*.55},.04,GOLD)
		end
	end
	-- bien so cartouche: khung vang bo tron 2 dau, long ngoc, so kem
	local function cartouche(name,cf,w,hh,t,color)
		local mid=b(name,V(w,hh,t),cf,color,nil,false)
		for _,sx in ipairs({-1,1})do
			local o=b(name,V(t,hh,hh),cf*CF(sx*w/2,0,0)*A(0,math.pi/2,0),color,nil,false);o.Shape=Enum.PartType.Cylinder
		end
		return mid
	end
	cartouche("NumberFrame",L(0,Y+.7,fo+.1),1.75,1.32,.18,GOLD)
	local plate=cartouche("Number",L(0,Y+.7,fo+.22),1.6,1.06,.08,TURQ_D)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,CREAM)
	-- cuoi san: lan can sa thach, tuong den phia sau co dai ngoc + hoa van, 2 cot Ai Cap, xuong rong trong chau
	b("BackRail",V(16.6,.6,.7),L(0,Y+.3,-20.8),SAND_L,STONE)
	b("BackRailInlay",V(16.0,.12,.05),L(0,Y+.32,-20.43),TURQ,nil,false)
	local BWZ=-23.4
	b("TempleWall",V(18.6,1.9,.7),L(0,Y+.95,BWZ),SAND,STONE)
	b("TempleWallCap",V(18.9,.2,.9),L(0,Y+1.98,BWZ),SAND_D,STONE)
	b("TempleWallBand",V(18.6,.26,.05),L(0,Y+1.45,BWZ+.36),TURQ,nil,false)
	for _,y in ipairs({1.27,1.63})do b("TempleWallGold",V(18.6,.06,.05),L(0,Y+y,BWZ+.37),GOLD,nil,false)end
	for x=-8.6,8.7,.9 do
		local tcf=L(x,Y+.45,BWZ+.36)
		tri3(detail,"TempleWallTri",tcf,{-.32,0},{.32,0},{0,.5},.05,GOLD_D)
	end
	local function column(x,z)
		cylY(detail,"ColumnBase",.95,.3,L(x,Y+.15,z),SAND_D,STONE)
		cylY(detail,"ColumnBase",.8,.22,L(x,Y+.41,z),SAND,STONE)
		local y0=Y+.52
		local CH=3.6
		cylY(detail,"Column",.58,CH,L(x,y0+CH/2,z),SAND_L,STONE)
		for _,q in ipairs({{.55,TURQ},{.75,GOLD},{.95,TURQ},{CH-.75,TURQ},{CH-.55,GOLD}})do
			cylY(detail,"ColumnBand",.62,.12,L(x,y0+q[1],z),q[2]).CanCollide=false
		end
		-- dau cot hoa sen loe ra
		local yy=y0+CH
		for _,q in ipairs({{.66,.22,SAND},{.78,.22,TURQ},{.9,.22,SAND_L},{1.02,.2,GOLD}})do
			cylY(detail,"ColumnCapital",q[1],q[2],L(x,yy+q[2]/2,z),q[3],q[3]==GOLD and M.Metal or STONE)
			yy=yy+q[2]
		end
		b("ColumnAbacus",V(2.1,.36,2.1),L(x,yy+.18,z),SAND_D,STONE)
	end
	local function cactus(x,z,dir)
		cylY(detail,"Pot",.55,.8,L(x,Y+.4,z),POT,M.Slate)
		cylY(detail,"PotRim",.64,.16,L(x,Y+.84,z),POT_D,M.Slate)
		cylY(detail,"PotBand",.565,.1,L(x,Y+.45,z),TURQ).CanCollide=false
		cylY(detail,"Sand",.5,.05,L(x,Y+.9,z),SAND_L).CanCollide=false
		local th=2.4
		cylY(detail,"Cactus",.3,th,L(x,Y+.9+th/2,z),CACTUS)
		local top=b("Cactus",V(.6,.6,.6),L(x,Y+.9+th,z),CACTUS);top.Shape=Enum.PartType.Ball
		for i,q in ipairs({{dir,1.0,.9},{-dir,1.55,.65}})do
			local ax,ay,ah=q[1],Y+.9+q[2],q[3]
			local o=b("CactusArm",V(.55,.36,.36),L(x+ax*.45,ay,z),CACTUS);o.Shape=Enum.PartType.Cylinder
			cylY(detail,"CactusArm",.18,ah,L(x+ax*.72,ay+ah/2-.05,z),CACTUS)
			local tip=b("CactusArm",V(.36,.36,.36),L(x+ax*.72,ay+ah-.05,z),CACTUS);tip.Shape=Enum.PartType.Ball
		end
		for k=0,3 do
			local a=k*math.pi/2+.4
			b("CactusRib",V(.04,th*.85,.04),L(x+math.cos(a)*.3,Y+.9+th*.48,z+math.sin(a)*.3),CACTUS_D,nil,false)
		end
	end
	for _,sx in ipairs({-1,1})do
		column(sx*7.4,-22.3)
		cactus(sx*4.75,-22.2,sx)
		-- binh dat nho canh cot
		cylY(detail,"Jar",.36,.6,L(sx*8.7,Y+.3,-22.6),POT,M.Slate)
		local o=b("Jar",V(.8,.8,.8),L(sx*8.7,Y+.62,-22.6),POT,M.Slate);o.Shape=Enum.PartType.Ball
		cylY(detail,"JarNeck",.2,.3,L(sx*8.7,Y+1.1,-22.6),POT_D,M.Slate)
	end
end

local function desertHoop(h,H,s)
	local hex=Color3.fromHex
	local TURQ,TURQ_D,GOLD,GOLD_D=s.Accent,hex("1F7F76"),hex("E8B23A"),hex("C48E25")
	local SAND_L,SAND,SAND_D=hex("E8C690"),hex("D4A66E"),hex("B88A55")
	local STONE=M.Sandstone
	local PZ=-1.6
	local function bp(name,size,cf,color,mat,solid) local o=p(h,name,size,cf,color,mat);o.CanTouch=false;if solid==false then o.CanCollide=false end;return o end
	-- be kim tu thap bac thang 3 tang, dai ngoc mat truoc moi tang, vien vang tren
	local foot=h:FindFirstChild("Foot")
	if foot then foot.Size,foot.Color,foot.Material,foot.CFrame=V(4.4,.7,3.6),SAND_D,STONE,H(0,.35,PZ) end
	local yy=.7
	for _,q in ipairs({{3.6,3.0,SAND},{2.8,2.4,SAND_L}})do
		bp("PedestalStep",V(q[1],.7,q[2]),H(0,yy+.35,PZ),q[3],STONE)
		yy=yy+.7
	end
	for i,q in ipairs({{4.4,3.6,.35},{3.6,3.0,1.05},{2.8,2.4,1.75}})do
		bp("PedestalInlay",V(q[1]-.7,.14,.05),H(0,q[3],PZ-q[2]/2-.02),i==2 and GOLD or TURQ,nil,false)
	end
	bp("PedestalTrim",V(2.9,.12,2.5),H(0,yy+.06,PZ),GOLD,M.Metal)
	-- cot sa thach thon (obelisk), dai ngoc/vang, chu tuong hinh vang mat truoc
	local pole=h:FindFirstChild("Pole")
	if pole then pole.Size,pole.Color,pole.Material,pole.CFrame=V(1.3,6.6,1.3),SAND_L,STONE,H(0,yy+3.3,PZ) end
	local face=PZ-.66
	for _,q in ipairs({{yy+.5,TURQ},{yy+.68,GOLD},{yy+6.0,GOLD},{yy+6.18,TURQ}})do
		bp("PoleBand",V(1.38,.14,1.38),H(0,q[1],PZ),q[2],nil,false)
	end
	local fcf=H(0,0,face-.01)*A(0,math.pi,0)
	-- ankh
	local ay=yy+4.6
	local fr=fcf*CF(0,ay+.3,0)
	flatRing(h,"Glyph",fr*A(math.pi/2,0,0),.2,.09,.04,GOLD,nil,12)
	local o=p(h,"Glyph",V(.42,.09,.04),fcf*CF(0,ay,0),GOLD);o.CanCollide,o.CanTouch=false,false
	o=p(h,"Glyph",V(.09,.6,.04),fcf*CF(0,ay-.32,0),GOLD);o.CanCollide,o.CanTouch=false,false
	-- mat Horus don gian: hinh thoi + dong tu ngoc
	local ey=yy+3.2
	o=p(h,"Glyph",V(.5,.5,.04),fcf*CF(0,ey,0)*A(0,0,math.pi/4),GOLD);o.CanCollide,o.CanTouch=false,false
	o=p(h,"Glyph",V(.22,.22,.05),fcf*CF(0,ey,-.01)*A(0,0,math.pi/4),TURQ_D);o.CanCollide,o.CanTouch=false,false
	-- tam giac vang
	tri3(h,"Glyph",fcf*CF(0,yy+1.6,0),{-.35,-.25},{.35,-.25},{0,.35},.04,GOLD)
	local arm=h:FindFirstChild("Arm")
	if arm then arm.Color,arm.Material=SAND,STONE end
	-- bang trang, khung sa thach, vien ngoc ben trong
	local board=h:FindFirstChild("Backboard")
	if board then board.Color=hex("FBF6EC") end
	local trim=h:FindFirstChild("BackboardTrim")
	if trim then trim.Size,trim.Color,trim.Material=V(8.6,5.3,.5),SAND_D,STONE end
	for _,y in ipairs({-1.95,1.95})do bp("BoardInlay",V(7.3,.18,.04),H(0,10.7+y,-2.83),TURQ,nil,false)end
	for _,sx in ipairs({-1,1})do bp("BoardInlay",V(.18,4.08,.04),H(sx*3.56,10.7,-2.83),TURQ,nil,false)end
	for _,t in ipairs(h:GetChildren())do if t.Name=="Target" then t.Color=TURQ end end
	-- dinh: khoi sa thach + mat troi vang toa tia, tam ngoc
	bp("TopCap",V(1.5,1.2,1.1),H(0,13.85,-2.4),SAND_L,STONE)
	bp("TopCapBand",V(1.56,.14,1.16),H(0,13.6,-2.4),GOLD,nil,false)
	local sun=H(0,15.0,-2.6)*A(0,math.pi,0)
	local d=p(h,"Sun",V(.12,2.0,2.0),sun*A(0,math.pi/2,0),GOLD,M.Metal);d.Shape=Enum.PartType.Cylinder;d.CanCollide,d.CanTouch=false,false
	d=p(h,"SunCore",V(.14,1.1,1.1),sun*CF(0,0,.04)*A(0,math.pi/2,0),TURQ);d.Shape=Enum.PartType.Cylinder;d.CanCollide,d.CanTouch=false,false
	d=p(h,"SunCore",V(.16,.45,.45),sun*CF(0,0,.07)*A(0,math.pi/2,0),GOLD);d.Shape=Enum.PartType.Cylinder;d.CanCollide,d.CanTouch=false,false
	for i=0,11 do
		local a=i*math.pi/6
		local long=i%2==0
		local r0,r1,hw=1.1,long and 2.05 or 1.7,long and .24 or .18
		local c,sn=math.cos(a),math.sin(a)
		if sn>-.6 then
			tri3(h,"SunRay",sun*CF(0,0,-.02),{c*r0-sn*hw,sn*r0+c*hw},{c*r0+sn*hw,sn*r0-c*hw},{c*r1,sn*r1},.08,long and GOLD or GOLD_D,M.Metal)
		end
	end
end

-- Cac theme da dung lai theo anh mau rieng (moi theme: ham dung mat san/vien/trang tri + chinh cot ro)
local CUSTOM = {
	Street = { build = buildStreet, rim = "Accent", whiteBoard = true },
	Timber = { build = buildTimber, hoop = timberHoop, rim = Color3.fromHex("F5A21F") },
	Concrete = { build = buildConcrete, hoop = concreteHoop, rim = "Accent", whiteBoard = true },
	Park = { build = buildPark, hoop = parkHoop, rim = Color3.fromHex("F5A21F") },
	Pro = { build = buildPro, hoop = proHoop, rim = "Accent", whiteBoard = true },
	Hardwood = { build = buildHardwood, hoop = hardwoodHoop, rim = Color3.fromHex("F5A21F") },
	Steel = { build = buildSteel, hoop = steelHoop, rim = Color3.fromHex("F28A1E"), whiteBoard = true },
	Royal = { build = buildRoyal, hoop = royalHoop, rim = Color3.fromHex("F5A21F") },
	Arcade = { build = buildArcade, hoop = arcadeHoop, rim = Color3.fromHex("FFB21F"), whiteBoard = true },
	Cyber = { build = buildCyber, hoop = cyberHoop, rim = Color3.fromHex("F5A21F") },
	Ice = { build = buildIce, hoop = iceHoop, rim = Color3.fromHex("F5A21F") },
	Lava = { build = buildLava, hoop = lavaHoop, rim = Color3.fromHex("F5A21F") },
	Toxic = { build = buildToxic, hoop = toxicHoop, rim = Color3.fromHex("F5A21F") },
	Storm = { build = buildStorm, hoop = stormHoop, rim = Color3.fromHex("F5A21F"), whiteBoard = true },
	Sakura = { build = buildSakura, hoop = sakuraHoop, rim = Color3.fromHex("F5A21F") },
	Jungle = { build = buildJungle, hoop = jungleHoop, rim = Color3.fromHex("F5A21F"), whiteBoard = true },
	Galaxy = { build = buildGalaxy, hoop = galaxyHoop, rim = Color3.fromHex("F5A21F") },
	Divine = { build = buildDivine, hoop = divineHoop, rim = Color3.fromHex("F5A21F"), whiteBoard = true },
	Desert = { build = buildDesert, hoop = desertHoop, rim = Color3.fromHex("F5A21F"), whiteBoard = true },
	Namek = { build = Anime.Namek, noHoop = true },
	LeafForest = { build = Anime.LeafForest, noHoop = true },
	PirateDeck = { build = Anime.PirateDeck, noHoop = true },
	WisteriaNight = { build = Anime.WisteriaNight, noHoop = true },
	Varsity = { build = buildVarsity, hoop = varsityHoop, rim = Color3.fromHex("F5A21F"), whiteBoard = true },
}

function Station.Build(parent,styleId,base,slotIndex,existingHoop)
	local s=assert(Styles.ById[tonumber(styleId)],"Unknown station style")
	local model=group(parent,"Station_"..tostring(slotIndex or s.Id))
	model:SetAttribute("StyleId",s.Id);model:SetAttribute("StyleName",s.Name)
	model:SetAttribute("SlotIndex",slotIndex or s.Id)
	local function L(x,y,z)return base*CF(x,y,z)end
	local function P(x,y,z)return L(x,y,z).Position end
	local detail=group(model,"Details")
	local edge=p(model,"Edge",V(20.8,.15,44),L(0,.31,0),s.Accent)
	local floor=p(model,"Floor",V(20.3,.16,43.5),L(0,.42,0),s.Floor,s.Material)
	p(model,"StandingPad",V(6,.18,6),L(0,.58,16.2),s.Accent)
	p(detail,"PadInset",V(5.35,.05,5.35),L(0,.7,16.2),s.Floor)
	for _,x in ipairs({-2.1,2.1})do for _,z in ipairs({14.1,18.3})do
		-- goc kep hinh chu L (2 thanh chay vao trong tu goc)
		p(detail,"PadCorner",V(.9,.04,.16),L(x-(x>0 and .37 or -.37),.74,z),s.Paint)
		p(detail,"PadCorner",V(.16,.04,.9),L(x,.74,z-(z>16.2 and .37 or -.37)),s.Paint)
	end end
	local status=p(model,"Status",V(7,.025,2.5),L(-5.5,.53,6),s.Floor)
	label(status,"EQUIP")
	local street=s.Theme=="Street"
	local custom=CUSTOM[s.Theme]
	if custom then
		if custom.build==buildStreet then buildStreet(detail,s,L,P,slotIndex) else custom.build(model,detail,s,L,P,slotIndex) end
	else
		local number=p(model,"Number",V(4,1.05,.3),L(0,.8,22.05),s.Support)
		label(number,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
		-- Curbs leave the front-center opening clear so NPCs/players can enter.
		for _,x in ipairs({-10.15,10.15}) do
			p(detail,"SideCurb",V(.6,.85,43.5),L(x,.9,0),s.Support,s.Material)
			p(detail,"CurbStripe",V(.62,.12,41),L(x,1.36,0),s.Accent)
			p(detail,"CornerCap",V(1,1.05,1),L(x,1,21.4),s.Accent)
		end
		for _,x in ipairs({-6.5,6.5})do
			local front=p(detail,"FrontCurb",V(6.4,.9,.65),L(x,.8,21.7),s.Support,s.Material)
			front.CanCollide=false
			p(detail,"FrontInlay",V(5.5,.24,.08),L(x,.9,22.08),s.Accent)
		end
		p(detail,"BackCurb",V(20.5,.6,.5),L(0,.75,-21.5),s.Support,s.Material)
		local keyColor=(s.Theme=="Lava" or s.Theme=="Cyber" or s.Theme=="Galaxy") and s.Floor or s.Accent
		p(detail,"Key",V(7.8,.025,8.2),L(0,.525,-16.5),keyColor)
		for _,x in ipairs({-3.9,3.9}) do segment(detail,"Paint",P(x,.55,-20.6),P(x,.55,-12.4),.1,s.Paint) end
		segment(detail,"Paint",P(-3.9,.55,-12.4),P(3.9,.55,-12.4),.1,s.Paint)
		for _,x in ipairs({-8.8,8.8}) do segment(detail,"Paint",P(x,.55,-21),P(x,.55,-10),.1,s.Paint) end
		for i=0,15 do
			local a,b=i*math.pi/16,(i+1)*math.pi/16
			segment(detail,"Arc",P(math.cos(a)*8.8,.55,-10+math.sin(a)*9),P(math.cos(b)*8.8,.55,-10+math.sin(b)*9),.12,s.Paint)
		end
		for _,x in ipairs({-3.4,3.4}) do for z=-19,-14,2 do
			p(detail,"KeyTick",V(.9,.025,.12),L(x,.555,z),s.Paint).CanCollide=false
		end end
	end
	-- Reuse live target objects when a skin changes, keeping in-flight FX references valid.
	local h=existingHoop or group(model,"Hoop")
	local rim=h:FindFirstChild("Rim")
	local net=h:FindFirstChild("Net")
	for _,o in ipairs(h:GetChildren())do if o~=rim and o~=net then o:Destroy()end end
	local pole=L(0,.5,-23)*A(0,math.pi,0)
	local function H(x,y,z)return pole*CF(x,y,z)end
	if custom and custom.noHoop then
		-- san anime: khong dung ro; Rim an giu nguyen vi tri lam diem neo (hinh nom dat o day)
		if net then net:Destroy() end
		local rimCF=H(0,9.5,-4.15)
		if not rim then rim=p(h,"Rim",V(1,1,1),rimCF,Orange);rim.Transparency=1;rim.CanCollide=false;rim.CanTouch=false;rim.CanQuery=false end
		rim.CFrame=rimCF
	else
	p(h,"Foot",V(3.3,.4,3.4),H(0,.2,0),s.Support)
	p(h,"Pole",V(1.05,10.8,1.05),H(0,5.4,0),s.Support,M.Metal)
	if not custom then p(h,"SupportAccent",V(1.15,4,1.15),H(0,2.4,0),s.Accent) end
	p(h,"Arm",V(.6,.6,2.3),H(0,10.7,-1.2),s.Support)
	p(h,"BackboardTrim",V(8.4,5.1,.45),H(0,10.7,-2.3),s.Accent)
	local board=p(h,"Backboard",V(7.8,4.5,.48),H(0,10.7,-2.57),s.Paint)
	local darkBoard=s.Theme=="Lava" or s.Theme=="Cyber" or s.Theme=="Galaxy" or s.Theme=="Toxic"
	if darkBoard then board.Color=s.Support end
	if custom and custom.whiteBoard then board.Color=White end
	if s.Theme=="Hardwood" or s.Theme=="Cyber" or s.Theme=="Galaxy" then board.Transparency=.25;board.Material=M.Glass end
	for _,x in ipairs({-1.05,1.05})do p(h,"Target",V(.1,1.5,.07),H(x,10.2,-2.86),(darkBoard or street) and s.Accent or s.Support)end
	for _,y in ipairs({9.45,10.95})do p(h,"Target",V(2.2,.1,.07),H(0,y,-2.86),(darkBoard or street) and s.Accent or s.Support)end
	local rimCF=H(0,9.5,-4.15)
	if not rim then rim=p(h,"Rim",V(1,1,1),rimCF,Orange);rim.Transparency=1;rim.CanCollide=false;rim.CanTouch=false;rim.CanQuery=false end
	rim.CFrame=rimCF
	local rimColor=custom and (custom.rim=="Accent" and s.Accent or custom.rim) or Orange
	ring(h,"RimSeg",rimCF,1.5,custom and .2 or .12,rimColor,M.Metal)
	if custom and custom.hoop then custom.hoop(h,H,s) end
	if not net then
		net=group(h,"Net")
		for i=1,12 do for _,shift in ipairs({-.23,.23})do
			local a=i*math.pi/6
			local a0=(rimCF*CF(1.45*math.cos(a),0,1.45*math.sin(a))).Position
			local b0=(rimCF*CF(.85*math.cos(a+shift),-2.1,.85*math.sin(a+shift))).Position
			segment(net,"Strand",a0,b0,.045,White)
		end end
	end
	end
	-- Distinct geometry per concept, rather than palette swaps.
	local theme=s.Theme
	local function block(name,x,y,z,sx,sy,sz,color,mat,rotation)
		local o=p(detail,name,V(sx,sy,sz),L(x,y,z)*(rotation or CF()),color or s.Support,mat)
		o.CanTouch=false;return o
	end
	-- Cache authored colors so lock/unlock can restore a skin exactly.
	for _,o in ipairs(model:GetDescendants())do if o:IsA("BasePart")then o:SetAttribute("StyleColor",o.Color)end end
	for _,o in ipairs(h:GetDescendants())do if o:IsA("BasePart")then o:SetAttribute("StyleColor",o.Color)end end
	local reference=Instance.new("ObjectValue");reference.Name="HoopModel";reference.Value=h;reference.Parent=model
	return model,h
end

function Station.SetState(model,mode,rarityColor)
	local open=mode=="occupied" or mode=="empty"
	local nextSlot=mode=="next" or mode=="ready"
	local h=model:FindFirstChild("HoopModel")
	for _,root in ipairs({model,h and h.Value})do
		if root then for _,o in ipairs(root:GetDescendants())do
			local original=o:IsA("BasePart") and o:GetAttribute("StyleColor")
			if original then o.Color=open and original or original:Lerp(Color3.fromRGB(95,102,113),.8)end
		end end
	end
	model.Edge.Color=(open or nextSlot) and Styles.ById[model:GetAttribute("StyleId")].Accent or Color3.fromRGB(116,123,135)
	model.Edge.Material=mode=="ready" and M.Neon or M.SmoothPlastic
	if open and rarityColor then model.StandingPad.Color=rarityColor end
	model.Status.SurfaceGui.Text.Text=open and (mode=="occupied" and "" or "EQUIP") or (nextSlot and "UNLOCK" or "LOCKED")
end
return Station
