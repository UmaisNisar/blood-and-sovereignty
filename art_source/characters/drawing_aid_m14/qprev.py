import abilities_adrian as A
from common import sheet_preview
from view import grid_img
from PIL import Image
lg = dict(A.LG_ADRIAN)
def gi(g, legend): return grid_img(["".join(x) for x in g], legend)
sheet_preview('q_feed.png', A.feed(), lg, 2, k=6)
rim = A.frenzy_rim('idle')
out = Image.new('RGBA', (6 * 34, 32), (92, 96, 107, 255))
k = 0
for i, r in enumerate(A.ROWS):
    for b in (0, 1):
        f = rim[(b * 3 + i) * 4][1]
        out.alpha_composite(gi(A.IDLE[f'idle_{r}_0'], lg), (k * 34, 0)); out.alpha_composite(gi(f, A.RIM_LEGEND), (k * 34, 0)); k += 1
out.resize((out.width * 6, out.height * 6), Image.NEAREST).save('q_rim.png')
b = A.frenzy_on() + A.frenzy_off()
s = Image.new('RGBA', (8 * 50, 32), (92, 96, 107, 255))
for i, (n, g) in enumerate(b):
    s.alpha_composite(gi(A.IDLE['idle_down_0'], lg), (i * 50 + 8, -4))
    s.alpha_composite(gi(g, A.BURST_LEGEND), (i * 50, 0))
s.resize((s.width * 4, s.height * 4), Image.NEAREST).save('q_burst.png')
