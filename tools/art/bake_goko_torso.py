"""Deterministic UV-surface bake from the existing painted front/back atlas.
No new shoulder artwork: all four new surface edges sample the same source UVs.
This is mesh texture projection, not a replacement character/concept image.
"""
from pathlib import Path
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/Goko_R6_v3/textures';OUT.mkdir(parents=True,exist_ok=True)
SOURCE=ROOT/'assets/exports/Goko_R6_v1/textures/Goko_Body_Texture.png'
src=np.asarray(Image.open(SOURCE).convert('RGB'),dtype=np.float64)/255
h,w=src.shape[:2]
def sample(u,v):
 x=np.clip(u*w-.5,0,w-1);y=np.clip((1-v)*h-.5,0,h-1)
 x0=np.floor(x).astype(int);y0=np.floor(y).astype(int);x1=np.minimum(x0+1,w-1);y1=np.minimum(y0+1,h-1)
 tx=(x-x0)[...,None];ty=(y-y0)[...,None]
 return (src[y0,x0]*(1-tx)+src[y0,x1]*tx)*(1-ty)+(src[y1,x0]*(1-tx)+src[y1,x1]*tx)*ty
def linear(c):return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def srgb(c):return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
def front(x,z):return sample(.004+.492*x,.504+.492*z)
def back(x,z):return sample(.504+.492*(1-x),.504+.492*z)
def bake(name,width,height,kind):
 u,v=np.meshgrid(np.linspace(0,1,width),np.linspace(1,0,height))
 if kind in ('top','bottom'):
  z=np.ones_like(v) if kind=='top' else np.zeros_like(v)
  uf,ub=u,u
  if kind=='top':
   # Warp collar boundaries before blending: never mix orange fabric with
   # navy fabric across an edge, which would create a pink/purple blur strip.
   axis=np.linspace(0,1,width)
   def collar(fn):
    c=fn(axis,np.ones_like(axis));mask=(c[:,2]>c[:,0]*.9)&(c[:,0]<.35)&(c[:,2]>.045)
    ids=np.flatnonzero(mask);return axis[ids[0]],axis[ids[-1]]
   fl,fr=collar(front);bl,br=collar(back)
   left=fl*(1-v)+bl*v;right=fr*(1-v)+br*v
   def warp(l,r):
    return np.where(u<left,u/np.maximum(left,1e-6)*l,np.where(u>right,r+(u-right)/np.maximum(1-right,1e-6)*(1-r),l+(u-left)/np.maximum(right-left,1e-6)*(r-l)))
   uf=warp(fl,fr);ub=warp(bl,br)
  a=front(uf,z);b=back(ub,z);t=v
 else:
  x=np.zeros_like(v) if kind=='left' else np.ones_like(v);a=front(x,v);b=back(x,v);t=u
 color=srgb(linear(a)*(1-t[...,None])+linear(b)*t[...,None])
 data=np.clip(np.round(color*255),0,255).astype(np.uint8);Image.fromarray(data).save(OUT/name)
 return data,a,b
top,a,b=bake('Goko_TorsoTop_Baked.png',1024,512,'top')
bake('Goko_TorsoBottom_Baked.png',1024,512,'bottom')
left,_,_=bake('Goko_TorsoLeft_Baked.png',512,1024,'left')
right,_,_=bake('Goko_TorsoRight_Baked.png',512,1024,'right')
assert np.max(np.abs(top[-1].astype(float)/255-a[-1]))<1/255+.00001
assert np.max(np.abs(top[0].astype(float)/255-b[0]))<1/255+.00001
print('TORSO_UV_SURFACES_BAKED: front/back edge colors match within one 8-bit level')
