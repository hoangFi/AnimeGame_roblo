import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
ROOT='D:/HustleForABetterLife'
KEYS=sys.argv[1:] or 'Inoske Zenitzu Nezko Tanjro Ruy Giyuo Nobra Megumo Yuje Todu Sukuno Gojou Rukya Renjo Ichigu Byakuo Kenpachy Aizo Urarako Kirishma Dekko Todoroku Bakugon AllMighty MumenBiker Jenos Sonik Tatsumako Boroz Saitamo Hyugo Kiseo Kagama Kuroka Midorimo Aomino Jinwu Jinho Haein Igrys JinwuShadow SmilingStatue'.split()
def run(k):
    r=subprocess.run(['D:/blender.exe','-b','--python',f'{ROOT}/tools/art/anime_r6_build.py','--',k],capture_output=True,text=True,errors='replace',cwd=ROOT)
    ok='Rigged' in r.stdout or 'FBX' in r.stdout
    tail=[l for l in (r.stdout+r.stderr).splitlines() if 'Error' in l or 'Traceback' in l or 'HAIR_FIT' in l][-3:]
    s=subprocess.run(['python',f'{ROOT}/tools/art/anime_r6_sheet.py',k,f'{ROOT}/assets/exports/Anime_R6/{k}/review/{k}_sheet.png'],capture_output=True,text=True,cwd=ROOT)
    return k, r.returncode, s.returncode, tail
with ThreadPoolExecutor(3) as ex:
    for k,rc,sc,t in ex.map(run,KEYS): print(k,rc,sc,t,flush=True)
