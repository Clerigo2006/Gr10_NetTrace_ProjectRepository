"""Imports the 8-way v4 character sheets (384x576, 8x8 of 48x72) and refreshes 48x48 portraits."""
import io
import json
import os
import zipfile

from PIL import Image

ZIP_PATH = (
    r'C:\Users\CLERIGO\.gemini\antigravity\brain\c021106c-8c14-41c4-a1b2-694633292c0d'
    r'\.user_uploaded\media_1796179193069_189a3f1a.zip'
)
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
CHARS_DIR = os.path.join(ROOT, 'assets', 'images', 'characters')
PORTS_DIR = os.path.join(ROOT, 'assets', 'images', 'portraits')


def main():
    os.makedirs(CHARS_DIR, exist_ok=True)
    os.makedirs(PORTS_DIR, exist_ok=True)

    with zipfile.ZipFile(ZIP_PATH) as z:
        manifest = json.loads(z.read('cast_manifest.json').decode('utf-8'))
        ids = [entry['id'] for entry in manifest]

        with open(os.path.join(CHARS_DIR, 'cast_manifest.json'), 'w', encoding='utf-8') as f:
            json.dump(manifest, f, indent=2)

        for cid in ids:
            sheet_name = f'{cid}.png'
            meta_name = f'{cid}.json'
            raw_png = z.read(sheet_name)
            with Image.open(io.BytesIO(raw_png)) as im:
                rgba = im.convert('RGBA')
                assert rgba.size == (384, 576), f'{sheet_name}: {rgba.size}'

                # Extract front-facing Row 4 ('S', y=288) upper-body portrait into 48x48
                y0 = 4 * 72 + (22 if cid == 'ping' else 0)
                crop_h = 46 if cid == 'ping' else 48
                face_crop = rgba.crop((0, y0, 48, min(576, y0 + crop_h)))
                portrait = Image.new('RGBA', (48, 48), (16, 26, 46, 255))
                if face_crop.height < 48:
                    portrait.alpha_composite(face_crop, dest=(0, (48 - face_crop.height) // 2))
                else:
                    portrait.alpha_composite(face_crop, dest=(0, 0))
                p_q = portrait.quantize(colors=128, method=Image.Quantize.FASTOCTREE,
                                        dither=Image.Dither.NONE)
                p_q.save(os.path.join(PORTS_DIR, sheet_name), optimize=True, compress_level=9)

                # Palette-optimize 384x576 sheet cleanly without losing pixel alpha
                s_q = rgba.quantize(colors=256, method=Image.Quantize.FASTOCTREE,
                                    dither=Image.Dither.NONE)
                buf = io.BytesIO()
                s_q.save(buf, format='PNG', optimize=True, compress_level=9)
                opt_bytes = buf.getvalue()
                with open(os.path.join(CHARS_DIR, sheet_name), 'wb') as out:
                    out.write(opt_bytes if len(opt_bytes) < len(raw_png) else raw_png)

            with open(os.path.join(CHARS_DIR, meta_name), 'wb') as out:
                out.write(z.read(meta_name))

    print(f'Imported {len(ids)} 8-way characters into {CHARS_DIR} and {PORTS_DIR}')


if __name__ == '__main__':
    main()
