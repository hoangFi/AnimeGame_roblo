"""Procedural palette/fabric/wood/latte atlas for the ten approved coach models."""
from pathlib import Path
import json
import math
import random
from PIL import Image, ImageDraw
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/MemeCoaches_10'
(OUT/'textures').mkdir(parents=True,exist_ok=True)
COLORS={
 'white':'#FFF7E5','cream':'#EADDC1','black':'#1D2024','charcoal':'#33353E','silver':'#BEC4C7','gold':'#EAB83C',
 'yellow':'#F3C938','banana_light':'#FFE37C','banana_dark':'#C69422','fur':'#754928','fur_light':'#9D693A','tan':'#DFA66B',
 'green':'#477D3B','green_dark':'#2E5030','green_light':'#82A84D','purple':'#704079','purple_dark':'#4F2B59',
 'navy':'#293C61','blue':'#3C80BA','shark':'#6788AC','shark_dark':'#3C5C82','shark_white':'#E2E1D7',
 'orange':'#DF792E','orange_dark':'#AB532A','pink':'#EEA2B8','pink_dark':'#CB7595','red':'#A6484D','red_dark':'#76313B',
 'coffee':'#79492A','latte':'#BD8959','cup':'#F0DFBD','teal':'#2D8F94','wood':'#B57C37','wood_light':'#D7A557',
 'wood_dark':'#79502B','leaf':'#578435','leaf_light':'#86A943','leaf_dark':'#3D642F','cactus':'#65943B','cactus_dark':'#3D702E',
 'cactus_light':'#9BB257','mouth':'#622728','tongue':'#BD6C67','teeth':'#FFF3C9','leather':'#81572E','leather_dark':'#533B2A',
 'paper':'#F8E8C8','sole':'#C8BBA3','blush':'#DE9784','olive':'#71883E','olive_dark':'#4F672E','sweat_blue':'#37699D',
 'cream_stripe':'#F4E7CF','cuff':'#A46B36','sky':'#8BBBE2','gray':'#80878B'}
im=Image.new('RGB',(1024,1024),'#FFF7E5');draw=ImageDraw.Draw(im)
rng=random.Random(20261203)
for i,(name,col) in enumerate(COLORS.items()):
 x,y=i%8*64,i//8*64
 draw.rectangle((x,y,x+63,y+63),fill=col)
 r,g,b=tuple(int(col[j:j+2],16) for j in (1,3,5))
 # Very restrained weave, so UV tiles also work as solid-color swatches.
 for py in range(y+3,y+61,3):
  for px in range(x+3,x+61,3):
   n=rng.randint(-3,3);draw.point((px,py),fill=tuple(max(0,min(255,c+n)) for c in (r,g,b)))
# Continuous warm vertical grain panel, upper-right quarter.
draw.rectangle((512,0,1023,511),fill=COLORS['wood'])
for i in range(68):
 x=512+i*7.6+rng.uniform(-2,2)
 pts=[(x+math.sin(j*.3+i)*2.5,j*8) for j in range(65)]
 draw.line(pts,fill=('#95602B' if i%3 else '#D09B50'),width=1 if i%4 else 2)
for cx,cy in ((600,140),(850,350),(950,90)):
 for w in (8,15,23):draw.ellipse((cx-w,cy-w*2,cx+w,cy+w*2),outline='#9B692E',width=2)
# Coffee surface with stylized latte art, bottom-left quarter.
draw.rectangle((0,512,511,1023),fill=COLORS['coffee'])
draw.ellipse((8,520,504,1016),fill=COLORS['latte'],outline='#D7AC75',width=12)
for i in range(6):
 w=170-i*23;y=720+i*23
 draw.ellipse((256-w,y-35,256+w,y+35),fill='#F2DFC0')
draw.polygon([(256,930),(147,750),(256,815),(365,750)],fill='#F2DFC0')
# End-grain panel, bottom-right quarter.
draw.rectangle((512,512,1023,1023),fill=COLORS['wood_light'])
for r in range(20,270,23):
 draw.ellipse((768-r,768-r,768+r,768+r),outline='#A87435',width=3)
im.save(OUT/'textures/CoachAtlas.png')
(OUT/'textures/Palette.json').write_text(json.dumps({'colors':COLORS,'slots':list(COLORS)},indent=2))
print('COACH_ATLAS_READY')
