#!/usr/bin/env python3
# Render a custom wallpaper image in any supported mode.

import importlib.util
import io
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image


ASCII = os.environ["NIHIL_ASCII"]
DOTMATRIX = os.environ["NIHIL_DOTMATRIX"]
IMAGE_SCENE = os.environ["NIHIL_IMAGE_SCENE"]


def load_dotmatrix():
    spec = importlib.util.spec_from_file_location("dotmatrix", DOTMATRIX)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def open_image(path):
    image = Image.open(path)
    image.seek(0)
    image.load()
    return image


def gray_pgm(path, target):
    image = open_image(path).convert("RGB").convert("L")
    image.thumbnail((1280, 720), Image.LANCZOS)
    data = image.tobytes()
    out = Path(target)
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_name(f".{out.name}.{os.getpid()}.tmp")
    tmp.write_bytes(f"P5\n{image.width} {image.height}\n255\n".encode("ascii") + data)
    os.replace(tmp, out)


def save_png(image, path):
    out = Path(path)
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_name(f".{out.name}.{os.getpid()}.tmp")
    image.save(tmp, format="PNG")
    os.replace(tmp, out)


def render_ascii(source, width, height):
    with tempfile.TemporaryDirectory() as scene:
        scene_path = Path(scene)
        (scene_path / "scene").write_text(IMAGE_SCENE + "\n")
        gray_pgm(source, scene_path / "image.gray")
        proc = subprocess.Popen(
            [ASCII, "--lock", scene, str(width), str(height), "0"],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        line = proc.stdout.readline().strip()
        if not line:
            _, err = proc.communicate(timeout=5)
            raise SystemExit(f"asciispace did not render: {err}")
        path = line.split()[0]
        try:
            data = Path(path).read_bytes()
        finally:
            proc.kill()
            proc.wait()
    if not data.startswith(b"BM"):
        raise SystemExit("asciispace returned no BMP")
    return Image.open(io.BytesIO(data)).convert("RGB")


def parse_spec(spec):
    name, rest = spec.split(":", 1)
    parts = rest.split(":")
    width, height = (int(value) for value in parts[0].lower().split("x"))
    pitch = int(parts[1]) if len(parts) > 1 else 9
    return name, width, height, pitch


def render(source, mode, outdir, specs):
    image = open_image(source)
    dotmatrix = load_dotmatrix() if mode == "dots" else None
    for name, width, height, pitch in specs:
        if mode == "ascii":
            frame = render_ascii(source, width, height)
        elif mode == "dots":
            frame = dotmatrix.render(image, width, height, pitch).convert("RGB")
        elif mode == "image":
            frame = dotmatrix_cover(image, width, height)
        else:
            raise SystemExit(f"unknown wallpaper mode: {mode}")
        save_png(frame, Path(outdir) / f"{name}.png")


def dotmatrix_cover(image, width, height):
    scale = max(width / image.width, height / image.height)
    resized = image.resize((round(image.width * scale), round(image.height * scale)), Image.LANCZOS)
    left = (resized.width - width) // 2
    top = (resized.height - height) // 2
    return resized.crop((left, top, left + width, top + height)).convert("RGB")


def main():
    args = sys.argv[1:]
    if not args:
        raise SystemExit("usage: nihil-wallpaper-render render|gray ...")
    command = args[0]
    if command == "gray":
        source, outdir = args[1], args[2]
        gray_pgm(source, Path(outdir) / "image.gray")
        return
    if command != "render":
        raise SystemExit(f"unknown command: {command}")
    source, mode, outdir = args[1], args[2], args[3]
    specs = []
    i = 4
    while i < len(args):
        if args[i] == "--output":
            specs.append(parse_spec(args[i + 1]))
            i += 2
        else:
            raise SystemExit(f"unexpected argument: {args[i]}")
    Path(outdir).mkdir(parents=True, exist_ok=True)
    render(source, mode, outdir, specs)


if __name__ == "__main__":
    main()
