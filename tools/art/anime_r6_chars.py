"""Cau hinh nhan vat anime R6 (dung chung than R6 + quy trinh Goko). Dung boi anime_r6_build.py va anime_r6_bake.py.

hair:
  ('obj', path, opts)  toc lay tu Toolbox (File > Export as .obj), tu can vao dau R6; opts: scale (nhan them),
                       dx/dy/dz (dich, don vi stud; -y = ra truoc), rot (do, quay quanh truc dung), cap (lop da dau lot; owner KHONG muon lop boc quanh mat -> chi va sau gay: scalp=dict(back_only=75)),
                       scalp = tham so them cho anime_scalp.scalp (back_only, arc, top_el); patches = nhieu mieng [dict(hem=..., arc=..., ...)],
                       pull = keo lon toc thap sat dau dict(k, z, x0),
                       hem = tham so anime_scalp.hairline (front/side/back = do cao chan toc, peak = mai nhon, teeth = rang cua)
  ('blend', file, ten) toc owner da chinh tay trong Blender (giu nguyen luoi + atlas)
  ('none',)            dau tron (Kurilo)
  ('dome', mau)        chom dau tron 1 mau (Frezza)
  ('turban', mau, mau_dai)  khan quan (Pikolo) + 2 rau
flat: ghi de mau phang arm_top/hand/leg_top/sole (linear 0..1) khi panel GPT ve lech.
gourd: ho lo sau lung (Gara) dict(pos=(x, y=+sau, z) day ho lo, tilt=do nghieng, scale, color/band/cork) -> khuc phu KEY_Tail.
tail: duoi (Frezza) = ong bezier, path = cac doan 4 diem (x, y=+sau, z), r0/r1 ban kinh goc/ngon.
antennae: True -> khan Pikolo co 2 rau (mac dinh khong).
nose: mui dai 3D (Usop) dict(len, r0, r1, lift, base, color) -> khuc KEY_Nose gan xuong Head.
hair opts cf: 12 so CFrame Roblox dat toc vao dau (xem toolbox_merge_parts.py); headband: bang tran 3D dict(z0, z1, thick,
  plate_w, plate_m, plate_t, on_hair=True -> bam mat ngoai toc, lens=ban kinh kinh tron); mau vung lay tu opts theo ten vung
  (band, plate, lens, hat, plume...).
name: ten hien thi neu khac key (ThePrince -> 'The Prince').
hair_color: mau toc (sRGB 0..1). Mat, ao, tay... lay tu texture GPT ve (Body_Texture.png, Face_Texture.png).
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOLBOX = ROOT / 'assets/hair_refs/toolbox'
OUT_ROOT = ROOT / 'assets/exports/Anime_R6'
# toc Toolbox day tam giac (bo Naruto): bong muot, 1 mau, va mieng da dau sau gay
NH = dict(native=True, smooth=True, facet=False, cap=True, hem=dict(front=3.3, side=2.7, back=2.15), scalp=dict(back_only=75, top_el=45))

# CFrame gan toc Kakashi (pack #14, Accessory.AttachmentPoint kieu cu) doc trong Studio 2026-12-05
KAKASHI_CF = (-0.2010, 0.7219, -0.2033, -0.9990, 0.0005, 0.0458, 0.0000, 0.9999, -0.0100, -0.0458, -0.0100, -0.9989)
# One Piece: hair.obj da ghep san trong khong gian dau R6 (toolbox_merge_parts.py, CFrame gan that doc trong Studio 2026-12-06,
# xem assets/hair_refs/toolbox/onepiece/attach_cf.txt) -> cf = dong nhat
CF_ID = (0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
OP = dict(NH, cf=CF_ID)

CHARS = {
    'Kurilo': dict(id='101', hair=('none',), hair_color=(0, 0, 0)),
    'Gohen': dict(id='102', hair=('obj', TOOLBOX / 'gohen/hair_a.obj', dict(scale=1.6, dz=-.2, dy=.08, hem=dict(front=3.3, side=2.85, back=2.25), scalp=dict(back_only=75, top_el=45))), hair_color=(.025, .029, .043)),
    'Pikolo': dict(id='103', hair=('turban', (.95, .95, .93), (.45, .22, .62)), hair_color=(.95, .95, .93), flat=dict(arm_top=[0.451, 0.7647, 0.0235])),
    # toc sinh tu dong truoc khi owner chinh tay (giu de tham khao / sinh lai):
    # ('obj', TOOLBOX / 'vezeta/hair.obj', dict(scale=1.6, dz=-.38, dy=.1, pull=dict(k=.55, z=3.0), patches=[
    #                        dict(hem=dict(points=[(0, 2.62), (9, 2.8), (24, 2.98), (48, 2.84), (64, 2.66), (96, 2.6)], teeth=.035, teeth_n=10, teeth_span=80), arc=(0, 96), top_el=62),  # mai chu M
    #                        dict(hem=dict(front=3.3, side=2.6, back=2.15), back_only=96, top_el=45)]))
    'ThePrince': dict(id='104', name='The Prince', hair=('blend', OUT_ROOT / 'ThePrince/work/ThePrince_Hair_UserEdit.blend', 'ThePrince_Hair'),
                      hair_color=(.025, .029, .043)),
    'Frezza': dict(id='106', hair=('dome', (.38, .13, .58)), hair_color=(.38, .13, .58),
                   tail=dict(r0=.46, r1=.11, path=[[(0, .3, .4), (0, 1.1, .4), (.5, 1.7, -.5), (1.3, 1.55, -1.4)],
                                                  [(1.3, 1.55, -1.4), (2.0, 1.4, -2.05), (2.55, .4, -1.95), (2.15, -.35, -1.45)]])),
    # Naruto (107-112, 2026-12-05)
    # toc Naruo/Sasko/Kakashe/Sakra: goi "Naruto Hair/Mesh Pack" (CartierGhoul), tach bang tools/art/toolbox_pack_extract.py
    # (vung hair/band/plate to phang -> mat ky hieu lang tren texture goc)
    # NH = do bong muot, khong rai mat sang, mieng da dau CHI sau gay (khong boc quanh mat) de khong ho gay
    'Sakra': dict(id='107', hair=('obj', TOOLBOX / 'sakra/hair.obj', dict(NH, dz=.05, band=(.62, .1, .16), plate=(.62, .64, .68))),
                  hair_color=(.95, .6, .7), flat=dict(sole=[.13, .16, .28])),
    'RokLee': dict(id='108', name='Rok Lee', hair=('obj', TOOLBOX / 'roklee/hair.obj', dict(NH, scale=.96, dz=.62, dy=.2)), hair_color=(.02, .02, .03), flat=dict(sole=[.12, .12, .13])),
    'Naruo': dict(id='109', hair=('obj', TOOLBOX / 'naruo/hair.obj', dict(NH, dz=.3, band=(.07, .09, .22), plate=(.62, .64, .68))),
                  hair_color=(1.0, .78, .12), flat=dict(sole=[.09, .13, .29])),
    'Sasko': dict(id='110', hair=('obj', TOOLBOX / 'sasko/hair.obj', dict(NH, dz=.4, dy=.25)), hair_color=(.03, .04, .08)),
    'Kakashe': dict(id='111', hair=('obj', TOOLBOX / 'kakashe/hair.obj', dict(NH, cf=KAKASHI_CF, headband=dict(z0=2.615, z1=3.02, plate_w=.46, plate_m=.07), band=(.08, .1, .2), plate=(.62, .64, .68))), hair_color=(.82, .84, .88), flat=dict(sole=[.12, .13, .2])),
    'Gara': dict(id='112', hair=('obj', TOOLBOX / 'gara/hair.obj', dict(NH, dz=.3, dy=.18)), hair_color=(.36, .05, .07),
                 gourd=dict(pos=(.22, .62, .3), tilt=14, scale=1.1), flat=dict(arm_top=[.47, .1, .13], leg_top=[.47, .1, .13])),
    # ---- One Piece (113-118): toc/mu Toolbox (0 script), xem CREDITS.md
    'Usop': dict(id='113', hair=('obj', TOOLBOX / 'usop2/hair.obj', dict(OP, scale=1.075, skin=(.8, .68, .22), plate=(.55, .57, .6), lens=(.42, .74, .8),
                 goggles=dict(a=.36, e=50, r=.15, depth=.08))),
                 hair_color=(.04, .04, .05), nose=dict(len=.55, r0=.085, r1=.06)),
    'Namy': dict(id='114', hair=('obj', TOOLBOX / 'namy/hair.obj', dict(OP)), hair_color=(.95, .45, .1)),
    'Sanjy': dict(id='115', hair=('obj', TOOLBOX / 'sanjy4/hair.obj', dict(OP, scale=.82, dz=.12, mirror=True)), hair_color=(.96, .8, .32)),
    'Zorro': dict(id='116', hair=('obj', TOOLBOX / 'zorro/hair.obj', dict(OP)), hair_color=(.2, .5, .17)),
    'Lufy': dict(id='117', hair=('obj', TOOLBOX / 'lufy/hair.obj', dict(OP, hat=(.86, .68, .34), band=(.78, .1, .1))), hair_color=(.03, .03, .04)),
    'Mihoke': dict(id='118', hair=('obj', TOOLBOX / 'mihoke/hair.obj', dict(OP, hat=(.06, .06, .07), plume=(.95, .94, .9))), hair_color=(.03, .03, .04)),
}

# ---- Demon Slayer -> Solo Leveling (119-160): toc/mu Toolbox (anime42_hair.py, pack.obj), xem CREDITS.md
import sys as _sys  # noqa: E402
_sys.path.insert(0, str(Path(__file__).resolve().parent))
from anime42_hair import chars as _chars42  # noqa: E402
CHARS.update(_chars42())


def out_dir(key):
    return OUT_ROOT / key

# ---- Phan dien lane 01 Dragon Ball (2026-12-11, docs/specs/Villain_Lanes_Spec.md): concept + texture GPT, mesh phu = villain_db_gear.py
VG = dict(module='villain_db_gear')
CHARS.update({
    'Saibo': dict(id='V01-1', hair=('none',), hair_color=(0, 0, 0)),
    'AlienSoldier': dict(id='V01-2', name='Alien Soldier', hair=('none',), hair_color=(0, 0, 0)),
    'Ginyo': dict(id='V01-3', hair=('none',), hair_color=(0, 0, 0), gear=dict(VG, horns={})),
    'Sello': dict(id='V01-4', hair=('none',), hair_color=(0, 0, 0), # v3 (owner 12-11 gui CELL.obj xuat tu Studio): mao/vom/ma + canh = mesh Cell (tools/art/cell_model_prep.py),
                  # than = atlas chup tu ao quan Cell (cell_body_atlas.py); v2 (gear cellcrest/wings) bo. License model chua ro.
                  model=dict(obj=ROOT / 'assets/exports/Anime_R6/Sello/model/Sello_CellParts.obj',
                             tex=ROOT / 'assets/exports/Anime_R6/Sello/model/Sello_CellParts.png', head_z=2.05, name='CellParts'),
                  flat=dict(hand=[.93, .92, .9], sole=[.86, .66, .12])),
    'MajinBo': dict(id='V01-5', name='Majin Bo', hair=('none',), hair_color=(0, 0, 0), gear=dict(VG, antenna={}), flat=dict(sole=[.12, .12, .14])),
})
