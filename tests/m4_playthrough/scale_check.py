"""Checks a real-window screenshot for crisp integer scaling of the 640x360 game view.

Usage: python scale_check.py [--reference=<1x png>] <window png> [<window png> ...]
For each capture: the scale N is the largest whole number with 640N x 360N inside the client area; the
game image is centred (Godot's integer scale mode letterboxes the rest). Every N x N block of the game
image must be one exact colour (no blending, no filtering, no seams); the block grid must start on the
image's first pixel. Saves <png>_1x.png, the image reduced to one pixel per block. With --reference (an
in-engine 1x screenshot of the same view), reports how closely the reduced image matches it, so a capture
of the wrong window cannot pass.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BASE = (640, 360)

reference = None
for arg in sys.argv[1:]:
    if arg.startswith('--reference='):
        reference = np.asarray(Image.open(arg.split('=', 1)[1]).convert('RGB'), dtype=np.int16)

for path in [Path(a) for a in sys.argv[1:] if not a.startswith('--')]:
    img = np.asarray(Image.open(path).convert('RGB'), dtype=np.int16)
    h, w, _ = img.shape
    n = min(w // BASE[0], h // BASE[1])
    gw, gh = BASE[0] * n, BASE[1] * n
    x0, y0 = (w - gw) // 2, (h - gh) // 2
    game = img[y0:y0 + gh, x0:x0 + gw]
    blocks = game.reshape(BASE[1], n, BASE[0], n, 3)
    first = blocks[:, :1, :, :1, :]
    uniform = np.all(blocks == first, axis=(1, 3, 4))
    mismatched_pixels = int(np.count_nonzero(np.any(blocks != first, axis=4)))
    # The same test on a grid shifted by one pixel must fail, or the check proves nothing.
    shifted = img[y0 + 1:y0 + 1 + gh - n, x0 + 1:x0 + 1 + gw - n].reshape(BASE[1] - 1, n, BASE[0] - 1, n, 3)
    shifted_uniform = np.all(shifted == shifted[:, :1, :, :1, :], axis=(1, 3, 4))
    outside = np.concatenate([img[:y0].reshape(-1, 3), img[y0 + gh:].reshape(-1, 3),
                              img[y0:y0 + gh, :x0].reshape(-1, 3), img[y0:y0 + gh, x0 + gw:].reshape(-1, 3)])
    reduced = first.reshape(BASE[1], BASE[0], 3).astype(np.uint8)
    Image.fromarray(reduced).save(path.with_name(path.stem + '_1x.png'))
    print(json.dumps({
        'capture': path.name, 'client': [w, h], 'scale': n, 'game_rect': [x0, y0, gw, gh],
        'blocks': int(uniform.size), 'non_uniform_blocks': int(np.count_nonzero(~uniform)),
        'pixels_differing_from_their_block': mismatched_pixels,
        'distinct_colours': int(len(np.unique(reduced.reshape(-1, 3), axis=0))),
        'shifted_grid_non_uniform_blocks': int(np.count_nonzero(~shifted_uniform)),
        'letterbox_pixels': int(len(outside)),
        'mean_abs_diff_to_reference': None if reference is None else
        round(float(np.abs(reduced.astype(np.int16) - reference).mean()), 2),
        'pixels_within_8_of_reference_pct': None if reference is None else
        round(100 * float(np.all(np.abs(reduced.astype(np.int16) - reference) <= 8, axis=2).mean()), 2),
    }))
