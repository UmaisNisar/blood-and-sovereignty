"""GIF of the M4 playthrough route from the frames saved with `--gif-every=<n>`.

Usage: python make_gif.py <capture dir> <out.gif> [--every-n-th=<k>] [--fps=<f>]
Takes every k-th saved frame (default 1) and plays it at f frames per second (default 20, i.e. real time
for --gif-every=3 at 60 FPS). Each frame gets its own 256-colour palette without dithering, so pixel
edges stay hard; light gradients may band slightly, which is a GIF limit, not the game.
"""
import sys
from pathlib import Path

from PIL import Image

args = dict(a.lstrip('-').split('=', 1) for a in sys.argv[3:] if '=' in a)
src = sorted((Path(sys.argv[1]) / 'gif').glob('g*.png'))[::int(args.get('every-n-th', 1))]
frames = [Image.open(p).convert('RGB').quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
          for p in src]
frames[0].save(sys.argv[2], save_all=True, append_images=frames[1:], loop=0,
               duration=round(1000 / float(args.get('fps', 20))), optimize=False, disposal=1)
print(f'{sys.argv[2]}: {len(frames)} frames, {Path(sys.argv[2]).stat().st_size / 1e6:.1f} MB')
