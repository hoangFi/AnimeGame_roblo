-- Cac san anime (thay san bong ro): moi theme 1 ham build(model,detail,s,L,P,slotIndex), dung chung khung lane cua ShootingStation.
-- Tach khoi ShootingStation vi Source cua 1 script trong Studio toi da 200000 ky tu.
-- Ke hoach + concept: docs/reference/anime_stations/themes.md
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local White = Color3.fromRGB(250,244,225)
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

-- ===== San anime (docs/reference/anime_stations/themes.md): khong co ro; chi giu Rim an lam diem neo cho hinh nom =====
-- Bo do nghe chung: khoi (b), cau (ball), tru dung (cyl, cf = tam, truc Y), mang phang (patch), o dung khung sat + bulong.
local function animeKit(detail,L)
	local k={}
	function k.b(name,size,cf,color,mat,solid)
		local o=p(detail,name,size,cf,color,mat);o.CanTouch=false
		if solid==false then o.CanCollide=false;o.CanQuery=false end
		return o
	end
	function k.ball(name,d,cf,color,mat)
		local o=k.b(name,V(d,d,d),cf,color,mat,false);o.Shape=Enum.PartType.Ball;return o
	end
	function k.cyl(name,r,h,cf,color,mat,solid)
		local o=k.b(name,V(h,r*2,r*2),cf*A(0,0,math.pi/2),color,mat,solid);o.Shape=Enum.PartType.Cylinder;return o
	end
	-- mang dat/cat bo tron: 3 lop chong xoay lech nhau
	function k.patch(name,x,z,w,l,rot,color,mat)
		for i=0,2 do
			local o=k.b(name,V(w*(1-i*.2),.03,l*(1-i*.14)),L(x+(i==1 and .5 or i==2 and -.4 or 0),.515+i*.002,z+(i==2 and .35 or 0))*A(0,rot+i*.55,0),color,mat,false)
			o.CastShadow=false
		end
	end
	function k.pad(model,metal,wood,boltColor)
		for _,o in ipairs(detail:GetChildren())do if o.Name=="PadCorner" then o:Destroy() end end
		model.StandingPad.Color=metal
		local inset=detail:FindFirstChild("PadInset")
		if inset then inset.Color,inset.Material,inset.Size=wood,M.WoodPlanks,V(5.1,.05,5.1) end
		for _,x in ipairs({-2.75,2.75})do for _,z in ipairs({13.45,18.95})do
			k.ball("Bolt",.24,L(x,.7,z),boltColor,M.Metal)
		end end
	end
	return k
end

