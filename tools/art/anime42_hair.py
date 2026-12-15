"""Toc / mu Toolbox cho 42 NPC anime 119-160 (Demon Slayer -> Solo Leveling), lay tu assets/hair_refs/toolbox/anime42/pack.obj
(Studio: tools/DevToolboxPicks.lua dat moi mau vao o i, tam dau = (-120 + (i-1)*6, 10, -30), roi File > Export as .obj).

python tools/art/anime42_hair.py extract [Key ...]   -> assets/hair_refs/toolbox/<key thuong>/hair.obj (+ .mtl), chay Blender song song
Cau hinh nhan vat (id, mau toc, mau vung) nam trong CHARS42 duoi day; anime_r6_chars.py import vao CHARS.
Nguon mau + nguoi dang: assets/hair_refs/toolbox/CREDITS.md (muc "Anime 119-160").
"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOLBOX = ROOT / 'assets/hair_refs/toolbox'
PACK = TOOLBOX / 'anime42/pack.obj'
# Luot 2 (gop y chu du an 2026-12-07): 9 mau chon lai, tools/DevToolboxPicks2.lua -> pack2.obj. o SPEC = ('pack2', o) hoac
# ('pack2', (x, y, z)) tam dau tu do (Igris: ca tuong 1 MeshPart thu nho cao 9, dat o (-200, 10, -30)).
# CHU Y: pack2 xuat cung thu muc nen GHI DE texture trung ten cua pack1 (Handle1/3/4/5/6/7, Meshpart2): muon tach lai
# o pack1 dung cac anh do (vd Kiseo = Handle6) phai xuat lai pack1 truoc.
PACK2 = TOOLBOX / 'anime42/pack2.obj'
# Luot 3 (2026-12-08): tools/DevToolboxPicks3.lua -> pack3/pack3.obj (thu muc rieng, khong ghi de texture pack1/2)
PACK3 = TOOLBOX / 'anime42/pack3/pack3.obj'
PACK4 = TOOLBOX / 'anime42/pack4/pack4.obj'  # luot 4: Hae-In "Blonde Short Anime Hair" o 3
PACK5 = TOOLBOX / 'anime42/pack5/pack5.obj'  # luot 5: Todo toc buoi "ugh" o 1


def where(slot):
    """(file pack, tam dau x, y, z) cua mot o SPEC."""
    if isinstance(slot, tuple):
        pk, at = slot
        pack = {'pack2': PACK2, 'pack3': PACK3, 'pack4': PACK4, 'pack5': PACK5}.get(pk, PACK)
        return (pack, *at) if isinstance(at, tuple) else (pack, -120 + (at - 1) * 6, 10, -30)
    return PACK, -120 + (slot - 1) * 6, 10, -30
BLENDER = 'D:/blender.exe'
CF_ID = (0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
NH = dict(native=True, smooth=True, facet=False, cap=True, hem=dict(front=3.3, side=2.7, back=2.15), scalp=dict(back_only=75, top_el=45))
OP = dict(NH, cf=CF_ID)

# key: (o trong pack, id Catalog, ten hien thi | None, palette tach vung (mau texture sRGB, vung dau = toc),
#       flag cat hop (r, ymin...), mau toc sRGB, mau cac vung khac, opts them)
LONG = 'r=2.6,ymin=-2.6'
SHORT = 'r=2.6,ymin=-0.75'
FLIP = (0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1)  # quay 180 do quanh truc dung (mau dat nguoc mat)


def drop(*names):
    """Bo khoi dau/mat da di kem mau (Handle* 1584 mat = dau 1.2 cua mau [R6]) theo ten anh texture trong pack."""
    return ',dropimg=' + '+'.join(n + '_diff.png' for n in names)


SPEC = {
    'Inoske': (1, '119', None, 'hair=.4,.4,.4;dark=.2,.2,.2;_skin=1,.8,.6;snout=.65,.42,.42;tusk=.9,.9,.9;eye=.35,.4,.65',
               SHORT + ',smooth=2', (.42, .42, .45), dict(dark=(.2, .2, .22), snout=(.6, .58, .58), tusk=(.95, .93, .86), eye=(.3, .4, .7)), {}),
    'Zenitzu': (2, '120', None, 'hair=.95,.82,.35;tips=.85,.45,.15', SHORT + drop('Handle48'), (.98, .8, .25), dict(tips=(.95, .5, .12)), {}),
    'Nezko': (3, '121', None, 'hair=.12,.1,.12;tips=.75,.4,.2;ribbon=.85,.45,.55;bamboo=.35,.55,.25', LONG + drop('Handle47'), (.1, .08, .1),
              dict(tips=(.85, .45, .15), ribbon=(.9, .45, .55), bamboo=(.4, .6, .25)), {}),
    'Tanjro': (4, '122', None, 'hair=.5,.5,.5', SHORT + drop('Handle42', 'Handle43'), (.45, .1, .12), {}, {}),
    'Ruy': (5, '123', None, 'hair=.5,.5,.5', SHORT, (.88, .86, .94), {}, {}),
    'Giyuo': (6, '124', None, 'hair=.5,.5,.5', 'r=2.6,ymin=-1.4,xmin=-1.3,xmax=1.3' + drop('Handle39'), (.06, .06, .09), {}, {}),
    'Nobra': (7, '125', None, 'hair=.5,.5,.5', SHORT + drop('Handle35'), (.75, .4, .15), {}, {}),
    'Megumo': (8, '126', None, 'hair=.5,.5,.5', SHORT, (.05, .05, .08), {}, {}),
    'Yuje': (9, '127', None, 'hair=.8,.5,.5;root=.15,.1,.1', 'r=2.6,ymin=-0.6,dropuv=0.06:0.02:0.85:0.82' + drop('YujiClothes1', 'YujiRightArm1'), (.95, .6, .65), dict(root=(.12, .1, .12)), {}),
    # gop y 2026-12-08 toi: toc cu quay sai/chong khoi -> toc buoi cao (mau tham chieu Todo Roblox: hai ben vuot gon, buoi tren dinh)
    'Todu': (('pack5', 1), '128', None, 'hair=.5,.5,.5', 'r=1.6,ymin=-0.75', (.08, .07, .1), {}, dict(cf=FLIP, trim=dict(y=-.3, z=2.88), scale=.93, pull=dict(k=.45, z=3.0),
                  scalp=dict(back_only=0, top_el=86), hem=dict(front=2.98, side=2.62, back=2.25))),  # gop y 2026-12-08: bot phong, boc kin hai ben
    'Sukuno': (11, '129', None, 'hair=.9,.6,.65;root=.15,.1,.1', SHORT, (.92, .55, .6), dict(root=(.12, .1, .12)), {}),
    'Gojou': (12, '130', None, 'hair=.5,.5,.5', SHORT, (.95, .95, .98), {}, {}),
    'Rukya': (13, '131', None, 'hair=.5,.5,.5', SHORT, (.06, .06, .1), {}, {}),
    'Renjo': (('pack2', (-120.635, 10.3, -30.515)), '132', None, 'hair=.5,.5,.5', 'r=1.6,ymin=-1.5' + drop('Handle7'), (.75, .1, .12), {},
              dict(cf=(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), scale=.85, dy=.22, dz=.52,  # mat truoc mesh huong +X -> quay 90 do quanh truc dung
                   headband=dict(z0=2.74, z1=2.98, plate_w=.05, plate_m=.08), band=(.95, .95, .95), plate=(.95, .95, .95),
                   scalp=dict(back_only=0, top_el=86), hem=dict(front=2.74, side=2.5, back=2.2))),  # gop y 2026-12-08: boc kin dau do, het lo da tren bang tran
    'Ichigu': (15, '133', None, 'hair=.5,.5,.5', SHORT, (.98, .5, .12), {}, dict(scale=.82, cf=(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))),
    # 2026-12-08: bo kenseikan tu dung (chu du an: khong giong) - tools/art/kenseikan.py giu lai, khong goi
    'Byakuo': (16, '134', None, 'hair=.5,.5,.5', LONG, (.05, .05, .08), {}, dict(trim=dict(y=-.3, z=2.85))),
    'Kenpachy': (17, '135', None, 'hair=.08,.08,.08;bell=.8,.65,.25', SHORT, (.05, .05, .06), dict(bell=(.85, .7, .25)), {}),
    # luot 3: mau "Aizen" ca nguoi (Rukia1k7, R15 khong texture, dau 1.2) -> chi giu nhom Rbxbodyhair1 (toc vuot nguoc + soi mai)
    'Aizo': (('pack3', 1), '136', None, 'hair=.5,.5,.5', 'r=2.9,ymin=-0.75,keep=Rbxbodyhair1', (.45, .25, .12), {}, {}),
    'Urarako': (19, '137', None, 'hair=.5,.5,.5', SHORT, (.5, .3, .18), {}, {}),
    'Kirishma': (20, '138', None, 'hair=.5,.5,.5', 'r=2.6,ymin=-0.6' + drop('Handle25', 'Handle26', 'Handle27'), (.85, .15, .1), {}, {}),
    'Dekko': (21, '139', None, 'hair=.5,.5,.5', SHORT, (.1, .35, .2), {}, {}),
    'Todoroku': (22, '140', None, 'hair=.9,.9,.92;red=.6,.12,.12', SHORT, (.95, .95, .97), dict(red=(.6, .1, .12)), {}),
    'Bakugon': (23, '141', None, 'hair=.5,.5,.5', SHORT + drop('Handle23'), (.95, .88, .68), {}, {}),
    'AllMighty': (24, '142', 'All Mighty', 'hair=.5,.5,.5', SHORT + drop('Handle20'), (.98, .85, .2), {}, {}),
    # gop y 2026-12-08 "mu nhin ki": bo van camo (stripe cung mau), cat quai/vat sau duoi chan may (ymin)
    'MumenBiker': (('pack2', 3), '143', 'Mumen Biker', 'hair=0,0,0;stripe=.7,0,0', 'r=2.6,ymin=0.32,smooth=1', (.3, .62, .2),
                   dict(stripe=(.3, .62, .2)), dict(cap=False, scale=1.12, dz=-.12)),
    'Jenos': (26, '144', None, 'hair=.5,.5,.5', SHORT + drop('Handle18'), (.97, .85, .45), {}, {}),
    'Sonik': (27, '145', None, 'hair=.04,.04,.04;scarf=.32,.2,.38', 'r=1.6,ymin=-0.6' + drop('Handle10', 'Handle11', 'Handle15'), (.07, .07, .1),
              dict(scarf=(.35, .2, .45)), {}),
    'Tatsumako': (28, '146', None, 'hair=.5,.5,.5', SHORT, (.2, .6, .35), {}, {}),
    'Boroz': (29, '147', None, 'hair=.5,.5,.5', 'r=2.8,ymin=-1.4', (.95, .95, .97), {}, {}),
    'Hyugo': (30, '149', None, 'hair=.5,.5,.5', SHORT, (.05, .05, .08), {}, {}),
    'Kiseo': (31, '150', None, 'hair=.5,.5,.5', SHORT, (.98, .85, .4), {}, {}),
    'Kagama': (('pack2', 4), '151', None, 'hair=.6,.6,.6;root=.4,.4,.4', 'r=2.6,ymin=-0.75,smooth=2', (.72, .1, .12),
               dict(root=(.3, .04, .05)), {}),
    'Kuroka': (33, '152', None, 'hair=.5,.5,.5', 'r=2.6,ymin=-0.6', (.65, .82, .95), {}, dict(trim=dict(y=-.35, z=2.72))),
    'Midorimo': (('pack2', 5), '153', None, 'hair=.5,.5,.5', 'r=2.6,ymin=-0.75', (.25, .55, .2), {}, dict(scale=1.95, dz=-.55)),
    'Aomino': (35, '154', None, 'hair=.5,.5,.5', SHORT, (.12, .15, .35), {}, {}),
    'Jinwu': (36, '155', None, 'hair=.5,.5,.5', SHORT, (.06, .06, .08), {}, {}),
    'Jinho': (('pack2', 7), '156', None, 'hair=.5,.5,.5', 'r=2.6,ymin=-0.75' + drop('Meshpart6', 'Meshpart7'), (.92, .75, .65), {}, {}),
    # luot 3: mau "Saber Cha Hae In" (Hxhfanz) 10x -> thu 0.1 trong Studio, tam hop toc dat (-102, 10.3, -30)
    'Haein': (('pack4', 3), '157', None, 'hair=.5,.5,.5', 'r=1.6,ymin=-1.7', (.95, .88, .68), {}, {}),  # luot 4: "Blonde Short Anime Hair" (irlcs)
    # mu giap cu (pack1 o 39): Meshpart1 = mu (xam sang/toi -> hair/accent), Gold1 = chom long, Union1/2 = khoi dau 1.2 -> bo
    # 2026-12-08 v2 theo mo hinh mau chu du an: bo chom long rang cua (vung _plume) -> chum long do + giap 3D tu dung (igris_armor.py)
    'Igrys': (39, '158', None, 'hair=.7,.7,.7;accent=.3,.3,.3;_plume=1,1,1', 'r=2.6,ymin=-0.75,ymax=3,smooth=2'
              ',dropimg=Union1_diff.png+Union2_diff.png,imgreg=Gold1_diff.png>_plume+Meshpart2_diff.png>hair', (.07, .07, .09),
              dict(accent=(.15, .55, 1.0)), dict(decimate=.55)),  # mu 23k tam giac > gioi han 20k cua Roblox
    'JinwuShadow': (40, '159', 'Jinwu Shadow', 'hair=.5,.5,.5', SHORT, (.05, .05, .08), {}, {}),
}


def hair_path(key):
    return TOOLBOX / key.lower() / 'hair.obj'


def chars():
    """Muc CHARS cho anime_r6_chars.py (42 nhan vat; Saitamo + Smiling Statue khong toc)."""
    out = {}
    for key, (slot, cid, name, pal, flags, col, regions, extra) in SPEC.items():
        opts = dict(OP, **{k: v for k, v in regions.items()}, **extra)
        c = dict(id=cid, hair=('obj', hair_path(key), opts), hair_color=col)
        if name:
            c['name'] = name
        out[key] = c
    # Igrys v3 (2026-12-08, chu du an chon): mo hinh Igris chu du an gui, giam tam giac + bot gai vai (tools/art/igris_model_prep.py);
    # mu Toolbox + giap tu dung (igris_armor.py, v2) khong dung nua
    out['Igrys'] = dict(id='158', hair=('none',), hair_color=(.07, .07, .09),
                        model=dict(obj=ROOT / 'assets/models_ref/igris/igris_model.obj', tex=ROOT / 'assets/models_ref/igris/igris_base.png'))
    # ban 'shiny' Red Knight (truoc khi thanh linh bong toi): cung luoi, texture giap do + vien vang (igris_model_prep.py -> igris_red.png)
    out['IgrysRed'] = dict(id='158', name='Igrys Red Knight', hair=('none',), hair_color=(.3, .03, .04),
                           model=dict(obj=ROOT / 'assets/models_ref/igris/igris_model.obj', tex=ROOT / 'assets/models_ref/igris/igris_red.png'))
    # kiem to tu dung theo anh manhwa (tools/art/igris_sword_proc.py: vien vang, loi den, dai ~5 stud): tay phai ngang hong,
    # luoi chi len cheo ra ngoai + ra truoc nhu anh (mau igris-broadsword.zip bi bo: nhieu chi tiet sam set, sai mau)
    sword = dict(name='Sword', obj=ROOT / 'assets/models_ref/igris/sword.obj', tex=ROOT / 'assets/models_ref/igris/sword.png',
                 bone='Right Arm', unit=1.0, grip_y=(.2, .8), grip=(-1.5, .05, .15), drag=dict(tip_z=-1.95, out=.25), scale=1.0)  # keo le sau lung (chu du an)
    out['Igrys']['prop'] = sword
    # Jinwu Shadow v2 (2026-12-08, owner's reference images of a realistic Jinwoo model -> R6 style): white T-shirt + black pants + bare hands
    # (tools/art/jinwu_shadow_tex.py), real 3D long open coat (jinwu_shadow_gear.py; Beru dropped 2026-12-08), cyan sword resting on
    # the shoulder (jinwu_sword_proc.py) with the right arm raised (pose = DevArrange POSE JinwuShadow)
    # 2026-12-08 gop y "toc chua on, lam theo mau": dung toc Jinwu 155 (cung nhan vat, slot 36: toc den xu mem, mai phu tran giong mau)
    # thay toc gai vuot ngang slot 40
    out['JinwuShadow']['hair'] = ('obj', hair_path('Jinwu'), out['Jinwu']['hair'][2])
    out['JinwuShadow']['gear'] = dict(hem=-1.45, gap=.3)
    out['JinwuShadow']['pose'] = {'Right Arm': [('R', 70), ('U', 15)]}
    out['JinwuShadow']['prop'] = dict(name='Sword', obj=ROOT / 'assets/models_ref/jinwu/sword.obj', tex=ROOT / 'assets/models_ref/jinwu/sword.png',
                                      bone='Right Arm', unit=1.0, grip_y=(.2, .9), grip=(-1.5, 0, .25), posed=dict(dir=(.1, .75, .65)),
                                      scale=1.0, ribbons=dict(n=4, at=.95, uv=(.25, .25)))
    out['IgrysRed']['prop'] = sword
    # v2: out['Igrys']['armor'] = dict(cape_bottom=-1.72)  # giap vai gai bang, dai xanh, ao choang 3D, chum long do (tools/art/igris_armor.py)
    out['Saitamo'] = dict(id='148', hair=('none',), hair_color=(0, 0, 0))
    # mu da tu dung (vuong mien 3 chop + khan trum), tools/art/statue_crown.py
    out['SmilingStatue'] = dict(id='160', name='Smiling Statue', hair_color=(.66, .6, .52),
                                hair=('obj', ROOT / 'assets/hair_refs/procedural/statue_crown.obj', dict(OP, cap=False, crown=(.55, .5, .44))))
    return out


def extract(key):
    slot, _, _, pal, flags, *_ = SPEC[key]
    out = hair_path(key)
    out.parent.mkdir(parents=True, exist_ok=True)
    pack, cx, cy, cz = where(slot)
    r = subprocess.run([BLENDER, '-b', '--python', str(ROOT / 'tools/art/toolbox_pack_extract.py'), '--', str(pack), str(out),
                        str(cx), str(cy), str(cz), pal, flags], capture_output=True, text=True, errors='replace')
    line = [ln for ln in r.stdout.splitlines() if ln.startswith('EXTRACT faces')]
    if SPEC[key][7].get('kenseikan') and out.exists():
        from kenseikan import add
        add(out)
    return key, (line[0] if line else 'FAILED ' + r.stdout[-400:] + r.stderr[-400:])


if __name__ == '__main__':
    if sys.argv[1:2] == ['extract']:
        keys = sys.argv[2:] or list(SPEC)
        with ThreadPoolExecutor(4) as ex:
            for key, msg in ex.map(extract, keys):
                print(key, msg, flush=True)
