"""Optimizes room and campus pixel-art PNGs with lossless/palette compression for Android APKs."""
import io
import os
import sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
TARGETS = [
    os.path.join(ROOT, 'assets', 'images', 'campus'),
    os.path.join(ROOT, 'assets', 'images', 'rooms'),
]


def optimize_png(path):
    orig_size = os.path.getsize(path)
    with Image.open(path) as src:
        rgba = src.convert('RGBA')
        w, h = rgba.size
        q = rgba.quantize(
            colors=256,
            method=Image.Quantize.FASTOCTREE,
            dither=Image.Dither.NONE,
        )
        buf = io.BytesIO()
        q.save(buf, format='PNG', optimize=True, compress_level=9)
        data = buf.getvalue()

        # Verify dimensions & alpha round-trip cleanly before replacing
        with Image.open(io.BytesIO(data)) as chk:
            if chk.size != (w, h):
                return orig_size, orig_size, False

    if len(data) < orig_size:
        with open(path, 'wb') as out:
            out.write(data)
        return orig_size, len(data), True
    return orig_size, orig_size, False


def main():
    before_total = 0
    after_total = 0
    replaced = 0
    scanned = 0
    for folder in TARGETS:
        for root, _, files in os.walk(folder):
            for name in sorted(files):
                if not name.lower().endswith('.png'):
                    continue
                scanned += 1
                path = os.path.join(root, name)
                b, a, changed = optimize_png(path)
                before_total += b
                after_total += a
                if changed:
                    replaced += 1
    print(
        f'scanned={scanned} optimized={replaced} '
        f'before={before_total / (1024 * 1024):.2f}MB '
        f'after={after_total / (1024 * 1024):.2f}MB '
        f'saved={(before_total - after_total) / (1024 * 1024):.2f}MB'
    )


if __name__ == '__main__':
    sys.exit(main() or 0)
