from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2] / 'assets/exports/DuckBaller_v2'
OUT.mkdir(parents=True, exist_ok=True)
COLORS = {'yellow':'#FFE02B','wing':'#FFE43B','orange':'#ED810C','bill':'#FF900D',
          'mouth':'#A83112','cheek':'#FFE874','black':'#171D17','white':'#FFF5D0','sole':'#D9760D'}
im=Image.new('RGB',(1024,1024),COLORS['yellow'])
d=ImageDraw.Draw(im)
def text_center(text, y, size, color, x=256, stroke=0):
    font=ImageFont.truetype('C:/Windows/Fonts/impact.ttf',size)
    d.text((x,y),text,font=font,fill=color,anchor='mt',stroke_width=stroke,stroke_fill='#C87413')
for x in (0,512):
    d.rectangle((x,0,x+511,511), fill=COLORS['yellow'])
    # Shoulder straps and armholes have orange binding and an ivory inner edge.
    for side in (0,1):
        pts=[(x+side*512,0),(x+side*512,335),(x+(36 if side==0 else 476),380),
             (x+(62 if side==0 else 450),350),(x+(38 if side==0 else 474),310),(x+(38 if side==0 else 474),0)]
        d.polygon(pts,fill=COLORS['orange'])
        xx=x+(38 if side==0 else 474)
        d.line([(xx,0),(xx,310),(x+(62 if side==0 else 450),350),(x+(36 if side==0 else 476),380)],fill=COLORS['white'],width=13)
    d.rectangle((x,485,x+511,511),fill=COLORS['orange'])
    d.polygon([(x+115,0),(x+256,140),(x+397,0)],fill=COLORS['orange'])
    d.polygon([(x+145,0),(x+256,111),(x+367,0)],fill=COLORS['white'])
    d.polygon([(x+173,0),(x+256,80),(x+339,0)],fill=COLORS['yellow'])
text_center('WADDLERS',170,65,COLORS['orange'])
text_center('1',266,195,COLORS['orange'],stroke=3)
text_center('WADDLE',170,65,COLORS['orange'],x=768)
text_center('1',266,195,COLORS['orange'],x=768,stroke=3)
for i,(name,col) in enumerate(COLORS.items()):
    d.rectangle((i*100,600,i*100+95,790),fill=col)
im.save(OUT/'Duck_Atlas.png')
print(OUT/'Duck_Atlas.png')
