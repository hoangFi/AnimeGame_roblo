"""Goi GPT (Codex CLI, cong cu image_gen co san) ve 1 anh tu prompt + anh tham chieu, roi chep ket qua ve duong dan dich.
python tools/art/gpt_image.py <out.png> <prompt.txt|-> [ref1.png ref2.png ...]
Anh sinh ra nam trong ~/.codex/generated_images/<phien>/; script lay file moi nhat sau khi chay."""
import subprocess, sys, time, shutil
from pathlib import Path

GEN = Path.home() / '.codex' / 'generated_images'


def newest_after(t0):
    files = [p for p in GEN.rglob('*.png') if p.stat().st_mtime > t0]
    return sorted(files, key=lambda p: p.stat().st_mtime)


def run(out, prompt, refs):
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    instr = ("Generate exactly ONE image with your built-in image generation tool, using the attached reference images "
             "and this prompt verbatim. Do not write code, do not edit files, do not generate more than one image. "
             "When done, reply with the word DONE.\n\nPROMPT:\n" + prompt)
    cmd = ['codex', 'exec', '--skip-git-repo-check', '-s', 'read-only', '-C', str(out.parent)]
    for r in refs:
        cmd += ['-i', str(r)]
    cmd.append('-')
    r = subprocess.run(cmd, input=instr, text=True, encoding='utf-8', capture_output=True, shell=(sys.platform == 'win32'))
    got = newest_after(t0)
    if not got:
        print('NO_IMAGE', r.returncode, (r.stdout or '')[-800:], (r.stderr or '')[-800:])
        return False
    shutil.copy2(got[-1], out)
    print('IMAGE_OK', out, len(got))
    return True


if __name__ == '__main__':
    out, ptxt, *refs = sys.argv[1:]
    prompt = sys.stdin.read() if ptxt == '-' else Path(ptxt).read_text(encoding='utf-8')
    sys.exit(0 if run(out, prompt, refs) else 1)
