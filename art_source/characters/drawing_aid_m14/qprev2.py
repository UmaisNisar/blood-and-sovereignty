import abilities_fx as F
from common import sheet_preview
from view import grid_img, strip
from PIL import Image
sheet_preview('q_tendril.png', F.tendril() + F.CLAW + F.bolt() + F.IMPACT, F.FX_LEGEND, 7, k=8)
sheet_preview('q_icons.png', F.icons(), F.ICON_LEGEND, 6, k=8)
# tiled tendril with claw, 1x and 4x on cobbles
tile = Image.open('R:/repos/blood-and-sovereignty/assets/environment/street_tiles.png').convert('RGBA').crop((0,0,16,16))
im = Image.new('RGBA', (96, 48))
for y in range(0, 48, 16):
    for x in range(0, 96, 16): im.paste(tile, (x, y))
for fi, (n, g) in enumerate(F.tendril()):
    for k in range(4): im.alpha_composite(grid_img([''.join(r) for r in g], F.FX_LEGEND), (k * 16, fi * 16))
    im.alpha_composite(grid_img([''.join(r) for r in F.CLAW[fi][1]], F.FX_LEGEND), (64, fi * 16))
im.resize((im.width * 5, im.height * 5), Image.NEAREST).save('q_tiled.png')
import guard, keeper
sheet_preview('q_bind.png', [(n, g) for n, g in F.bind()], F.FX_LEGEND, 3, k=6)
sheet_preview('q_int_g.png', F.interrupted('guard'), guard.LG, 2, k=5)
sheet_preview('q_int_k.png', F.interrupted('keeper'), keeper.LG, 2, k=5)
# bind over guard
out = Image.new('RGBA', (3 * 34, 32), (92, 96, 107, 255))
for i, (n, g) in enumerate(F.bind()):
    out.alpha_composite(grid_img([''.join(r) for r in guard.IDLE['idle_down_0']], guard.LG), (i * 34, 0))
    out.alpha_composite(grid_img([''.join(r) for r in g], F.FX_LEGEND), (i * 34, 0))
out.resize((out.width * 6, out.height * 6), Image.NEAREST).save('q_bind_on.png')
