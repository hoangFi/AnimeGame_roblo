"""Chep anh UI hub v6 (docs/ui/hub_v6/{icons,drops,frames,fx,shop}/*.png) vao content/hustle/ui/v6/ cua moi ban Roblox Studio
-> rbxasset://hustle/ui/v6/<ten>.png (UIKit.Icon("v6/<ten>")). Chi dung trong Studio; game that can upload anh (owner OK).
python tools/art/install_ui_v6.py"""
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'docs/ui/hub_v6'
FOLDERS = ('icons', 'drops', 'frames', 'fx', 'shop')


def main():
    files = {}
    for f in FOLDERS:
        for p in sorted((SRC / f).glob('*.png')):
            assert p.name not in files, 'trung ten ' + p.name
            files[p.name] = p
    versions = Path(os.environ['LOCALAPPDATA']) / 'Roblox' / 'Versions'
    n = 0
    for v in versions.glob('version-*'):
        if not (v / 'RobloxStudioBeta.exe').exists():
            continue
        dst = v / 'content' / 'hustle' / 'ui' / 'v6'
        dst.mkdir(parents=True, exist_ok=True)
        for name, p in files.items():
            (dst / name).write_bytes(p.read_bytes())
        print('COPIED', len(files), '->', dst)
        n += 1
    print('UI_V6_INSTALLED', len(files), 'files,', n, 'Studio version(s)')


if __name__ == '__main__':
    main()