-- Theme "Namek" = san 01 Dragon Ball (docs/reference/anime_stations/01_dragonball_namek.png):
-- co xanh ngoc + mang cat, nui mat ban vach soc nau/tim dinh phu co, cay than manh tan cau xanh, da xam tim, vien khoi da cat.
local function buildNamek(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local GRASS,GRASS_D,SAND=hex("2E9E8A"),hex("1F8474"),hex("E9C88E")
	local ROCK_L,ROCK_M,ROCK_D=hex("E6AE6E"),hex("CF9257"),hex("6B4A33")
	local CLIFF,CLIFF_D,CLIFF_P,CLIFF_PD=hex("C47F4C"),hex("A2643A"),hex("8462A6"),hex("684C88")
	local TRUNK,BLUE,BLUE_D=hex("E6CFA6"),hex("3E95DC"),hex("2C74B8")
	local BOULDER,TUFT=hex("BDB6CC"),hex("2FA37A")
	local k=animeKit(detail,L);local b,ball,cyl=k.b,k.ball,k.cyl
	local rng=Random.new(1)
	local Y=.5
	k.pad(model,hex("3E3B3A"),hex("F0B84E"),hex("C9C2BA"))
	for _,q in ipairs({{3.4,-13.6,5.2,3.2,.3},{-2.6,-6.2,4.6,2.6,-.4},{2.9,1.8,5.4,2.8,.2},{-3.4,9.4,3.8,2.4,.5},{4.6,-8.8,2.6,1.8,-.2},{-4.8,-15.5,3,2,.1}})do
		k.patch("Sand",q[1],q[2],q[3],q[4],q[5],SAND,M.Sand)
	end
	-- vien 2 ben: khoi da cat xep noi, cao thap lech nhau
	for _,sx in ipairs({-1,1})do
		local z,i=-21.3,0
		while z<19.6 do
			i=i+1
			local len=math.min(rng:NextNumber(2.2,3.4),19.8-z)
			local h=rng:NextNumber(1,1.5)
			b("RockSlab",V(1.15,h,len-.14),L(sx*9.62,Y+h/2-.15,z+len/2)*A(0,rng:NextNumber(-.04,.04),sx*rng:NextNumber(-.05,.05)),i%2==0 and ROCK_L or ROCK_M,M.Sandstone)
			z=z+len
		end
	end
	-- mat truoc: 2 khoi goc lon, da thap 2 ben (khong va cham: loi vao), bien so da long nau
	local FZ=21.05
	for _,sx in ipairs({-1,1})do
		b("CornerRock",V(2.3,2.1,2.1),L(sx*9.2,Y+.85,20.75)*A(0,sx*.06,0),ROCK_L,M.Sandstone)
		b("CornerRockTop",V(1.7,.5,1.5),L(sx*9.15,Y+2.05,20.7)*A(0,sx*.2,0),ROCK_M,M.Sandstone)
		for j,x in ipairs({3.3,5.6,7.4})do
			b("FrontRock",V(j==3 and 1.6 or 2.3,1.05+(j%2)*.25,1.25),L(sx*x,Y+.4,FZ)*A(0,sx*(j-2)*.05,0),j%2==0 and ROCK_M or ROCK_L,M.Sandstone,false)
		end
	end
	b("PlaqueRock",V(4.4,1.7,1.35),L(0,Y+.6,FZ+.05),ROCK_L,M.Sandstone,false)
	local plate=b("Number",V(3.4,1.05,.12),L(0,Y+.62,FZ+.78),ROCK_D,M.Slate,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	-- nen co sau cuoi san cho nui/cay khong lo lung
	b("BackGround",V(20.3,.3,3.6),L(0,.35,-23.5),GRASS,M.Grass)
	-- nui mat ban: than tru + soc doc 2 tong mau + nap co tran mep
	local function mesa(x,z,r,h,side,dark,trees)
		local base=L(x,Y,z)
		cyl("Mesa",r,h,base*CF(0,h/2,0),side,M.Sandstone)
		for i=0,9 do
			local a=i*math.pi/5+x
			local hh=h*rng:NextNumber(.55,.97)
			b("MesaRidge",V(r*.55,hh,.42),base*A(0,a,0)*CF(0,hh/2,r-.06),i%2==0 and dark or side,M.Sandstone)
		end
		cyl("MesaCap",r+.3,.55,base*CF(0,h+.12,0),GRASS,M.Grass,false)
		for i=0,6 do
			local a=i*math.pi*2/7+x*.5
			b("MesaDrip",V(r*.5,.75,.4),base*A(0,a,0)*CF(0,h-.25,r+.2)*A(.15,0,0),i%2==0 and GRASS or GRASS_D,M.Grass,false)
		end
		return Y+h+.4
	end
	local function tree(x,z,h,d,y0)
		local tr=.2+h*.018
		cyl("TreeTrunk",tr,h,L(x,y0+h/2,z),TRUNK,M.Wood,false)
		for _,y in ipairs({.25,.5,.75})do cyl("TreeRing",tr+.05,.1,L(x,y0+h*y,z),hex("CDB48A"),M.Wood,false) end
		local top=L(x,y0+h+d*.3,z)
		ball("TreeTop",d,top,BLUE,M.Grass)
		for i=0,5 do
			local a=i*math.pi/3
			ball("TreeTuft",d*.5,top*CF(math.cos(a)*d*.34,((i%2)*.3-.12)*d,math.sin(a)*d*.34),i%2==0 and BLUE or BLUE_D,M.Grass)
		end
	end
	-- nui to ap dao cuoi san (lane dai 44 stud: dao cu phai lon moi ra chat concept)
	mesa(-6.6,-19.2,2.9,5.5,CLIFF,CLIFF_D)
	local topR=mesa(6.4,-18.7,3,8,CLIFF_P,CLIFF_PD)
	mesa(-3.3,-23.6,2.7,10.5,CLIFF_P,CLIFF_PD)
	local topB=mesa(3.7,-24,2.9,13.5,CLIFF,CLIFF_D)
	mesa(-8,-9.5,1.8,3,CLIFF,CLIFF_D)
	mesa(8.1,-4,1.5,2,CLIFF_P,CLIFF_PD)
	mesa(-8.1,10.8,1.4,1.6,CLIFF,CLIFF_D)
	tree(-8.5,-14.4,13,4.4,Y)
	tree(7.5,-19.3,6,3.2,topR)
	tree(8.8,-24,17,3.6,Y)
	tree(2.5,-24.4,5,2.8,topB)
	tree(-8.7,-1,9,3.2,Y)
	tree(8.7,6,6.5,2.6,Y)
	-- da xam tim + cum co nhon
	for _,r in ipairs({{-7.5,13.6,1.5},{-8.2,12.4,.7},{7.7,-12.2,1.4},{8.3,-10.9,.8},{7.9,9,1},{-2.3,-20.6,.8}})do
		b("Boulder",V(r[3]*1.2,r[3]*.8,r[3]),L(r[1],Y+r[3]*.32,r[2])*A(.1,r[2],.08),BOULDER,M.Slate)
	end
	for _,g in ipairs({{-8,17},{8,15.5},{-8.1,4},{8.2,-1},{-6.8,-12},{5.5,-15.2},{8,-6}})do
		for i=-1,1 do
			b("GrassTuft",V(.18,1.1,.45),L(g[1]+i*.25,Y+.5,g[2]+i*.12)*A(0,.5,i*.45),i==0 and TUFT or GRASS_D,nil,false)
		end
	end
end

-- Theme "LeafForest" = san 02 Naruto (docs/reference/anime_stations/02_naruto_forest.png):
-- co xanh + mang dat, 3 coc go tap quan day, rung cay tan tron phia sau, goc lang: nha tron mai ngoi do + bon nuoc,
-- hang rao coc go tron 2 ben, mat truoc dam van go + bien so go bat bulong.
local function buildLeafForest(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local GRASS,GRASS_D,DIRT=hex("6CC13F"),hex("4E9E2E"),hex("E3B979")
	local WOOD_L,WOOD_M,WOOD_D,END=hex("D9914A"),hex("B9733A"),hex("7A4320"),hex("EDC283")
	local ROPE,METAL,BOLT=hex("E2C38A"),hex("4B4642"),hex("B8B0A6")
	local LEAF,LEAF_D,LEAF_L,TRUNK=hex("5DBB3C"),hex("3F8F2A"),hex("86D24E"),hex("7A4A2A")
	local WALL,ROOF,ROOF_D,GLASS,TANK=hex("F1E3C6"),hex("D2483B"),hex("A8362C"),hex("6FA8D6"),hex("7C8290")
	local ROCK=hex("A3A4A8")
	local k=animeKit(detail,L);local b,ball,cyl=k.b,k.ball,k.cyl
	local Y=.5
	k.pad(model,METAL,hex("F0B84E"),BOLT)
	for _,q in ipairs({{-1.5,-12.5,5,3,.2},{3,-5.5,5.6,2.6,-.3},{-3.2,1.5,4.6,2.6,.4},{2.6,8,4,2.2,-.2},{-1,-18.2,7,3,0}})do
		k.patch("Dirt",q[1],q[2],q[3],q[4],q[5],DIRT,M.Ground)
	end
	-- 2 ben: hang coc go tron cao thap + thanh ngang phia ngoai
	for _,sx in ipairs({-1,1})do
		b("FenceRail",V(.3,.45,40.6),L(sx*9.98,Y+.95,-.6),WOOD_M,M.WoodPlanks)
		b("FenceRail",V(.3,.35,40.6),L(sx*9.98,Y+.4,-.6),WOOD_D,M.WoodPlanks)
		local i=0
		for z=-20.4,19.2,2.2 do
			i=i+1
			local h=({1.9,1.5,2.2,1.7})[i%4+1]
			cyl("FencePost",.48,h,L(sx*9.5,Y+h/2,z),i%2==0 and WOOD_L or WOOD_M,M.Wood)
			cyl("PostTop",.42,.06,L(sx*9.5,Y+h+.01,z),END,M.Wood,false)
		end
	end
	-- mat truoc: dam van go (khong va cham: loi vao), 2 tru goc vuong bat bulong, bien so go 4 bulong
	local FZ=21.15
	b("FrontBeam",V(16.6,1.45,1.2),L(0,Y+.72,FZ),WOOD_L,M.WoodPlanks,false)
	b("FrontBeamLine",V(16.6,.08,1.22),L(0,Y+.75,FZ),WOOD_M,M.Wood,false)
	local plate=b("Number",V(3.8,1.5,.3),L(0,Y+.78,FZ+.68),WOOD_M,M.WoodPlanks,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	for _,x in ipairs({-1.55,1.55})do for _,y in ipairs({.3,1.25})do ball("Bolt",.24,L(x,Y+y,FZ+.86),BOLT,M.Metal) end end
	for _,sx in ipairs({-1,1})do
		local x=sx*9.25
		b("CornerPost",V(1.9,2,1.9),L(x,Y+1,20.85),WOOD_L,M.WoodPlanks)
		cyl("CornerTop",.85,.08,L(x,Y+2.02,20.85),END,M.Wood,false)
		for _,y in ipairs({.55,1.45})do ball("Bolt",.24,L(x+sx*-.55,Y+y,21.82),BOLT,M.Metal);ball("Bolt",.24,L(x+sx*.55,Y+y,21.82),BOLT,M.Metal) end
	end
	-- 3 coc go tap quan day (de trong o giua cho hinh nom)
	for _,c in ipairs({{-4.8,-16.4,4.2},{-3,-20.8,5.4},{4.8,-16.9,4.6}})do
		local x,z,h=c[1],c[2],c[3]
		cyl("TrainingPost",.85,h,L(x,Y+h/2,z),WOOD_M,M.Wood)
		cyl("PostTop",.78,.06,L(x,Y+h+.01,z),END,M.Wood,false)
		for _,y in ipairs({h*.42,h*.42+.4})do cyl("Rope",.93,.3,L(x,Y+y,z),ROPE,M.Fabric,false) end
	end
	-- nen co sau cuoi san
	b("BackGround",V(20.3,.3,3.6),L(0,.35,-23.5),GRASS,M.Grass)
	-- rung cay: than to + tan la nhieu cau chong nhau
	local function tree(x,z,h,r,d)
		cyl("TreeTrunk",r,h,L(x,Y+h/2,z),TRUNK,M.Wood)
		for _,a in ipairs({-.7,.7})do b("TreeBranch",V(r*.7,h*.4,r*.7),L(x+a*r*1.4,Y+h*.85,z)*A(0,0,-a*.9),TRUNK,M.Wood,false) end
		local top=L(x,Y+h+d*.22,z)
		ball("Canopy",d,top,LEAF,M.Grass)
		for i=0,7 do
			local a=i*math.pi*2/8+x
			ball("Canopy",d*.55,top*CF(math.cos(a)*d*.42,(i%3-1)*d*.18,math.sin(a)*d*.3),({LEAF,LEAF_D,LEAF_L})[i%3+1],M.Grass)
		end
	end
	-- rung cao phia sau (lane dai 44 stud: cay phai to moi ra chat concept)
	tree(-6.3,-23.6,10.5,1.3,8.5)
	tree(1.4,-24.4,12.5,1.35,9.5)
	tree(-8,-8.3,7.5,.9,5.5)
	for _,q in ipairs({{-8.4,-20.6,2.8},{-4.6,-21.6,2.4},{-0.4,-22.2,2.2},{3.6,-21.8,2},{-8.8,-15.8,2},{8.9,-12.5,1.8},{-8.9,-3.5,1.6}})do
		ball("Bush",q[3],L(q[1],Y+q[3]*.35,q[2]),LEAF,M.Grass)
		ball("Bush",q[3]*.7,L(q[1]+.7,Y+q[3]*.3,q[2]+.5),LEAF_D,M.Grass)
	end
	-- goc lang: nha tron 2 tang mai ngoi do + bon nuoc tren gian go (S = he so phong to)
	local hx,hz,S=6.6,-21.6,1.45
	local function hy(y)return L(hx,Y+y*S,hz)end
	cyl("HouseWall",2.3*S,3.2*S,hy(1.6),WALL,M.Plaster)
	cyl("Roof",3*S,.45*S,hy(3.42),ROOF,M.Slate,false)
	cyl("Roof",2.5*S,.4*S,hy(3.8),ROOF_D,M.Slate,false)
	cyl("HouseDrum",1.6*S,1.25*S,hy(4.6),WALL,M.Plaster,false)
	cyl("Roof",2.05*S,.4*S,hy(5.38),ROOF,M.Slate,false)
	cyl("Roof",1.55*S,.35*S,hy(5.72),ROOF_D,M.Slate,false)
	cyl("Roof",.95*S,.3*S,hy(6.02),ROOF,M.Slate,false)
	for _,a in ipairs({.35,1.05,-.35})do
		b("Window",V(.75*S,.75*S,.12),hy(1.9)*A(0,a,0)*CF(0,0,2.31*S),GLASS,M.Glass,false)
		b("WindowSmall",V(.45*S,.4*S,.1),hy(4.7)*A(0,a,0)*CF(0,0,1.61*S),GLASS,M.Glass,false)
	end
	local tx,tz=8.9,-24.6
	for _,dx in ipairs({-.8,.8})do for _,dz in ipairs({-.8,.8})do
		b("TankLeg",V(.32,7.6,.32),L(tx+dx,Y+3.8,tz+dz),WOOD_D,M.Wood,false)
	end end
	for _,y in ipairs({2.4,5})do b("TankBrace",V(1.9,.22,.22),L(tx,Y+y,tz+.8),WOOD_D,M.Wood,false) end
	b("TankBase",V(2.3,.3,2.3),L(tx,Y+7.7,tz),WOOD_M,M.WoodPlanks,false)
	cyl("Tank",1.2,2.4,L(tx,Y+9.05,tz),TANK,M.Metal,false)
	cyl("TankLid",1.05,.35,L(tx,Y+10.4,tz),hex("5E636B"),M.Metal,false)
	-- da xam + cum duong xi
	for _,r in ipairs({{-7.4,12.6,1.4},{-8.2,13.5,.7},{7.5,9.4,1.1},{7.9,-12,1.2},{-7.5,-3,1}})do
		b("Rock",V(r[3]*1.2,r[3]*.8,r[3]),L(r[1],Y+r[3]*.32,r[2])*A(.1,r[2],.08),ROCK,M.Slate)
	end
	for _,g in ipairs({{-8,17},{8.2,15},{-8.2,6},{8.1,1},{-7.2,-9},{7.6,-7},{-6.5,-14}})do
		for i=-2,2 do
			b("Fern",V(.16,1.2,.5),L(g[1]+i*.18,Y+.5,g[2]+i*.1)*A(0,.4+i*.2,i*.4),i%2==0 and LEAF or LEAF_D,nil,false)
		end
	end
end

-- Theme "PirateDeck" = san 03 One Piece (docs/reference/anime_stations/03_onepiece_deck.png):
-- boong tau go nau, 2 ben man tau go + lan can trang con tien, cot buom + buom soc do trang + co duoi nheo do tron,
-- 2 chau cay quyt trong thung go, thung go/ thung hang/ cuon day/ khau phao, song xanh mat truoc.
local function buildPirateDeck(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local DECK_J,HULL,HULL_D,WHITE,WHITE_D=hex("7A4220"),hex("A75E2E"),hex("7C411E"),hex("F3EEE6"),hex("D9D2C8")
	local WOOD,WOOD_L,ROPE,METAL,BOLT=hex("B86F36"),hex("D58E4C"),hex("E2C38A"),hex("5A5D63"),hex("B8B0A6")
	local RED,SAIL,GOLD=hex("D93A35"),hex("F6EFE4"),hex("F2B630")
	local LEAF,LEAF_D,ORANGE=hex("4DAA3A"),hex("2F7F2A"),hex("F28C1E")
	local WAVE,WAVE_L,FOAM=hex("2C8BE0"),hex("6EC0F5"),hex("EEF8FF")
	local k=animeKit(detail,L);local b,ball,cyl=k.b,k.ball,k.cyl
	local Y=.5
	k.pad(model,hex("3E3B3A"),hex("F0B84E"),BOLT)
	-- duong ghep van boong (van chay ngang) + moi noi so le
	local function flat(a,c,w)
		local o=b("PlankJoint",V(w,.03,(c-a).Magnitude),CFrame.lookAt((a+c)/2,c),DECK_J,nil,false);o.CastShadow=false
	end
	local n=0
	for z=-20.6,20.2,1.35 do
		n=n+1
		flat(P(-8.9,Y+.01,z),P(8.9,Y+.01,z),.07)
		for _,x in ipairs({-5.6,-1.2,3.3,7})do
			local xx=x+((n%3)-1)*1.6
			if math.abs(xx)<8.6 then flat(P(xx,Y+.01,z-.6),P(xx,Y+.01,z+.6),.07) end
		end
	end
	-- man tau 2 ben + lan can trang con tien
	for _,sx in ipairs({-1,1})do
		local x=sx*9.55
		b("Hull",V(1,1.4,42.4),L(x,Y+.45,-.2),HULL,M.WoodPlanks)
		b("HullBand",V(1.04,.18,42.4),L(x,Y+.75,-.2),HULL_D,M.Wood,false)
		b("RailBase",V(.75,.3,41.6),L(x,Y+1.3,-.2),WHITE,M.SmoothPlastic)
		b("RailCap",V(.95,.38,41.8),L(x,Y+3,-.2),WHITE,M.SmoothPlastic)
		for z=-20.2,19.8,1.05 do
			cyl("Baluster",.17,1.4,L(x,Y+2.15,z),WHITE_D,M.SmoothPlastic,false)
			ball("BalusterBulb",.48,L(x,Y+2.05,z),WHITE,M.SmoothPlastic)
		end
		for _,z in ipairs({-20.6,-10.3,0,10.3,20.4})do
			b("RailPost",V(1.05,2.6,1.05),L(x,Y+2.05,z),WHITE,M.SmoothPlastic)
			cyl("RailPostCap",.62,.4,L(x,Y+3.45,z),WHITE,M.SmoothPlastic,false)
		end
	end
	-- duoi tau (cuoi san): man + lan can kin
	b("SternHull",V(18.2,1.4,.9),L(0,Y+.45,-21.45),HULL,M.WoodPlanks)
	b("SternRail",V(18.2,.38,.8),L(0,Y+3,-21.45),WHITE,M.SmoothPlastic)
	for x=-8.4,8.4,1.05 do
		cyl("Baluster",.17,1.4,L(x,Y+2.15,-21.45),WHITE_D,M.SmoothPlastic,false)
		ball("BalusterBulb",.48,L(x,Y+2.05,-21.45),WHITE,M.SmoothPlastic)
	end
	b("SternRailBase",V(18.2,.3,.6),L(0,Y+1.3,-21.45),WHITE,M.SmoothPlastic)
	-- mui tau (mat truoc): man go (khong va cham: loi vao) + bien so go 4 bulong
	local FZ=21.2
	b("BowHull",V(17.2,1.5,1.1),L(0,Y+.6,FZ),HULL,M.WoodPlanks,false)
	b("BowBand",V(17.24,.18,1.14),L(0,Y+.9,FZ),HULL_D,M.Wood,false)
	local plate=b("Number",V(3.8,1.6,.3),L(0,Y+.75,FZ+.62),WOOD,M.WoodPlanks,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	for _,x in ipairs({-1.55,1.55})do for _,y in ipairs({.2,1.3})do ball("Bolt",.26,L(x,Y+y,FZ+.8),BOLT,M.Metal) end end
	-- song xanh cuon bot trang o 2 goc mui
	for _,sx in ipairs({-1,1})do
		for i,w in ipairs({{7.6,1.5},{6.2,1.1},{9.1,1.2},{4.9,.8}})do
			local x=sx*w[1]
			ball("Wave",w[2]*1.6,L(x,Y+.15,FZ+.7)*CF(0,0,0),i%2==0 and WAVE_L or WAVE,M.SmoothPlastic)
			ball("WaveFoam",w[2]*.75,L(x-sx*.2,Y+w[2]*.55,FZ+.9),FOAM,M.SmoothPlastic)
		end
	end
	-- cot buom + xa ngang + buom soc do trang + co duoi nheo + day chang
	local MZ=-21
	cyl("Mast",.75,16,L(0,Y+8,MZ),WOOD,M.Wood)
	for _,y in ipairs({3.2,7.6,12.2})do cyl("MastRope",.85,.4,L(0,Y+y,MZ),ROPE,M.Fabric,false) end
	ball("MastTop",1.1,L(0,Y+16.3,MZ),GOLD,M.SmoothPlastic)
	local yard=L(0,Y+13,MZ+.3)
	b("Yard",V(14.5,.7,.7),yard,WOOD,M.Wood,false)
	for _,x in ipairs({-6.6,-3.3,3.3,6.6})do cyl("YardRope",.45,.3,yard*CF(x,0,0)*A(0,0,math.pi/2),ROPE,M.Fabric,false) end
	local SW,SH=13,8.4
	for i=0,6 do
		local w=SW/7
		b("Sail",V(w,SH,.16),L(-SW/2+w*(i+.5),Y+13-.4-SH/2,MZ+.75)*A(-.06,0,0),i%2==0 and SAIL or RED,M.Fabric,false)
	end
	local fl=L(.2,Y+15.4,MZ)
	b("Pennant",V(3.2,1.1,.1),fl*CF(1.7,0,0),RED,M.Fabric,false)
	for _,sx in ipairs({-1,1})do
		local top=(yard*CF(sx*7,0,0)).Position
		local foot=P(sx*9.4,Y+3.2,-17.2)
		segment(detail,"Shroud",top,foot,.18,ROPE,M.Fabric)
		segment(detail,"Shroud",(yard*CF(sx*5.2,0,0)).Position,P(sx*9.4,Y+3.2,-15.4),.18,ROPE,M.Fabric)
		for t=.2,.85,.13 do
			local a=top:Lerp(foot,t)
			local c=(yard*CF(sx*5.2,0,0)).Position:Lerp(P(sx*9.4,Y+3.2,-15.4),t)
			segment(detail,"Ratline",a,c,.12,ROPE,M.Fabric)
		end
	end
	-- 2 chau quyt trong thung go
	local function tangerine(x,z)
		cyl("TreePot",1.2,1.6,L(x,Y+.8,z),WOOD_L,M.WoodPlanks)
		for _,y in ipairs({.3,1.3})do cyl("PotBand",1.24,.16,L(x,Y+y,z),METAL,M.Metal,false) end
		cyl("TreeStem",.22,1.4,L(x,Y+2.1,z),hex("6B4226"),M.Wood,false)
		local top=L(x,Y+3.6,z)
		ball("Leaves",2.9,top,LEAF,M.Grass)
		for i=0,4 do local a=i*1.26 ball("Leaves",1.6,top*CF(math.cos(a)*1.05,(i%2)*.4-.1,math.sin(a)*1.05),i%2==0 and LEAF_D or LEAF,M.Grass) end
		for i=0,8 do
			local a=i*.7;local yy=((i%3)-1)*.65
			ball("Tangerine",.5,top*CF(math.cos(a)*1.45,yy,math.sin(a)*1.45),ORANGE,M.SmoothPlastic)
		end
	end
	tangerine(-6.4,-18.6)
	tangerine(6.4,-18.6)
	-- thung go, thung hang, cuon day, khau phao
	local function barrel(x,z,h)
		cyl("Barrel",.8,h,L(x,Y+h/2,z),WOOD_L,M.WoodPlanks)
		for _,y in ipairs({h*.18,h*.82})do cyl("BarrelBand",.84,.14,L(x,Y+y,z),METAL,M.Metal,false) end
	end
	barrel(-7.6,-13.6,1.7);barrel(-7.8,-11.8,1.4);barrel(7.7,12.5,1.5)
	b("Crate",V(1.9,1.9,1.9),L(7.4,Y+.95,-14.2)*A(0,.15,0),WOOD_L,M.WoodPlanks)
	for _,r in ipairs({.78,-.78})do b("CrateBrace",V(.2,2.5,.08),L(7.4,Y+.95,-14.2)*A(0,.15,0)*CF(0,0,.97)*A(0,0,r),WOOD,M.Wood,false) end
	ring(detail,"RopeCoil",L(7.2,Y+.18,-2.5),.85,.32,ROPE,M.Fabric)
	ring(detail,"RopeCoil",L(7.2,Y+.45,-2.5),.6,.3,ROPE,M.Fabric)
	local cc=L(8,Y,-8)
	b("CannonCarriage",V(1.7,.7,1.4),cc*CF(0,.55,0),WOOD,M.WoodPlanks)
	for _,dz in ipairs({-.6,.6})do cyl("CannonWheel",.42,.25,cc*CF(0,.42,dz)*A(math.pi/2,0,0),hex("6B4226"),M.Wood,false) end
	local barrelCF=cc*CF(.4,1.25,0)*A(0,0,-math.pi/2+.12) -- truc Y cua barrelCF huong ra ngoai man (+X)
	cyl("Cannon",.42,2.6,barrelCF,METAL,M.Metal,false)
	cyl("CannonMuzzle",.5,.35,barrelCF*CF(0,1.3,0),hex("44474C"),M.Metal,false)
	ball("CannonBack",.8,barrelCF*CF(0,-1.3,0),METAL,M.Metal)
end

-- Theme "WisteriaNight" = san 04 Demon Slayer (docs/reference/anime_stations/04_demonslayer_wisteria.png):
-- nen reu toi, loi da tron giua san, canh hoa tim roi, hang rao go nau do 2 ben, den da phat sang cam,
-- cong go do (2 cot + 2 xa, khong bien chu) sau hinh nom, cay than xoan tan hoa tu dang ru xuong.
local function buildWisteriaNight(model,detail,s,L,P,slotIndex)
	local hex=Color3.fromHex
	local MOSS_L,STONE,STONE_D=hex("4D6B45"),hex("A3A1B0"),hex("7D7B91")
	local WOOD,WOOD_D,WOOD_L,BOLT=hex("7A3C36"),hex("5A2B2A"),hex("8E4A42"),hex("C9C3D0")
	local LANT,LANT_D,GLOW=hex("928FA2"),hex("6E6B80"),hex("FFC65A")
	local PETAL,PETAL_L=hex("B77BE0"),hex("D7A6F2")
	local WIST,WIST_L,WIST_D,LEAF,TRUNK=hex("A064DC"),hex("C995F2"),hex("7A48BE"),hex("4F8F45"),hex("4A2E33")
	local TORII,TORII_TOP,TORII_BASE=hex("D63A2E"),hex("3A3550"),hex("2E2A3A")
	local ROCK,FERN=hex("8E8C99"),hex("5FA84A")
	local k=animeKit(detail,L);local b,ball,cyl=k.b,k.ball,k.cyl
	local rng=Random.new(4)
	local Y=.5
	k.pad(model,hex("3B3A40"),hex("F0B84E"),BOLT)
	-- mang reu sang
	for _,q in ipairs({{-5.5,6,5,4,.3},{5.8,-3,4.5,5,-.4},{-4.5,-12,4,3.5,.8},{6,10.5,3.5,3,.2}})do
		k.patch("Moss",q[1],q[2],q[3],q[4],q[5],MOSS_L,M.Grass)
	end
	-- loi da tron giua san (tu truoc pad toi cong)
	local i=0
	for z=10.6,-15.4,-2.75 do
		i=i+1
		local r=rng:NextNumber(1.45,1.8)
		local o=cyl("SteppingStone",r,.22,L(((i%3)-1)*.45,Y+.08,z),i%2==0 and STONE or STONE_D,M.Slate)
		o.CastShadow=false
	end
	-- canh hoa roi
	for _=1,46 do
		local x,z=rng:NextNumber(-8.8,8.8),rng:NextNumber(-20,20)
		if not(math.abs(x)<3.3 and z>12.8 and z<19.6) then
			local o=b("Petal",V(.55,.03,.38),L(x,Y+.02,z)*A(0,rng:NextNumber(0,math.pi),0),rng:NextNumber()<.5 and PETAL or PETAL_L,M.SmoothPlastic,false)
			o.CastShadow=false
		end
	end
	-- hang rao go 2 ben: 2 thanh ngang + cot vuong co mu
	for _,sx in ipairs({-1,1})do
		b("FenceRail",V(.35,.4,40.8),L(sx*9.85,Y+1.55,-.6),WOOD_L,M.WoodPlanks)
		b("FenceRail",V(.35,.35,40.8),L(sx*9.85,Y+.75,-.6),WOOD_D,M.WoodPlanks)
		for z=-20.4,19.6,3.3 do
			b("FencePost",V(.8,2.3,.8),L(sx*9.75,Y+1.15,z),WOOD,M.WoodPlanks)
			b("FenceCap",V(1,.3,1),L(sx*9.75,Y+2.42,z),WOOD_D,M.Wood,false)
		end
	end
	-- den da: de, than, hop den sang (Neon + PointLight), mai 2 tang, num
	local function lantern(x,z,sc)
		sc=sc or 1
		local c=L(x,Y,z)
		b("LanternBase",V(1.6,.35,1.6)*sc,c*CF(0,.18*sc,0),LANT_D,M.Slate)
		b("LanternPillar",V(.8,1.7,.8)*sc,c*CF(0,1.2*sc,0),LANT,M.Slate)
		b("LanternShelf",V(1.5,.25,1.5)*sc,c*CF(0,2.15*sc,0),LANT_D,M.Slate)
		local g=b("LanternGlow",V(1.05,1,1.05)*sc,c*CF(0,2.75*sc,0),GLOW,M.Neon,false)
		for _,r in ipairs({0,math.pi/2})do b("LanternFrame",V(1.12,.12,.12)*sc,c*CF(0,2.75*sc,0)*A(0,r,0),WOOD_D,M.Wood,false) end
		for _,r in ipairs({0,math.pi/2})do b("LanternFrame",V(.12,1,1.12)*sc,c*CF(0,2.75*sc,0)*A(0,r,0),WOOD_D,M.Wood,false) end
		b("LanternRoof",V(2,.3,2)*sc,c*CF(0,3.38*sc,0),LANT_D,M.Slate,false)
		b("LanternRoof2",V(1.3,.3,1.3)*sc,c*CF(0,3.65*sc,0),LANT,M.Slate,false)
		ball("LanternKnob",.55*sc,c*CF(0,3.98*sc,0),LANT,M.Slate)
		local l=Instance.new("PointLight");l.Color=GLOW;l.Range=11;l.Brightness=1.4;l.Shadows=false;l.Parent=g
	end
	lantern(-7.3,9.5);lantern(7.3,9.5);lantern(-7.4,-5.5);lantern(7.4,-5.5);lantern(-5.4,-16.6,1.15);lantern(5.4,-16.6,1.15)
	-- cong go do sau hinh nom (khong bien chu)
	local GZ=-20.9
	for _,sx in ipairs({-1,1})do
		cyl("GatePost",.55,8.7,L(sx*3.7,Y+4.35,GZ),TORII,M.SmoothPlastic)
		cyl("GateBase",.7,.9,L(sx*3.7,Y+.45,GZ),TORII_BASE,M.Slate)
		b("GateTopTip",V(1.4,.45,1.15),L(sx*5.45,Y+9.45,GZ)*A(0,0,sx*.2),TORII_TOP,M.SmoothPlastic,false)
	end
	b("GateTop",V(10,.7,1.15),L(0,Y+9.15,GZ),TORII_TOP,M.SmoothPlastic,false)
	b("GateBeam",V(9.6,.6,.95),L(0,Y+8.5,GZ),TORII,M.SmoothPlastic,false)
	b("GateTie",V(9.4,.5,.7),L(0,Y+7,GZ),TORII,M.SmoothPlastic,false)
	b("GateStrut",V(.55,1,.6),L(0,Y+7.75,GZ),TORII,M.SmoothPlastic,false)
	b("BackGround",V(20.3,.3,3.6),L(0,.35,-23.5),hex("2F3D36"),M.Grass)
	-- cay tu dang: than xoan (cac doan nghieng) + tan la + chum hoa ru xuong
	local function wisteria(x,z,h,R,n)
		local pts={P(x,Y,z),P(x+R*.12,Y+h*.35,z+.3),P(x-R*.1,Y+h*.7,z-.2),P(x,Y+h,z)}
		for j=1,3 do segment(detail,"WisteriaTrunk",pts[j],pts[j+1],1.25-j*.18,TRUNK,M.Wood) end
		for _,a in ipairs({-1,1})do segment(detail,"WisteriaBranch",pts[3],pts[3]+Vector3.new(0,h*.18,0)+(L(a*R*.55,0,0).Position-L(0,0,0).Position),.5,TRUNK,M.Wood) end
		local top=L(x,Y+h,z)
		ball("WisteriaLeaves",R*1.1,top*CF(0,.6,0),LEAF,M.Grass)
		for j=0,4 do local a=j*1.26 ball("WisteriaLeaves",R*.6,top*CF(math.cos(a)*R*.55,.9,math.sin(a)*R*.55),LEAF,M.Grass) end
		for j=0,5 do local a=j*1.05+.4 ball("WisteriaBloom",R*.7,top*CF(math.cos(a)*R*.5,.1,math.sin(a)*R*.5),j%2==0 and WIST or WIST_D,M.SmoothPlastic) end
		for j=0,n-1 do
			local a=j*(2*math.pi/n)+rng:NextNumber(-.2,.2)
			local rr=R*rng:NextNumber(.55,.95)
			local yy=-.2
			local len=rng:NextInteger(3,5)
			for q=1,len do
				local d=1.35-(q-1)*.22
				ball("WisteriaDrop",d,top*CF(math.cos(a)*rr,yy,math.sin(a)*rr),q==len and WIST_L or (q%2==0 and WIST_L or WIST),M.SmoothPlastic)
				yy=yy-d*.72
			end
		end
	end
	wisteria(-6.6,-21.4,8.6,3.6,13);wisteria(6.6,-21.6,9.2,3.6,13)
	wisteria(-8.2,-9.6,7,2.5,9);wisteria(8.2,1.5,6.8,2.5,9)
	-- da reu + duong xi
	for _,r in ipairs({{-8,-15,1.7},{7.9,-12.6,1.5},{6.6,13.4,1.3},{-8.3,2.3,1.2}})do
		ball("Rock",r[3]*1.6,L(r[1],Y+r[3]*.35,r[2])*A(0,rng:NextNumber(0,3),0),ROCK,M.Slate)
		ball("RockMoss",r[3]*1.05,L(r[1]-.15,Y+r[3]*.85,r[2]-.1),MOSS_L,M.Grass)
	end
	for _,f in ipairs({{-4.6,11.6},{4.4,12},{-7.2,-1.5},{3.6,-9.5},{-2.6,-18.2},{2.9,-17.6}})do
		for j=0,4 do
			b("Fern",V(.18,.06,1.3),L(f[1],Y+.4,f[2])*A(0,j*1.26,0)*CF(0,0,.55)*A(.6,0,0),FERN,M.Grass,false)
		end
	end
	-- mat truoc: dam go + 2 tru goc bat bulong + bien so go
	local FZ=21.15
	b("FrontBeam",V(16.6,1.45,1.2),L(0,Y+.72,FZ),WOOD,M.WoodPlanks,false)
	b("FrontBeamLine",V(16.6,.08,1.22),L(0,Y+.75,FZ),WOOD_D,M.Wood,false)
	local plate=b("Number",V(3.8,1.5,.3),L(0,Y+.78,FZ+.68),WOOD_D,M.WoodPlanks,false)
	label(plate,string.format("%02d",slotIndex or s.Id),Enum.NormalId.Back,s.Paint)
	for _,x in ipairs({-1.55,1.55})do for _,y in ipairs({.3,1.25})do ball("Bolt",.24,L(x,Y+y,FZ+.86),BOLT,M.Metal) end end
	for _,sx in ipairs({-1,1})do
		local x=sx*9.25
		b("CornerPost",V(1.9,2,1.9),L(x,Y+1,20.85),WOOD_L,M.WoodPlanks)
		for _,y in ipairs({.55,1.45})do ball("Bolt",.24,L(x+sx*-.55,Y+y,21.82),BOLT,M.Metal);ball("Bolt",.24,L(x+sx*.55,Y+y,21.82),BOLT,M.Metal) end
	end
end

return {
	Namek = buildNamek,
	LeafForest = buildLeafForest,
	PirateDeck = buildPirateDeck,
	WisteriaNight = buildWisteriaNight,
}
