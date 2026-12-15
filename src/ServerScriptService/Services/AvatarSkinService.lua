-- Cosmetic only: per-limb visuals follow the player's existing R15 body.
-- Never replace their Humanoid, root, controls, physics sizes or movement values.
local RS=game:GetService('ReplicatedStorage')
local Look=require(RS.Shared.BallerLook)
local Rig=require(RS.Shared.BallerR15)
local Skin={};local states={}
local NAMES={'Head','UpperTorso','LowerTorso','LeftUpperArm','LeftLowerArm','LeftHand','RightUpperArm','RightLowerArm','RightHand','LeftUpperLeg','LeftLowerLeg','LeftFoot','RightUpperLeg','RightLowerLeg','RightFoot'}
local function multiply(a,b)return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z)end
function Skin.Clear(player)
 local s=states[player];if not s then return end
 if s.connection then s.connection:Disconnect()end
 for o,old in pairs(s.old)do if o.Parent then o.Transparency=old end end
 if s.folder then s.folder:Destroy()end;states[player]=nil
end
function Skin.Apply(player,record)
 local char=player.Character;local humanoid=char and char:FindFirstChildOfClass('Humanoid')
 if not humanoid or humanoid.Health<=0 then return false,'no_character'end
 if humanoid.RigType~=Enum.HumanoidRigType.R15 then return false,'r15_required'end
 local source=Rig.Build(Look.Spec(record));if not source then return false,'model_unavailable'end
 local anchors={}
 for _,name in ipairs(NAMES)do
  local a=source:FindFirstChild(name);local b=char:FindFirstChild(name)
  if a and b and a:IsA('BasePart') and b:IsA('BasePart')then anchors[#anchors+1]={source=a,target=b}end
 end
 if #anchors<15 then source:Destroy();return false,'model_unavailable'end
 local folder=Instance.new('Model');folder.Name='EquippedAnimeSkin';local count=0
 for _,p in ipairs(source:GetDescendants())do
  if p:IsA('BasePart') and p.Name~='HumanoidRootPart' then
   local nearest,distance
   for _,a in ipairs(anchors)do local d=(p.Position-a.source.Position).Magnitude;if not distance or d<distance then nearest,distance=a,d end end
   if nearest then
    local copy=p:Clone()
    for _,o in ipairs(copy:GetDescendants())do
     if o:IsA('BasePart') or o:IsA('JointInstance') or o:IsA('Constraint') or o:IsA('Script') or o:IsA('LocalScript') or o:IsA('BillboardGui') or o:IsA('ParticleEmitter') or o:IsA('Trail') or o:IsA('Beam')then o:Destroy()end
    end
    local a,b=nearest.source,nearest.target;local ratio=Vector3.new(b.Size.X/a.Size.X,b.Size.Y/a.Size.Y,b.Size.Z/a.Size.Z)
    local localCF=a.CFrame:ToObjectSpace(p.CFrame)
    copy.Size=multiply(p.Size,ratio)
    copy.CFrame=b.CFrame*CFrame.fromMatrix(multiply(localCF.Position,ratio),localCF.RightVector,localCF.UpVector,-localCF.LookVector)
    copy.Anchored=false;copy.Massless=true;copy.CanCollide=false;copy.CanTouch=false;copy.CanQuery=false;copy.Parent=folder
    local weld=Instance.new('WeldConstraint');weld.Part0=b;weld.Part1=copy;weld.Parent=copy;count=count+1
   end
  end
 end
 -- Keep the source R15 Humanoid and classic clothing together with its visual
 -- body parts: Shirt/Pants textures are rendered by this cosmetic model.
 for _,o in ipairs(source:GetChildren())do
  if o:IsA('Shirt') or o:IsA('Pants') or o:IsA('ShirtGraphic') or o:IsA('Humanoid')then
   local c=o:Clone()
   if c:IsA('Humanoid')then
    c.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;c.RequiresNeck=false;c.BreakJointsOnDeath=false
    c.AutomaticScalingEnabled=false;pcall(function()c.EvaluateStateMachine=false end)
    local animator=c:FindFirstChildOfClass('Animator');if animator then animator:Destroy()end
   end
   c.Parent=folder
  end
 end
 source:Destroy()
 if count<15 then folder:Destroy();return false,'model_unavailable'end
 if player.Character~=char then folder:Destroy();return false,'no_character'end
 Skin.Clear(player);folder.Parent=char
 local s={folder=folder,old={}};states[player]=s
 local function hide(o)
  if o:IsDescendantOf(folder) or o.Name=='HumanoidRootPart'then return end
  if o:IsA('BasePart') or o:IsA('Decal') or o:IsA('Texture')then s.old[o]=o.Transparency;o.Transparency=1 end
 end
 for _,o in ipairs(char:GetDescendants())do hide(o)end
 s.connection=char.DescendantAdded:Connect(hide)
 return true
end
return Skin
