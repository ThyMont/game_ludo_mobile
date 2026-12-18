"""Recorta as imagens-mestre (build/icons) nos tamanhos de Android, iOS e web.

Rodar da raiz do projeto, depois de render_icons_test.dart.
"""
import json
from PIL import Image, ImageDraw

M = 'build/icons/'
full = Image.open(M + 'full.png').convert('RGBA')
mask = Image.open(M + 'maskable.png').convert('RGBA')
fg = Image.open(M + 'foreground.png').convert('RGBA')
bg = Image.open(M + 'background.png').convert('RGBA')


def sized(img, px):
    return img.resize((px, px), Image.LANCZOS)


def rounded(img, px, radius=0.22):
    out = sized(img, px)
    m = Image.new('L', (px * 4, px * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        (0, 0, px * 4 - 1, px * 4 - 1), radius=int(px * 4 * radius), fill=255)
    out.putalpha(m.resize((px, px), Image.LANCZOS))
    return out


def circle(img, px):
    out = sized(img, px)
    m = Image.new('L', (px * 4, px * 4), 0)
    ImageDraw.Draw(m).ellipse((0, 0, px * 4 - 1, px * 4 - 1), fill=255)
    out.putalpha(m.resize((px, px), Image.LANCZOS))
    return out


# Android: ícone antigo (quadrado arredondado e redondo) e ícone adaptativo.
res = 'android/app/src/main/res/'
for d, s in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    rounded(full, int(48 * s)).save(f'{res}mipmap-{d}/ic_launcher.png')
    circle(full, int(48 * s)).save(f'{res}mipmap-{d}/ic_launcher_round.png')
    sized(fg, int(108 * s)).save(f'{res}mipmap-{d}/ic_launcher_foreground.png')
    sized(bg, int(108 * s)).save(f'{res}mipmap-{d}/ic_launcher_background.png')

# iOS: sem transparência (a App Store recusa canal alfa).
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset/'
for img in json.load(open(ios + 'Contents.json'))['images']:
    pt = float(img['size'].split('x')[0])
    px = round(pt * int(img['scale'][0]))
    sized(full, px).convert('RGB').save(ios + img['filename'])

# Web.
sized(full, 192).save('web/icons/Icon-192.png')
sized(full, 512).save('web/icons/Icon-512.png')
sized(mask, 192).save('web/icons/Icon-maskable-192.png')
sized(mask, 512).save('web/icons/Icon-maskable-512.png')
rounded(full, 32).save('web/favicon.png')
