# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///

"""Generate platform icons from assets/images/Icon-app.png."""

import argparse
import re
from io import BytesIO
from pathlib import Path

from PIL import Image

APP = Path(__file__).resolve().parents[1]
MASTER = APP / 'assets/images/Icon-app.png'
ARTWORK_BACKGROUND = '#f8edf1'
RESAMPLE = Image.Resampling.LANCZOS


def render_icons(master):
    opaque = Image.new('RGBA', master.size, ARTWORK_BACKGROUND)
    opaque.alpha_composite(master)
    ios = APP / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for path in sorted(ios.glob('Icon-App-*.png')):
        points, scale = re.fullmatch(r'Icon-App-([\d.]+)x[\d.]+@(\d)x', path.stem).groups()
        size = int(float(points) * int(scale))
        yield path, opaque.convert('RGB').resize((size, size), RESAMPLE), 'PNG', {}

    for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                          ('xxhdpi', 144), ('xxxhdpi', 192)]:
        path = APP / f'android/app/src/main/res/mipmap-{density}/ic_launcher.png'
        yield path, master.resize((size, size), RESAMPLE), 'PNG', {}

    macos = APP / 'macos/Runner/Assets.xcassets/AppIcon.appiconset'
    for size in (16, 32, 64, 128, 256, 512, 1024):
        yield macos / f'app_icon_{size}.png', master.resize((size, size), RESAMPLE), 'PNG', {}

    yield APP / 'web/favicon.png', master.resize((32, 32), RESAMPLE), 'PNG', {}
    for size in (192, 512):
        yield APP / f'web/icons/Icon-{size}.png', master.resize((size, size), RESAMPLE), 'PNG', {}
        canvas = Image.new('RGBA', (size, size), ARTWORK_BACKGROUND)
        edge = round(size * .62)
        offset = (size - edge) // 2
        canvas.alpha_composite(master.resize((edge, edge), RESAMPLE), (offset, offset))
        yield APP / f'web/icons/Icon-maskable-{size}.png', canvas.convert('RGB'), 'PNG', {}

    windows = APP / 'windows/runner/resources/app_icon.ico'
    sizes = [(size, size) for size in (16, 24, 32, 48, 64, 128, 256)]
    yield windows, master, 'ICO', {'sizes': sizes}


def animation_matches(master):
    menu = MASTER.parent / 'menu_ali'
    with Image.open(menu / 'closeup_moon_fan.webp') as atlas, Image.open(menu / 'collapsed.webp') as collapsed:
        size = atlas.height
        if atlas.width != size * 24:
            return False
        for source, indices in [(master, (11, 12)), (collapsed, (0, 23))]:
            expected = source.convert('RGBA').resize((size, size), RESAMPLE).tobytes()
            for index in indices:
                box = (index * size, 0, (index + 1) * size, size)
                if atlas.crop(box).convert('RGBA').tobytes() != expected:
                    return False
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify generated icons and menu endpoints.')
    args = parser.parse_args()
    with Image.open(MASTER) as source:
        if source.format != 'PNG' or source.size != (1024, 1024):
            parser.error('assets/images/Icon-app.png must be a 1024 × 1024 PNG')
        master = source.convert('RGBA')

    count = 0
    stale = []
    for path, icon, fmt, options in render_icons(master):
        count += 1
        encoded = BytesIO()
        icon.save(encoded, format=fmt, **options)
        data = encoded.getvalue()
        if args.check:
            if not path.is_file() or path.read_bytes() != data:
                stale.append(path.relative_to(APP))
        else:
            path.write_bytes(data)
    if args.check:
        for path in stale:
            print(f'Out of date: {path}')
        if not animation_matches(master):
            print('Out of date: menu animation endpoints differ from the source PNGs')
            return 1
        if stale:
            return 1
    print(f'{"Checked" if args.check else "Generated"} {count} platform icons.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
