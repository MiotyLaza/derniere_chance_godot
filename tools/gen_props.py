"""Génère les petits objets (verres, pièces, étoiles, portes...) dans assets/sprites/.
Usage : py tools/gen_props.py
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from artlib import *

OUTDIR = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites')


def save(im, name):
    os.makedirs(OUTDIR, exist_ok=True)
    im.save(os.path.join(OUTDIR, name + '.png'))


def verre(body, hi, liquid_top=3, w=14, h=18):
    im = new(w, h)
    # trapèze du verre
    for y in range(h - 2):
        inset = int((y / (h - 2)) * 2)
        rect(im, 1 + inset, y + 1, w - 2 - inset, y + 1, body)
    rect(im, 1, 1 + liquid_top, w - 2, 1 + liquid_top, shade(body, 1.35))
    rect(im, 3, 4, 4, h - 6, hi)
    rect(im, 2, h - 2, w - 3, h - 1, shade(body, 0.7))
    return outline(im)


def balle():
    im = new(8, 8)
    ellipse(im, 1, 1, 6, 6, hx('FFFFFF'))
    rect(im, 1, 3, 6, 4, hx('E04A4A'))
    px(im, 2, 2, hx('FFFFFF')); px(im, 5, 5, hx('C9CFEA'))
    return outline(im)


def piece():
    im = new(10, 10)
    ellipse(im, 1, 1, 8, 8, OR)
    ellipse(im, 3, 3, 6, 6, hx('D49B1C'))
    px(im, 2, 3, hx('FFF3B0')); px(im, 3, 2, hx('FFF3B0'))
    return outline(im)


def coton():
    im = new(14, 12)
    for (cx, cy, r) in ((4, 6, 3), (8, 5, 3), (10, 7, 3), (6, 8, 3)):
        ellipse(im, cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1, hx('FFFFFF'))
    rect(im, 4, 9, 11, 9, hx('D6D9EE'))
    px(im, 5, 4, hx('EAF0FF'))
    return outline(im)


def etoile(c=OR, d=hx('D49B1C')):
    im = new(16, 16)
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 7 if i % 2 == 0 else 3
        pts.append((8 + r * math.cos(a), 8 + r * math.sin(a)))
    ImageDraw.Draw(im).polygon(pts, fill=c)
    px(im, 7, 5, hx('FFF3B0')); px(im, 8, 4, hx('FFF3B0'))
    rect(im, 7, 10, 9, 11, d)
    return outline(im)


def cristal():
    im = new(12, 16)
    ImageDraw.Draw(im).polygon([(6, 1), (10, 5), (10, 10), (6, 14), (2, 10), (2, 5)], fill=hx('8E6BE8'))
    ImageDraw.Draw(im).polygon([(6, 1), (10, 5), (6, 7), (2, 5)], fill=hx('C5B0FF'))
    rect(im, 6, 7, 9, 10, hx('6A47C4'))
    px(im, 4, 4, hx('FFFFFF'))
    return outline(im)


def bonbon():
    im = new(14, 10)
    ellipse(im, 4, 1, 9, 8, hx('E0568C'))
    rect(im, 5, 3, 8, 4, hx('FFFFFF'))
    ImageDraw.Draw(im).polygon([(0, 1), (4, 4), (4, 5), (0, 8)], fill=hx('F5C842'))
    ImageDraw.Draw(im).polygon([(13, 1), (9, 4), (9, 5), (13, 8)], fill=hx('F5C842'))
    return outline(im)


def loupe():
    im = new(14, 14)
    ellipse(im, 1, 1, 8, 8, hx('BFE3FF'))
    ellipse(im, 3, 3, 6, 6, hx('E8F6FF'))
    # anneau
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 8, 8], outline=OR)
    line(im, 8, 8, 12, 12, hx('7A4A22'))
    line(im, 9, 8, 12, 11, hx('9C6A38'))
    return outline(im)


def chocolat():
    im = new(14, 12)
    rect(im, 1, 2, 12, 9, hx('6A3A1E'))
    for gx in range(1, 13, 4):
        rect(im, gx, 2, gx, 9, hx('4A2610'))
    for gy in (5, 8):
        rect(im, 1, gy, 12, gy, hx('4A2610'))
    rect(im, 2, 3, 3, 3, hx('9C6A44'))
    rect(im, 0, 0, 13, 1, OR)  # papier doré
    return outline(im)


def porte(col, glow, doree=False):
    w, h = 30, 44
    im = new(w, h)
    # cadre
    rect(im, 0, 4, w - 1, h - 1, hx('2A2F55'))
    ellipse(im, 0, 0, w - 1, 12, hx('2A2F55'))
    rect(im, 2, 5, w - 3, h - 1, shade(col, 0.55))
    ellipse(im, 2, 2, w - 3, 12, shade(col, 0.55))
    # panneau de porte
    rect(im, 4, 6, w - 5, h - 1, col)
    ellipse(im, 4, 3, w - 5, 12, col)
    rect(im, 4, 6, 6, h - 1, shade(col, 1.25))
    rect(im, w - 7, 6, w - 5, h - 1, shade(col, 0.8))
    # moulures
    rect(im, 8, 16, w - 9, 24, shade(col, 0.82)); rect(im, 9, 17, w - 10, 23, col)
    rect(im, 8, 28, w - 9, 38, shade(col, 0.82)); rect(im, 9, 29, w - 10, 37, col)
    # poignée
    ellipse(im, w - 11, 25, w - 8, 28, OR)
    px(im, w - 10, 25, hx('FFF3B0'))
    # clé de voûte
    rect(im, w // 2 - 1, 0, w // 2, 2, OR)
    if doree:
        for (x, y) in ((6, 10), (w - 8, 10), (w // 2 - 1, 6)):
            rect(im, x, y, x + 1, y + 1, hx('FFF3B0'))
    return outline(im)


def comptoir():
    w, h = 56, 28
    im = new(w, h)
    rect(im, 0, 6, w - 1, h - 1, hx('8A5A3A'))
    rect(im, 0, 0, w - 1, 7, hx('E8D8B8'))       # plateau
    rect(im, 0, 7, w - 1, 8, hx('C9B48A'))
    for x in range(4, w, 10):
        rect(im, x, 11, x + 6, h - 3, hx('A67048')); rect(im, x, 11, x, h - 3, hx('C48C5E'))
    rect(im, 0, h - 2, w - 1, h - 1, hx('5A3A24'))
    # objets sur le plateau : cristal et fioles
    paste(im, cristal().resize((6, 8), Image.NEAREST), 8, -1 + 1)
    rect(im, 24, 2, 28, 5, hx('E0568C')); rect(im, 32, 1, 35, 5, hx('6FD1E8')); rect(im, 40, 2, 44, 5, hx('F5C842'))
    return outline(im)


def main():
    save(verre(hx('E0902B'), hx('FFD38A')), 'verre')
    save(verre(hx('9FD8F0'), hx('FFFFFF'), 5), 'verre_eau')
    save(balle(), 'balle')
    save(piece(), 'piece')
    save(coton(), 'coton')
    save(etoile(), 'etoile')
    save(cristal(), 'cristal')
    save(bonbon(), 'bonbon')
    save(loupe(), 'loupe')
    save(chocolat(), 'chocolat')
    save(porte(AMBRE, AMBRE), 'porte_ambre')
    save(porte(VERT, VERT), 'porte_verte')
    save(porte(ROUGE, ROUGE), 'porte_rouge')
    save(porte(OR, OR, True), 'porte_doree')
    save(comptoir(), 'comptoir')
    print('props ok')


if __name__ == '__main__':
    main()
