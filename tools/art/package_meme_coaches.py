"""Compose an honest contact sheet from actual mesh renders; package import assets."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json,zipfile,os
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/MemeCoaches_10'
if os.environ.get('COACH_ASSET_DIR'):OUT=Path(os.environ['COACH_ASSET_DIR'])
entries=json.loads((OUT/'Manifest.json').read_text())
fontpath='C:/Windows/Fonts/arialbd.ttf'
font=ImageFont.truetype(fontpath,23);small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',17)
sheet=Image.new('RGB',(1800,1040),'#d7e8f8');draw=ImageDraw.Draw(sheet)
draw.text((32,18),'MEME COACHES / 10 RIGGED NPC MODELS',font=font,fill='#19324d')
draw.text((32,51),'Actual Blender mesh renders • FBX + glTF + packed .blend • Custom NPC rigs',font=small,fill='#415872')
for i,e in enumerate(entries):
 x=(i%5)*360;y=90+(i//5)*470
 im=Image.open(OUT/e['key']/'Preview_ThreeQuarter.png').convert('RGB');im.thumbnail((350,400))
 sheet.paste(im,(x+5,y));draw.text((x+14,y+405),f"{e['id']:02d}  {e['name']}",font=small,fill='#19324d')
 draw.text((x+14,y+430),f"{e['triangles']:,} tris / {e['bones']} bones",font=small,fill='#415872')
sheet.save(OUT/'Coach_Lineup_3D.png')
readme='''# Meme Coaches — 10 original procedural NPC models

These are actual meshes reconstructed from the approved concept sheet. The
low-poly game models simplify the painted concept details; see real renders.
The Blocky edition follows the approved Banana Gorilla blocky prototype,
with continuous bent arm meshes and blended elbow/knee skin weights.

Open MemeCoaches_All10.blend to inspect the entire cast together.

Each numbered folder contains:
- *_Rigged.fbx: skinned mesh with embedded texture, for Roblox 3D Importer.
- *.gltf + *.bin + CoachAtlas.png: portable alternative export.
- *.blend: editable geometry, custom skeleton, packed texture, preview lights.
- Preview_Front / ThreeQuarter / Back.png: actual unretouched mesh renders.

The shared 1024x1024 atlas is in textures/. Palette.json lists swatches.
Blender coordinates are Z-up, front -Y. Models are roughly 6–7 studs tall.
These are custom skinned NPC rigs, not standard R15 avatars. Animation must
target their bones; do not assume default Roblox character animations work.
The wooden log's face follows UpperTorso so the log stays continuous.
Tail, Propeller and Trunk are extra bones on the relevant models.
No animation clips or gameplay/shop scripts are included in this asset pack.

Roblox import:
1. Open a separate test place and choose 3D Importer / Import 3D.
2. Select one numbered *_Rigged.fbx. Import the skeleton and textures.
3. Inspect scale, orientation and bone movement before publishing assets.
4. Put an imported NPC model in ServerStorage, then connect it to your Coach
   shop code after its mesh/texture assets have been uploaded to Roblox.
5. For custom NPC animations use an AnimationController with Animator and
   author animations against the imported skeleton in Animation Editor.

Validation.json records independent FBX and glTF reimport, topology counts,
UV/texture/weights checks and actual pose-deformation checks for every
weighted bone. Roblox Studio import/runtime has NOT been tested because
Studio sign-in is unavailable. Existing plot/game scripts were not replaced.

Source generators: tools/art/coach_atlas.py, coach_geometry.py,
coach_soft_geometry.py, build_meme_coaches.py, build_meme_coaches_v2.py,
build_meme_coaches_blocky.py, verify_meme_coaches.py, package_meme_coaches.py.
'''
(OUT/'README.md').write_text(readme,encoding='utf-8')
archive=OUT.parent/(OUT.name+'_RobloxAssets.zip')
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
 for f in OUT.rglob('*'):
  if f.is_file() and not f.name.endswith('.blend1'):z.write(f,f.relative_to(OUT.parent))
print('COACH_PACKAGE_READY',archive,archive.stat().st_size)
