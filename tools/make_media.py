"""Builds the README images in docs/media from the CI screenshots.

Usage: python tools/make_media.py <shots> docs/media
<shots> holds the "Screenshots-windows-latest" artifact of build.yml, with the "ps-shots" artifact of
ps-shots.yml in a ps/ subfolder. Needs Pillow and ffmpeg. The banner and icon are kept as they are.
"""
import os, subprocess, sys, tempfile
from PIL import Image

shots, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)

PNGS = {
    'inicio-claro.png': 'Light-Es-page-home.png',
    'niveles.png': 'Dark-Es-page-levels.png',
    'nivel-maximo.png': 'Dark-Es-level-sheet-Maximum.png',
    'resultado.png': 'Light-Es-level-result.png',
    'personalizar.png': 'Dark-Es-wizard-step-Select.png',
    'programas.png': 'Dark-Es-page-apps.png',
    'mediciones.png': 'Dark-Es-page-measure.png',
    'buscar.png': 'Dark-Es-command-palette.png',
}
APP_GIF = ['Dark-Es-page-home.png', 'Dark-Es-page-levels.png', 'Dark-Es-level-sheet-Quick.png',
           'Light-Es-level-result.png', 'Dark-Es-page-history.png']
CONSOLE_GIF = ['ps/03-menu-principal.png', 'ps/05-niveles.png', 'ps/06-nivel-juegos-antes-de-aplicar.png',
               'ps/07-nivel-juegos-aplicando.png', 'ps/08-nivel-juegos-listo.png', 'ps/10-historial-sesion.png']
WIDTH = 960


def save_png(src, dst):
    im = Image.open(src).convert('RGB')
    if im.width > WIDTH:
        im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
    im.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(dst, optimize=True)


def gif(frames, dst, hold=2.2, fade=0.35, width=880):
    # Every frame is padded to the largest size so xfade gets equal inputs.
    ims = [Image.open(os.path.join(shots, f)).convert('RGB') for f in frames]
    w = max(i.width for i in ims); h = max(i.height for i in ims)
    tmp = tempfile.mkdtemp()
    paths = []
    for n, im in enumerate(ims):
        canvas = Image.new('RGB', (w, h), im.getpixel((im.width - 2, im.height - 2)))
        canvas.paste(im, (0, 0))
        p = os.path.join(tmp, f'{n}.png'); canvas.save(p); paths.append(p)
    args = ['ffmpeg', '-y', '-loglevel', 'error']
    for p in paths:
        args += ['-loop', '1', '-t', str(hold + fade), '-i', p]
    chain, last = [], '[0:v]'
    for n in range(1, len(paths)):
        tag = f'[x{n}]'
        chain.append(f'{last}[{n}:v]xfade=transition=fade:duration={fade}:offset={n * hold:.2f}{tag}')
        last = tag
    chain.append(f'{last}fps=10,scale={width}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle')
    subprocess.run(args + ['-filter_complex', ';'.join(chain), dst], check=True)


for dst, src in PNGS.items():
    save_png(os.path.join(shots, src), os.path.join(out, dst))
gif(APP_GIF, os.path.join(out, 'app.gif'))
gif(CONSOLE_GIF, os.path.join(out, 'consola.gif'), hold=2.6, fade=0.15)
for f in sorted(os.listdir(out)):
    print(f'{os.path.getsize(os.path.join(out, f)) // 1024:6d} KB  {f}')
