"""M4 camera-jitter analysis of a playthrough recording, adapted from the M2 method (TDD 2.2).

Usage: python jitter_analyse.py <capture dir> [--route <normal-run capture dir>]
The capture dir comes from `playthrough.tscn -- --capture=<dir> --measure` (flicker frozen, Adrian drawn
unshaded); it holds record.jsonl, sprites/ and the stretch_*/ PNG frames. Writes results.json there and
prints it. With --route, also checks that the normal run's logged motion is identical frame for frame.

Per camera stretch:
  World:   best whole-pixel shift between consecutive frames (figure, prompt panel, HUD and animated tiles masked
           out), compared with the logged camera step. M2's "world jitter frames" become exact mismatches,
           because the logged camera is already whole pixels.
  Shimmer: share of pixels that still differ after that rigid shift (M2 definition, tolerance 2/255).
  Figure:  Adrian is animated, so M2's fixed template becomes the logged animation frame (flipped when
           the log says so) taken from sprites/. It is matched exactly (tolerance 2/255) in a +-2 px window
           around the position predicted from the log, floor(player + 0.5) + sprite offset + canvas origin.
           Unshaded, the sprite renders with its texture colours, so a texel-perfect draw scores 1.0.
           Reports frames where the best match is not the prediction, and texel integrity.
  Screen motion of the figure: M2's reversals (sign changes of the on-screen step), compared with the
           reversals of the continuous lag path (player - smoothed camera), which are legitimate (the
           camera catching up after a stop or turn). A "blip" is a 1 px step undone within 3 frames: the
           shake signature M2 measured with Camera2D smoothing.
  Figure vs world: the figure's position relative to the rendered world against floor(player + 0.5).
Over the whole route: the camera and canvas origin are whole pixels in every frame, and the camera equals
the TDD 2.2 rule px(target) - px(target - s), with px(v) = floor(v + 0.5).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

TOL = 2  # per-channel tolerance for "same pixel" (8-bit)
MARGIN = 6
FIG = 32  # Adrian's frame size
VIEW = np.array([640.0, 360.0])


def px(v):
    return np.floor(np.asarray(v, dtype=float) + 0.5)


def load(d):
    lines = [json.loads(x) for x in (d / 'record.jsonl').read_text().splitlines() if x.strip()]
    return lines[0], lines[1:]


def template(d, row, cache={}):
    key = (str(d), row['anim'], row['frame'], row['flip'])
    if key not in cache:
        t = np.asarray(Image.open(d / 'sprites' / f"{row['anim']}_{row['frame']}.png").convert('RGBA'), dtype=np.int16)
        cache[key] = t[:, ::-1] if row['flip'] else t
    return cache[key]


def best_rounded_mismatch(ideal, rendered):
    """Frames where the rendered step differs from floor(ideal + c), best constant c (M2)."""
    best = None
    rsteps = np.diff(rendered)
    for c in np.linspace(0, 1, 101, endpoint=False):
        m = int(np.count_nonzero(np.diff(np.floor(ideal + c)) != rsteps))
        best = m if best is None else min(best, m)
    return best


def reversals(path, eps=1e-6):
    steps = [s for s in np.diff(path) if abs(s) > eps]
    return int(sum(1 for a, b in zip(steps, steps[1:]) if np.sign(a) != np.sign(b)))


def blips(path, window=3):
    """A nonzero step undone by the opposite step within `window` frames."""
    steps = np.diff(path)
    count = 0
    for i, s in enumerate(steps):
        if s != 0 and any(t == -s for t in steps[i + 1:i + 1 + window]):
            count += 1
    return count


def predicted_figure(row):
    return (px(row['player']) + np.array(row['offset']) + np.array(row['origin'])).astype(int)


def analyse_stretch(d, meta, rows):
    frames = np.stack([np.asarray(Image.open(d / r['png']).convert('RGB'), dtype=np.int16) for r in rows])
    n, h, w, _ = frames.shape
    origin = np.array([r['origin'] for r in rows])
    pred = np.array([predicted_figure(r) for r in rows])

    # --- figure: exact match of the logged animation frame near the predicted position ---
    F = np.zeros((n, 2), dtype=int)
    integrity = np.zeros(n)
    for t, r in enumerate(rows):
        tmpl = template(d, r)
        opaque, rgb = tmpl[..., 3] > 0, tmpl[..., :3]
        best = (-1.0, 0, 0)
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                x, y = pred[t] + (dx, dy)
                if x < 0 or y < 0 or x + FIG > w or y + FIG > h:
                    continue
                same = np.all(np.abs(frames[t, y:y + FIG, x:x + FIG] - rgb) <= TOL, axis=-1) & opaque
                score = same.sum() / opaque.sum()
                if score > best[0]:
                    best = (score, x, y)
        integrity[t], F[t] = best[0], best[1:]

    # --- world: rigid shift between consecutive frames ---
    pr = meta['prompt_rect']
    hud = meta.get('hud_rect') or []  # M8: the HUD panel, static UI like the prompt; absent in older captures
    tiles = np.array(meta['animated_tiles'].get(rows[0]['loc'], [0, 0, 0, 0]), dtype=float)
    steps = np.zeros((n, 2), dtype=int)
    shimmer = np.zeros(n)
    for t in range(1, n):
        a, b = frames[t - 1], frames[t]
        mask = np.ones((h, w), bool)
        mask[:MARGIN], mask[-MARGIN:], mask[:, :MARGIN], mask[:, -MARGIN:] = False, False, False, False
        for fx, fy in (F[t], F[t - 1], pred[t], pred[t - 1]):
            mask[max(0, fy - 3):fy + FIG + 3, max(0, fx - 3):fx + FIG + 3] = False
        mask[int(pr[1]) - 2:int(pr[1] + pr[3]) + 2, int(pr[0]) - 2:int(pr[0] + pr[2]) + 2] = False
        if len(hud) == 4:
            mask[max(0, int(hud[1]) - 2):int(hud[1] + hud[3]) + 2, max(0, int(hud[0]) - 2):int(hud[0] + hud[2]) + 2] = False
        if tiles[2] > 0:
            for o in (origin[t], origin[t - 1]):
                y0 = int(max(0, tiles[1] + o[1] - 1))
                mask[y0:, :] = False  # animated tiles span the full width below their top edge here
        d_cam = (origin[t] - origin[t - 1]).astype(int)
        best = None
        for dy in range(d_cam[1] - 1, d_cam[1] + 2):
            for dx in range(d_cam[0] - 1, d_cam[0] + 2):
                ys, ye, xs, xe = max(0, dy), min(h, h + dy), max(0, dx), min(w, w + dx)
                m = mask[ys:ye, xs:xe]
                bad = (np.abs(b[ys:ye, xs:xe] - a[ys - dy:ye - dy, xs - dx:xe - dx]).max(axis=-1) > TOL) & m
                frac = bad.sum() / max(1, m.sum())
                if best is None or frac < best[0]:
                    best = (frac, dx, dy)
        shimmer[t], steps[t] = best[0], best[1:]
    W = np.cumsum(steps, axis=0)
    cam_steps = np.diff(origin, axis=0).astype(int)

    cam = np.array([r['camera'] for r in rows])
    res = {'frames': n, 'first_frame': rows[0]['f'], 'location': rows[0]['loc'],
           'devices': sorted({r['device'] for r in rows}),
           'camera_x_range': [float(cam[:, 0].min()), float(cam[:, 0].max())],
           'camera_y_range': [float(cam[:, 1].min()), float(cam[:, 1].max())],
           'world_step_vs_camera_mismatch_frames': int(np.count_nonzero(np.any(steps[1:] != cam_steps, axis=1))),
           'shimmer_mean_pct': round(100 * float(shimmer[1:].mean()), 4),
           'shimmer_max_pct': round(100 * float(shimmer[1:].max()), 4),
           'frames_with_shimmer': int(np.count_nonzero(shimmer[1:] > 0.0005)),
           'figure_at_prediction_frames': int(np.count_nonzero(np.all(F == pred, axis=1))),
           'figure_intact_frames': int(np.count_nonzero(integrity >= 0.999)),
           'figure_min_integrity': round(float(integrity.min()), 3),
           'figure_not_intact_at': [int(rows[t]['f']) for t in np.flatnonzero(integrity < 0.999)][:20],
           'figure_not_intact_player_x': sorted({int(rows[t]['player'][0]) for t in np.flatnonzero(integrity < 0.999)})[:3]
           + sorted({int(rows[t]['player'][0]) for t in np.flatnonzero(integrity < 0.999)})[-3:]}
    lag = np.array([np.array(r['player']) - np.array(r['smoothed']) for r in rows])
    fig_world = np.array([px(r['player']) + np.array(r['offset']) for r in rows])
    player = np.array([r['player'] for r in rows])
    for ax, name in ((0, 'x'), (1, 'y')):
        res[f'fig_screen_moves_{name}'] = int(np.count_nonzero(np.diff(F[:, ax])))
        res[f'fig_screen_reversals_{name}'] = reversals(F[:, ax])
        res[f'lag_path_reversals_{name}'] = reversals(lag[:, ax])
        res[f'fig_screen_blips_{name}'] = blips(F[:, ax])
        rel = F[:, ax] - W[:, ax]
        res[f'fig_vs_world_mismatch_frames_{name}'] = int(np.count_nonzero(
            np.diff(rel) != np.diff(fig_world[:, ax])))
        res[f'fig_vs_world_jitter_frames_{name}'] = best_rounded_mismatch(
            player[:, ax] + np.array([r['offset'][ax] for r in rows]), rel - rel[0] + fig_world[0, ax])
    return res


def route_checks(rows):
    live = [r for r in rows if r['loc']]
    cam = np.array([r['camera'] for r in live])
    origin = np.array([r['origin'] for r in live])
    rule = np.array([px(r['player']) - px(np.array(r['player']) - np.array(r['smoothed'])) for r in live])
    return {'route_frames': len(rows), 'frames_in_a_location': len(live),
            'camera_whole_pixel_frames': int(np.count_nonzero(np.all(cam == np.round(cam), axis=1))),
            'origin_whole_pixel_frames': int(np.count_nonzero(np.all(origin == np.round(origin), axis=1))),
            'origin_equals_view_centre_minus_camera_frames': int(np.count_nonzero(np.all(origin == VIEW / 2 - cam, axis=1))),
            'camera_follows_px_rule_frames': int(np.count_nonzero(np.all(cam == rule, axis=1))),
            'locations': sorted({r['loc'] for r in live}),
            'devices': sorted({r['device'] for r in rows})}


def same_motion(a_rows, b_rows):
    keys = ['loc', 'player', 'camera', 'smoothed', 'origin', 'anim', 'frame', 'flip', 'facing']
    if len(a_rows) != len(b_rows):
        return f'frame counts differ: {len(a_rows)} vs {len(b_rows)}'
    return sum(1 for a, b in zip(a_rows, b_rows) if any(a[k] != b[k] for k in keys))


if __name__ == '__main__':
    root = Path(sys.argv[1])
    meta, rows = load(root)
    out = {'meta': {k: meta[k] for k in ('adapter', 'renderer', 'snap_transforms', 'measure', 'controllers')},
           'route': route_checks(rows)}
    if '--route' in sys.argv:
        out['route']['frames_differing_from_normal_run'] = same_motion(rows, load(Path(sys.argv[sys.argv.index('--route') + 1]))[1])
    for stretch in sorted({r['png'].split('/')[0] for r in rows if 'png' in r}):
        out[stretch] = analyse_stretch(root, meta, [r for r in rows if r.get('png', '').startswith(stretch + '/')])
    (root / 'results.json').write_text(json.dumps(out, indent=1))
    print(json.dumps(out, indent=1))
