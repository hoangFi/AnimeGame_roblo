"""Inspect the replacement closed root-foot meshes and render a close view."""
import bpy,json
from pathlib import Path
from mathutils import Vector
OUT=Path(__file__).resolve().parents[2]/'assets/exports/MemeCoaches_Blocky'
folder=OUT/'08_TreeBeard'
bpy.ops.wm.open_mainfile(filepath=str(folder/'08_TreeBeard.blend'))
obj=bpy.data.objects['08_TreeBeard_Body'];result={}
for side in ('Left','Right'):
 vg=obj.vertex_groups[side+'Foot']
 ids={v.index for v in obj.data.vertices if any(g.group==vg.index and g.weight>0 for g in v.groups)}
 faces=[p for p in obj.data.polygons if all(i in ids for i in p.vertices)]
 edges={};adj={i:set() for i in ids}
 for p in faces:
  indices=list(p.vertices)
  for a,b in zip(indices,indices[1:]+indices[:1]):
   e=tuple(sorted((a,b)));edges[e]=edges.get(e,0)+1;adj[a].add(b);adj[b].add(a)
 assert len(ids)==80 and all(count==2 for count in edges.values()),(side,'root foot not closed')
 visited=set();queue=[next(iter(ids))]
 while queue:
  i=queue.pop()
  if i not in visited:visited.add(i);queue.extend(adj[i]-visited)
 assert visited==ids,(side,'detached root geometry')
 assert abs(min(obj.data.vertices[i].co.z for i in ids)-.025)<1e-5
 result[side]={'singleConnectedSurface':True,'closedMesh':True,'vertices':len(ids),'floorZ':.025}
(folder/'Feet_Validation.json').write_text(json.dumps(result,indent=2))
camera=bpy.context.scene.camera;camera.data.ortho_scale=3.4
camera.location=(2.6,-7,2.8);camera.rotation_euler=(Vector((0,-.28,.48))-camera.location).to_track_quat('-Z','Y').to_euler()
scene=bpy.context.scene;scene.render.resolution_x=1000;scene.render.resolution_y=650
scene.render.filepath=str(folder/'Preview_Feet_Fixed.png');bpy.ops.render.render(write_still=True)
print('ROOT_FEET_VALIDATED',json.dumps(result))
