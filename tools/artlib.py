"""Bibliothèque de dessin pixel art pour « Dernière Tournée ».
Tout est dessiné à la taille native (1 pixel = 1 pixel), puis affiché x4 dans Godot (filtre Nearest).
Style : pixel art à la Pokémon GBA, contours bleu nuit, couleurs saturées (palette du scénario).
"""
from PIL import Image, ImageDraw

def hx(s, a=255):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

# Palette du scénario
OUT = hx('1B1F3B')      # bleu nuit : contours
CREME = hx('F4F1EA')
AMBRE = hx('E0902B')
VERT = hx('2E8B57')
ROUGE = hx('B3243B')
OR = hx('F5C842')
SKIN = hx('F2C9A0'); SKIN_D = hx('D9A07A')
CLEAR = (0, 0, 0, 0)

def shade(c, f):
    """f<1 assombrit, f>1 éclaircit."""
    r, g, b, a = c
    if f < 1:
        return (int(r * f), int(g * f), int(b * f), a)
    k = f - 1
    return (int(r + (255 - r) * k), int(g + (255 - g) * k), int(b + (255 - b) * k), a)

def new(w, h, c=CLEAR):
    return Image.new('RGBA', (w, h), c)

def rect(img, x0, y0, x1, y1, c):
    """Rectangle plein, bornes incluses."""
    ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], fill=c)

def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)

def line(img, x0, y0, x1, y1, c):
    ImageDraw.Draw(img).line([x0, y0, x1, y1], fill=c)

def ellipse(img, x0, y0, x1, y1, c):
    ImageDraw.Draw(img).ellipse([x0, y0, x1, y1], fill=c)

def outline(img, col=OUT, diag=False):
    """Ajoute un contour 1px autour des pixels opaques."""
    w, h = img.size
    src = img.copy()
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0:
                n = [(x+1, y), (x-1, y), (x, y+1), (x, y-1)]
                if diag:
                    n += [(x+1, y+1), (x-1, y-1), (x+1, y-1), (x-1, y+1)]
                for nx, ny in n:
                    if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 0 and src.getpixel((nx, ny)) != col:
                        img.putpixel((x, y), col)
                        break
    return img

def pad(img, p=1):
    out = new(img.width + 2 * p, img.height + 2 * p)
    out.paste(img, (p, p))
    return out

def paste(dst, src, x, y):
    dst.alpha_composite(src, (x, y))

def checker(img, x0, y0, x1, y1, c1, c2, s=8):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(img, x, y, c1 if ((x - x0) // s + (y - y0) // s) % 2 == 0 else c2)

def dither(img, x0, y0, x1, y1, c, phase=0):
    """Trame 1 pixel sur 2 (damier) pour les dégradés pixel art."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x + y + phase) % 2 == 0:
                px(img, x, y, c)

def noise(img, x0, y0, x1, y1, c, density, seed=1):
    import random
    r = random.Random(seed)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if r.random() < density:
                px(img, x, y, c)
