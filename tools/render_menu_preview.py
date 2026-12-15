"""Rasterize the exported native GUI tree for visual review; not a Studio capture."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json, math
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'docs/ui/menu-v2'
FONTS=Path('C:/Windows/Fonts')
def font(size,bold=False):
    return ImageFont.truetype(str(FONTS/('segoeuib.ttf' if bold else 'segoeui.ttf')),max(1,round(size)))
def rgb(c):return tuple(round(c.get(k,0)*255) for k in ('R','G','B'))
def dim(v,p):return v.get('Scale',0)*p+v.get('Offset',0)
def rect(o,area):
    x,y,pw,ph=area;s=o.get('Size',{'X':{},'Y':{}});p=o.get('Position',{'X':{},'Y':{}})
    w,h=dim(s['X'],pw),dim(s['Y'],ph);a=o.get('AnchorPoint',{})
    return x+dim(p['X'],pw)-a.get('X',0)*w,y+dim(p['Y'],ph)-a.get('Y',0)*h,w,h

def paint(canvas,o,area):
    kind=o['ClassName']
    if kind in ['UICorner','UIPadding','UISizeConstraint']:return
    x,y,w,h=rect(o,area)
    if w<=0 or h<=0:return
    layer=Image.new('RGBA',canvas.size);d=ImageDraw.Draw(layer)
    alpha=round(255*(1-o.get('BackgroundTransparency',0)))
    color=rgb(o.get('BackgroundColor3',{}))
    radius=next((c.get('CornerRadius',{}).get('Offset',0) for c in o['children'] if c['ClassName']=='UICorner'),0)
    if alpha:
        if o.get('Rotation'):
            angle=math.radians(o['Rotation']);dx=math.cos(angle)*w/2;dy=math.sin(angle)*w/2
            d.line((x+w/2-dx,y+h/2-dy,x+w/2+dx,y+h/2+dy),fill=(*color,alpha),width=max(1,round(h)))
        else:d.rounded_rectangle((x,y,x+w,y+h),radius=radius,fill=(*color,alpha))
    text=o.get('Text','')
    if text:
        f=font(o.get('TextSize',14),'Bold' in o.get('Font',''));padding=12 if kind=='TextBox' else 0
        available=max(0,w-2*padding)
        if d.textlength(text,font=f)>available:
            while text and d.textlength(text+'…',font=f)>available:text=text[:-1]
            text+='…'
        tw=d.textlength(text,font=f);align=o.get('TextXAlignment','Center')
        tx=x+padding if 'Left' in align else x+w-tw if 'Right' in align else x+(w-tw)/2
        bbox=d.textbbox((0,0),text,font=f);ty=y+(h-(bbox[3]-bbox[1]))/2-bbox[1]
        d.text((tx,ty),text,font=f,fill=(*rgb(o.get('TextColor3',{})),255))
    if kind=='ImageLabel':
        d.ellipse((x+16,y+7,x+w-16,y+43),fill='#9baec1');d.rounded_rectangle((x+7,y+43,x+w-7,y+h-4),radius=18,fill='#9baec1')
    if kind=='ViewportFrame':
        d.text((x+14,y+14),'3D preview in Roblox Studio',font=font(12),fill='#9baec1')
    canvas.alpha_composite(layer)
    children=Image.new('RGBA',canvas.size)
    for child in o['children']:paint(children,child,(x,y,w,h))
    # Scrolling content is clipped to its native viewport.
    if kind in ['ScrollingFrame','ViewportFrame']:
        clip=Image.new('L',canvas.size);ImageDraw.Draw(clip).rectangle((x,y,x+w,y+h),fill=255)
        children.putalpha(Image.composite(children.getchannel('A'),Image.new('L',canvas.size),clip))
    canvas.alpha_composite(children)

def render(file):
    layout=json.loads(file.read_text(encoding='utf-8'));w,h=layout['width'],layout['height']
    image=Image.new('RGBA',(w,h),'#364653');d=ImageDraw.Draw(image)
    # Neutral background: this is an offline UI layout, deliberately no fake game scene.
    for y in range(0,h,42):d.line((0,y,w,y),fill='#3b4c59')
    for x in range(0,w,42):d.line((x,0,x,h),fill='#3b4c59')
    paint(image,layout['tree'],(0,0,w,h))
    d=ImageDraw.Draw(image);d.rectangle((0,h-22,w,h),fill='#101623');d.text((8,h-20),'OFFLINE NATIVE UI PREVIEW • sample data • not a Studio screenshot',font=font(10),fill='#9baec1')
    image.convert('RGB').save(file.with_suffix('.png'))
for file in OUT.glob('*.json'):
    if file.name!='layouts.json':render(file)
# Contact sheet helps inspect the actual seven pages without opening every file.
thumbs=[]
for name in ['shop','inventory','index','achievements','profile','codes','skins']:
    image=Image.open(OUT/f'desktop-{name}.png');image.thumbnail((640,360));thumbs.append((name,image))
sheet=Image.new('RGB',(1280,4*394),'#101623');d=ImageDraw.Draw(sheet)
for i,(name,img) in enumerate(thumbs):
    x=(i%2)*640;y=(i//2)*394;d.text((x+12,y+7),name.upper(),font=font(14,True),fill='#ffc04e');sheet.paste(img,(x,y+30))
sheet.save(OUT/'overview.png')
print('Rendered 21 native-layout previews and overview.png')
