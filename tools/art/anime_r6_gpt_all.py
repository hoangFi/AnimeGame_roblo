"""Chay het cac buoc GPT ve cho nhom Dragon Ball (ban phac -> trang phuc -> mat), roi bake + dung Blender cho tung nhan vat.
Bo qua anh da co (chay lai duoc). Het luot GPT -> cho 10 phut roi thu lai.
python tools/art/anime_r6_gpt_all.py [Key ...]"""
import subprocess, sys, time
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
C = ROOT / 'assets/exports/AnimeR6_Concepts'
G = C / 'gen'
A = ROOT / 'assets/exports/Anime_R6'
PY = sys.executable
CONCEPT = {'Kurilo': C / '04_Kurilo_R6_Design_v1.png', 'Pikolo': C / '05_Pikolo_R6_Design_v1.png', 'Frezza': C / '06_Frezza_R6_Design_v1.png',
           'Gohen': C / '03_Gohan_R6_Design_v1.png', 'ThePrince': C / '02_Vegeta_R6_Design_v1.png'}
CONCEPT_PROMPT = {'Kurilo': G / '04_Kurilo.txt', 'Pikolo': G / '05_Pikolo.txt', 'Frezza': G / '06_Frezza.txt'}


def gpt(out, prompt, refs, tries=12):
    if out.exists():
        print('SKIP', out.name, flush=True); return True
    for i in range(tries):
        r = subprocess.run([PY, str(ROOT / 'tools/art/gpt_image.py'), str(out), str(prompt)] + [str(x) for x in refs],
                           capture_output=True, text=True, encoding='utf-8', errors='replace')
        print(r.stdout.strip()[-300:], flush=True)
        if r.returncode == 0:
            return True
        if 'usage limit' in (r.stdout + r.stderr):
            print('WAIT usage limit', time.strftime('%H:%M'), flush=True); time.sleep(600)
        else:
            time.sleep(30)
    return False


def main(keys):
    for k in keys:
        if k in CONCEPT_PROMPT and not gpt(CONCEPT[k], CONCEPT_PROMPT[k], [C / 'Reference_R6_Proportions.png', C / '01_Goko_R6_Design_v2.png']):
            print('FAIL concept', k); continue
        tex = A / k / 'textures'
        ok = gpt(tex / 'Body_Texture.png', G / (k + '_body.txt'), [CONCEPT[k]]) and gpt(tex / 'Face_Texture.png', G / (k + '_face.txt'), [CONCEPT[k]])
        if not ok:
            print('FAIL textures', k); continue
        subprocess.run([PY, str(ROOT / 'tools/art/anime_r6_bake.py'), k])
        r = subprocess.run(['D:/blender.exe', '-b', '--python', str(ROOT / 'tools/art/anime_r6_build.py'), '--', k], capture_output=True, text=True, errors='replace')
        print([l for l in r.stdout.splitlines() if 'ANIME_R6_BUILT' in l or 'Error' in l][-3:], flush=True)
        subprocess.run([PY, str(ROOT / 'tools/art/anime_r6_sheet.py'), k, str(A / k / 'review' / (k + '_sheet.png'))])
        print('CHAR_DONE', k, time.strftime('%H:%M'), flush=True)


if __name__ == '__main__':
    main(sys.argv[1:] or ['Kurilo', 'ThePrince', 'Gohen', 'Pikolo', 'Frezza'])
