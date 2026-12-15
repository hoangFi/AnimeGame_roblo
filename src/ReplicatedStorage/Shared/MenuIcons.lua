-- Small vector icon set. No asset upload or external image dependency.
local Icons={}
local paths={
 shop={{{.22,.35},{.78,.35},{.83,.85},{.17,.85},{.22,.35}},{{.35,.35},{.35,.2},{.65,.2},{.65,.35}}},
 inventory={{{.25,.3},{.75,.3},{.8,.85},{.2,.85},{.25,.3}},{{.38,.3},{.38,.16},{.62,.16},{.62,.3}},{{.35,.56},{.65,.56},{.65,.75},{.35,.75},{.35,.56}}},
 index={{{.5,.25},{.2,.15},{.15,.75},{.5,.85},{.85,.75},{.8,.15},{.5,.25},{.5,.85}}},
 trophy={{{.3,.15},{.7,.15},{.68,.48},{.5,.62},{.32,.48},{.3,.15}},{{.3,.25},{.13,.25},{.15,.45},{.34,.5}},{{.7,.25},{.87,.25},{.85,.45},{.66,.5}},{{.5,.62},{.5,.83}},{{.3,.85},{.7,.85}}},
 profile={{{.36,.17},{.64,.17},{.7,.35},{.62,.48},{.38,.48},{.3,.35},{.36,.17}},{{.15,.85},{.2,.65},{.38,.56},{.62,.56},{.8,.65},{.85,.85}}},
 code={{{.16,.25},{.84,.25},{.84,.42},{.75,.5},{.84,.58},{.84,.75},{.16,.75},{.16,.58},{.25,.5},{.16,.42},{.16,.25}},{{.58,.36},{.42,.64}}},
 skin={{{.35,.17},{.43,.27},{.57,.27},{.65,.17},{.9,.35},{.76,.53},{.67,.47},{.67,.85},{.33,.85},{.33,.47},{.24,.53},{.1,.35},{.35,.17}}},
 cash={{{.15,.3},{.85,.3},{.85,.72},{.15,.72},{.15,.3}},{{.5,.39},{.5,.63}},{{.4,.46},{.6,.46}},{{.4,.56},{.6,.56}}},
 close={{{.25,.25},{.75,.75}},{{.75,.25},{.25,.75}}},
 ball={{{.5,.1},{.78,.22},{.9,.5},{.78,.78},{.5,.9},{.22,.78},{.1,.5},{.22,.22},{.5,.1}},{{.1,.5},{.9,.5}},{{.5,.1},{.5,.9}},{{.22,.22},{.37,.5},{.22,.78}},{{.78,.22},{.63,.5},{.78,.78}}},
}
Icons.Paths=paths
function Icons.Draw(parent,name,size,color,x,y)
 local root=Instance.new('Frame');root.Name='Icon_'..name;root.BackgroundTransparency=1;root.Size=UDim2.fromOffset(size,size);root.Position=UDim2.fromOffset(x or 0,y or 0);root.Parent=parent
 for _,path in ipairs(paths[name] or paths.ball)do for i=2,#path do
  local a,b=path[i-1],path[i];local dx,dy=(b[1]-a[1])*size,(b[2]-a[2])*size
  local line=Instance.new('Frame');line.BorderSizePixel=0;line.BackgroundColor3=color;line.AnchorPoint=Vector2.new(.5,.5)
  line.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),2);line.Position=UDim2.fromOffset((a[1]+b[1])*size/2,(a[2]+b[2])*size/2);line.Rotation=math.deg(math.atan2(dy,dx));line.Parent=root
  local c=Instance.new('UICorner');c.CornerRadius=UDim.new(1,0);c.Parent=line
 end end
 return root
end
return Icons
