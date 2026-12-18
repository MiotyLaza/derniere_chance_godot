#!/usr/bin/env python3
"""Génère la planche des ailes de démon (battements en 4 images).

La planche contient 8 cases de 56 x 64 px :
  - cases 0 à 3 : aile droite (racine de l'aile au point (8, 38)) ;
  - cases 4 à 7 : aile gauche (miroir, racine au point (47, 38)).
Les images sont claires (gris/blanc) pour être teintées dans le jeu avec
`modulate` : rouge pour Vyrelle, violet pour Sylmara.
Les ailes d'Aeliora sont déjà dessinées dans sa feuille : son battement est
fait par le shader de PersonnageSprite.

Usage : python3 tools/gen_ailes.py
"""
import math
import os
from PIL import Image, ImageDraw

W, H = 56, 64
RACINE_X, RACINE_Y = 8, 38
NB_IMAGES = 4
SORTIE = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
ECHELLE = 4  # suréchantillonnage pour des bords propres

# Angles (degrés, positif = vers le bas) de l'aile droite pour les 4 images.
ANGLES = [-34.0, -16.0, 2.0, 22.0]


def _pt(u, v, angle):
    """Point (u vers le bout de l'aile, v vers le haut) tourné autour de la racine."""
    a = math.radians(angle)
    x = RACINE_X + u * math.cos(a) + v * math.sin(a)
    y = RACINE_Y + u * math.sin(a) - v * math.cos(a)
    return (x * ECHELLE, y * ECHELLE)


def _poly(draw, pts, angle, **kw):
    draw.polygon([_pt(u, v, angle) for u, v in pts], **kw)


def _ligne(draw, pts, angle, **kw):
    draw.line([_pt(u, v, angle) for u, v in pts], **kw)


def _arc(a, b, bombe, n=8):
    """Arc de a à b, creusé de `bombe` vers la racine (bord en festons)."""
    pts = []
    for i in range(n + 1):
        t = i / n
        u = a[0] + (b[0] - a[0]) * t
        v = a[1] + (b[1] - a[1]) * t
        d = math.hypot(u, v) or 1.0
        recul = bombe * math.sin(math.pi * t)
        pts.append((u - u / d * recul, v - v / d * recul))
    return pts


def aile_demon(draw, angle):
    """Aile de chauve-souris : membrane, doigts et griffes."""
    membrane = (205, 205, 205, 235)
    membrane_claire = (238, 238, 238, 225)
    os = (250, 250, 250, 255)
    contour = (48, 48, 48, 255)

    # Points caractéristiques dans le repère de l'aile (u vers le bout, v vers le haut).
    coude = (11, 5)
    poignet = (21, 8)
    bout = (32, 11)
    doigts = [bout, (29, -5), (21, -13), (11, -16)]
    racine = (0, 0)

    # Membrane d'un seul tenant : bord supérieur, puis scallops entre les doigts.
    bord_haut = [(0, 2), (4, 5), (9, 8), (15, 10), (22, 11), (28, 12), (32, 11)]
    poly = list(bord_haut)
    for i in range(len(doigts) - 1):
        poly += _arc(doigts[i], doigts[i + 1], 3.6)[1:]
    poly += _arc(doigts[-1], racine, 2.2)[1:]
    _poly(draw, poly, angle, fill=membrane)
    _poly(draw, [(2, 7), (8, 9.5), (15, 10.5), (23, 10.5), (17, 7), (9, 4.5)], angle, fill=membrane_claire)

    # Bras et doigts (os clairs).
    _ligne(draw, [(0, 1), coude, poignet, bout], angle, fill=os, width=int(2.4 * ECHELLE), joint="curve")
    _ligne(draw, [coude, (17, -5), doigts[2]], angle, fill=os, width=int(1.8 * ECHELLE), joint="curve")
    _ligne(draw, [poignet, doigts[1]], angle, fill=os, width=int(1.8 * ECHELLE))
    _ligne(draw, [coude, (7, -8), doigts[3]], angle, fill=os, width=int(1.6 * ECHELLE))

    # Griffes aux bouts des doigts.
    for d in doigts[:-1]:
        pts = [(d[0] - 1.0, d[1] + 1.0), (d[0] + 2.0, d[1] - 2.2), (d[0] + 0.5, d[1] + 1.6)]
        _poly(draw, pts, angle, fill=os)

    # Contour : bord supérieur, scallops et bord inférieur.
    _ligne(draw, poly + [poly[0]], angle, fill=contour, width=int(1.5 * ECHELLE), joint="curve")
    _poly(draw, [(0, 3), (4, 5), (4, -2), (0, -3)], angle, fill=os, outline=contour)


def _dessiner_aile(angle):
    img = Image.new("RGBA", (W * ECHELLE, H * ECHELLE), (0, 0, 0, 0))
    aile_demon(ImageDraw.Draw(img), angle)
    return img.resize((W, H), Image.LANCZOS)


def main():
    planche = Image.new("RGBA", (W * NB_IMAGES * 2, H), (0, 0, 0, 0))
    for i, angle in enumerate(ANGLES):
        droite = _dessiner_aile(angle)
        planche.alpha_composite(droite, (i * W, 0))
        planche.alpha_composite(droite.transpose(Image.FLIP_LEFT_RIGHT), ((NB_IMAGES + i) * W, 0))
    chemin = os.path.join(SORTIE, "ailes_demon.png")
    planche.save(chemin)
    print("écrit", os.path.normpath(chemin), planche.size)


if __name__ == "__main__":
    main()
