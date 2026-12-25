# plain.py by poligle (home/hyprlock.nix, nihil-lock-plain)

import argparse

import numpy as np
from PIL import Image


def round_box(px, py, hx, hy, r):
    qx = np.abs(px) - hx + r
    qy = np.abs(py) - hy + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def flat(out, cx, cy, hx, hy, r, scale, fill, line):
    height, width = out.shape[:2]
    x0, x1 = int(max(0, np.floor(cx - hx - 2))), int(min(width, np.ceil(cx + hx + 2)))
    y0, y1 = int(max(0, np.floor(cy - hy - 2))), int(min(height, np.ceil(cy + hy + 2)))
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32) + 0.5
    d = round_box(xx - cx, yy - cy, hx, hy, r)
    cover = np.clip(0.5 - d, 0, 1)[..., None]
    stroke = cover - np.clip(0.5 - (d + scale), 0, 1)[..., None]
    col = fill * (1 - stroke / np.maximum(cover, 1e-4)) + line * (stroke / np.maximum(cover, 1e-4))
    out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - cover) + col * cover


def column(width, scale, wide, ramp, darkness):
    # How dark the login screen's column makes each x: black at most `darkness` across `wide` px
    # in the middle, fading out over a `ramp` of that width at either side, as its gradient does.
    x = (np.arange(width, dtype=np.float32) + 0.5 - width / 2) / scale
    return np.clip((wide / 2 - np.abs(x)) / (wide * ramp), 0, 1) * darkness


def colour(hex):
    return np.array([int(hex[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("wallpaper")
    parser.add_argument("out")
    parser.add_argument("--logical", nargs=2, type=float, required=True)
    parser.add_argument("--flat", nargs=7, metavar=("X", "Y", "W", "H", "R", "FILL", "LINE"))
    parser.add_argument("--dim", type=float, default=1.0)
    parser.add_argument("--column", nargs=3, type=float, metavar=("WIDTH", "RAMP", "DARKNESS"))
    args = parser.parse_args()

    # hyprlock darkens nothing, so the picture is the login screen's: the wallpaper dimmed and the
    # column of text darker, as there.
    img = np.asarray(Image.open(args.wallpaper).convert("RGB"), dtype=np.float32) / 255 * args.dim
    height, width = img.shape[:2]
    sx = width / args.logical[0]
    sy = height / args.logical[1]
    scale = (sx + sy) / 2
    out = img.copy()
    if args.column:
        out *= 1 - column(width, sx, *args.column)[None, :, None]

    if args.flat:
        x, y, w, h, r = map(float, args.flat[:5])
        cx, cy = (x + w / 2) * sx, height - (y + h / 2) * sy
        hx, hy = w * sx / 2, h * sy / 2
        r = min(r * scale, hx, hy)
        flat(out, cx, cy, hx, hy, r, scale, colour(args.flat[5]), colour(args.flat[6]))
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(args.out)


if __name__ == "__main__":
    main()
