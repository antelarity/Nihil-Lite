# Render one asciispace scene to a static PNG at build time.
import io
import subprocess
import sys
from pathlib import Path

from PIL import Image

engine, scene_dir, width, height, output = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]

proc = subprocess.Popen(
    [engine, "--lock", scene_dir, str(width), str(height), "0"],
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
image = Image.open(io.BytesIO(data)).convert("RGB")
image.save(output, format="PNG")
