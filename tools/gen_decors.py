"""Génère les décors (320x180, affichés x4 = 1280x720) dans assets/sprites/decor_*.png.
Usage : py tools/gen_decors.py
Les rectangles d'obstacles correspondants sont déclarés dans les scènes (propriété `obstacles` du Lieu).
"""
import os, sys, random, math
sys.path.insert(0, os.path.dirname(__file__))
from artlib import *

OUTDIR = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites')
W, H = 320, 180


def save(im, name):
    os.makedirs(OUTDIR, exist_ok=True)
    im.save(os.path.join(OUTDIR, name + '.png'))
    print('ok', name)


# ---- petites briques réutilisables -------------------------------------------------

LETTRES = {  # police 3x5 pour les néons
    'B': ["110", "101", "110", "101", "110"],
    'A': ["010", "101", "111", "101", "101"],
    'R': ["110", "101", "110", "101", "101"],
}


def texte_pixel(im, x, y, s, c, gap=1, scale=1):
    for ch in s:
        g = LETTRES[ch]
        for r, row in enumerate(g):
            for cc, v in enumerate(row):
                if v == '1':
                    rect(im, x + cc * scale, y + r * scale, x + cc * scale + scale - 1, y + r * scale + scale - 1, c)
        x += (3 + gap) * scale


def planches(im, x0, y0, x1, y1, base, ligne, seed=3, h=8):
    r = random.Random(seed)
    for y in range(y0, y1 + 1, h):
        rect(im, x0, y, x1, min(y + h - 1, y1), shade(base, r.uniform(0.94, 1.06)))
        rect(im, x0, y, x1, y, ligne)
        off = r.randint(0, 30)
        for x in range(x0 + off, x1, 34):
            rect(im, x, y, x, min(y + h - 1, y1), ligne)
        noise(im, x0, y + 2, x1, min(y + h - 2, y1), shade(base, 0.88), 0.02, seed + y)


def briques(im, x0, y0, x1, y1, base, joint, seed=5):
    r = random.Random(seed)
    row = 0
    for y in range(y0, y1 + 1, 6):
        rect(im, x0, y, x1, min(y + 5, y1), shade(base, r.uniform(0.95, 1.05)))
        rect(im, x0, y + 5, x1, y + 5, joint) if y + 5 <= y1 else None
        off = 0 if row % 2 == 0 else 6
        for x in range(x0 + off, x1, 12):
            rect(im, x, y, x, min(y + 5, y1), joint)
        row += 1


def dalles(im, x0, y0, x1, y1, c1, c2, joint, s=16):
    for y in range(y0, y1 + 1, s):
        for x in range(x0, x1 + 1, s):
            c = c1 if ((x - x0) // s + (y - y0) // s) % 2 == 0 else c2
            rect(im, x, y, min(x + s - 1, x1), min(y + s - 1, y1), c)
            rect(im, x, y, min(x + s - 1, x1), y, joint)
            rect(im, x, y, x, min(y + s - 1, y1), joint)
            px(im, x + 2, y + 2, shade(c, 1.12)); px(im, x + 3, y + 2, shade(c, 1.12))


def brume(im, x0, y0, x1, y1, c, seed=9, dens=0.25):
    r = random.Random(seed)
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, (y1 - y0))
        for x in range(x0, x1 + 1):
            if (x + y) % 2 == 0 and r.random() < dens * (0.4 + t):
                px(im, x, y, c)


def bouteille(im, x, y, c, h=8):
    rect(im, x, y + 2, x + 2, y + h, c)
    rect(im, x + 1, y, x + 1, y + 2, shade(c, 0.7))
    px(im, x, y + 3, shade(c, 1.5))


def lueur(im, cx, cy, r, c, a=70):
    """Halo circulaire pixelisé (3 anneaux) pour les sources de lumière."""
    base = Image.new('RGBA', im.size, CLEAR)
    for k, rr in enumerate((r, int(r * 0.66), int(r * 0.36))):
        col = (c[0], c[1], c[2], int(a * (k + 1) / 3))
        ImageDraw.Draw(base).ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)
    im.alpha_composite(base)


def verre_petit(im, x, y, c=hx('E0902B')):
    rect(im, x, y, x + 3, y + 5, c)
    rect(im, x, y + 5, x + 3, y + 5, shade(c, 0.7))
    px(im, x + 1, y + 1, shade(c, 1.5))


def table_bois(im, x0, y0, x1, y1, top, edge, leg):
    # ombre
    ombre(im, x0, y1 - 2, x1 + 4, y1 + 8, 60)
    rect(im, x0, y0, x1, y1, top)
    rect(im, x0, y1 - 2, x1, y1, edge)
    rect(im, x0, y0, x1, y0, shade(top, 1.2))
    rect(im, x0 + 2, y1 + 1, x0 + 4, y1 + 8, leg)
    rect(im, x1 - 4, y1 + 1, x1 - 2, y1 + 8, leg)


def ombre(im, x0, y0, x1, y1, a=70):
    layer = new(im.width, im.height)
    ImageDraw.Draw(layer).ellipse([x0, y0, x1, y1], fill=(0, 0, 0, a))
    im.alpha_composite(layer)


# ===========================================================================
# 1. SALLE BLANCHE (carte)
# ===========================================================================
def salle_blanche():
    im = new(W, H, CREME)
    # sol : marbre damier très doux
    dalles(im, 0, 56, W - 1, H - 1, hx('F4F1EA'), hx('E8E4DA'), hx('D9D5CA'), 16)
    noise(im, 0, 56, W - 1, H - 1, hx('FFFFFF'), 0.012, 4)
    # tapis central doré
    rect(im, 130, 56, 190, H - 1, hx('F2E3B5'))
    rect(im, 130, 56, 131, H - 1, OR); rect(im, 189, 56, 190, H - 1, OR)
    for y in range(60, H, 10):
        rect(im, 156, y, 164, y + 2, hx('E6CF8A'))
    # mur du fond : panneaux clairs
    rect(im, 0, 0, W - 1, 55, hx('EDE9DF'))
    for x in range(0, W, 40):
        rect(im, x + 2, 6, x + 37, 44, hx('F8F6F0'))
        rect(im, x + 2, 6, x + 37, 6, hx('FFFFFF')); rect(im, x + 2, 44, x + 37, 44, hx('D7D2C5'))
        rect(im, x + 2, 6, x + 2, 44, hx('FFFFFF')); rect(im, x + 37, 6, x + 37, 44, hx('D7D2C5'))
    # plinthe dorée
    rect(im, 0, 48, W - 1, 52, hx('D9B64A')); rect(im, 0, 48, W - 1, 48, hx('FFE58A')); rect(im, 0, 53, W - 1, 55, hx('B8923A'))
    rect(im, 0, 56, W - 1, 57, hx('C9C4B6'))
    # colonnes
    for cx in (8, 300):
        rect(im, cx - 6, 4, cx + 6, 52, hx('FFFFFF'))
        rect(im, cx - 6, 4, cx - 4, 52, hx('F0EEE8')); rect(im, cx + 3, 4, cx + 6, 52, hx('D3D6E6'))
        rect(im, cx - 8, 0, cx + 8, 4, hx('D9B64A')); rect(im, cx - 8, 50, cx + 8, 54, hx('D9B64A'))
        for y in range(8, 48, 6):
            rect(im, cx - 1, y, cx - 1, y + 3, hx('E8E4DA'))
    # nuages au sol (limbes)
    r = random.Random(11)
    for (cx, cy, rx, ry) in ((20, 172, 40, 12), (90, 178, 50, 12), (170, 176, 40, 10), (250, 174, 52, 13), (305, 168, 30, 14), (6, 140, 14, 20), (316, 138, 14, 24)):
        ellipse(im, cx - rx, cy - ry, cx + rx, cy + ry, hx('FFFFFF'))
        ellipse(im, cx - rx + 4, cy - ry - 2, cx + rx - 8, cy + ry - 5, hx('FFFFFF'))
    brume(im, 0, 150, W - 1, H - 1, hx('FFFFFF'), 3, 0.5)
    # reflets de lumière au sol sous chaque porte
    for cx in (50, 120, 200, 270):
        lueur(im, cx, 62, 14, hx('FFFFFF'), 60)
    save(im, 'decor_salle')


# ===========================================================================
# 2. TAVERNE DE BRUME (porte 1)
# ===========================================================================
def taverne():
    im = new(W, H, hx('2A1A14'))
    planches(im, 0, 48, W - 1, H - 1, hx('6B4226'), hx('3E2616'), 4, 8)
    # mur de bois sombre
    rect(im, 0, 0, W - 1, 47, hx('3A2418'))
    for x in range(0, W, 10):
        rect(im, x, 0, x, 47, hx('2A1A10')); rect(im, x + 1, 0, x + 1, 47, hx('46301F'))
    rect(im, 0, 44, W - 1, 47, hx('2A1A10')); rect(im, 0, 44, W - 1, 44, hx('7A4D2E'))
    # étagères de bouteilles derrière le bar
    for y in (14, 30):
        rect(im, 150, y + 9, 312, y + 10, hx('8A5A3A')); rect(im, 150, y + 10, 312, y + 10, hx('4A3020'))
        cols = [hx('3FA66B'), hx('C9482B'), hx('E0902B'), hx('3C7EC9'), hx('A66BC9'), hx('F5C842')]
        r = random.Random(y)
        for x in range(154, 308, 7):
            bouteille(im, x, y + 1, cols[r.randint(0, 5)], 8)
    # cheminée à gauche
    rect(im, 8, 6, 56, 47, hx('6E6A7C')); rect(im, 8, 6, 56, 8, hx('9490A6'))
    for yy in range(10, 47, 7):
        for xx in range(8 + (yy // 7 % 2) * 6, 56, 12):
            rect(im, xx, yy, xx, yy + 5, hx('4E4A5C'))
        rect(im, 8, yy, 56, yy, hx('4E4A5C'))
    rect(im, 16, 16, 48, 47, hx('140C0A'))
    for (fx, fy, fh, c) in ((20, 40, 10, hx('E0502B')), (28, 38, 16, hx('F28A2B')), (36, 40, 12, hx('E0502B')), (24, 42, 7, hx('F5C842')), (32, 42, 9, hx('F5C842')), (40, 43, 6, hx('FFF3B0'))):
        ImageDraw.Draw(im).polygon([(fx, fy + 6), (fx + 4, fy + 6), (fx + 2, fy - fh + 6)], fill=c)
    rect(im, 14, 14, 50, 15, hx('3A3848'))
    lueur(im, 32, 46, 40, hx('FF9A3A'), 60)
    # comptoir du bar
    rect(im, 150, 40, 312, 60, hx('7A4A28'))
    rect(im, 150, 40, 312, 44, hx('B07A44')); rect(im, 150, 40, 312, 40, hx('D9A468'))
    rect(im, 150, 56, 312, 60, hx('4E2E18'))
    for x in range(156, 312, 18):
        rect(im, x, 47, x + 12, 55, hx('8A5A34')); rect(im, x, 47, x + 12, 47, hx('B07A44'))
    # chopes sur le comptoir
    verre_petit(im, 160, 34); verre_petit(im, 176, 35, hx('F5C842')); verre_petit(im, 290, 34)
    # lampes suspendues
    for lx in (88, 232):
        rect(im, lx, 0, lx, 10, hx('2A1A10'))
        rect(im, lx - 5, 10, lx + 5, 14, hx('E0902B')); rect(im, lx - 3, 14, lx + 3, 16, hx('FFD38A'))
        lueur(im, lx, 20, 36, hx('FFB04A'), 55)
    # table centrale + tapis
    ombre(im, 92, 96, 228, 116, 60)
    ellipse(im, 100, 84, 220, 114, hx('7A2F2A')); ellipse(im, 106, 88, 214, 110, hx('5E2420'))
    table_bois(im, 112, 72, 208, 98, hx('9A6438'), hx('5E3A20'), hx('3E2616'))
    for i in range(6):
        gx = 118 + i * 14
        verre_petit(im, gx, 66)
    # tabourets
    for sx in (110, 150, 190):
        ellipse(im, sx - 6, 112, sx + 6, 120, hx('B07A44')); rect(im, sx - 1, 120, sx + 1, 126, hx('4E2E18'))
    # tonneaux
    for (bx, by) in ((14, 118), (34, 128), (16, 140)):
        rect(im, bx, by, bx + 16, by + 20, hx('8A5A34'))
        for yy in (by + 3, by + 15):
            rect(im, bx, yy, bx + 16, yy + 1, hx('3E2E22'))
        rect(im, bx + 1, by, bx + 3, by + 20, hx('B07A44'))
        ellipse(im, bx, by - 3, bx + 16, by + 3, hx('B07A44'))
    # paillasson de sortie
    rect(im, 136, 166, 184, 179, hx('B56E1A')); rect(im, 138, 168, 182, 177, hx('E0902B'))
    for x in range(140, 182, 6):
        rect(im, x, 170, x + 2, 175, hx('F5B84A'))
    
    save(im, 'decor_taverne')


# ===========================================================================
# 3. SALON DE JEU (porte 2)
# ===========================================================================
def salon():
    im = new(W, H, hx('0C1A14'))
    # sol : moquette verte à losanges dorés
    rect(im, 0, 48, W - 1, H - 1, hx('133524'))
    for y in range(48, H, 16):
        for x in range(0, W, 16):
            ImageDraw.Draw(im).polygon([(x + 8, y + 1), (x + 15, y + 8), (x + 8, y + 15), (x + 1, y + 8)], outline=hx('1F5A3B'))
            px(im, x + 8, y + 8, hx('B8923A'))
    noise(im, 0, 48, W - 1, H - 1, hx('0E2A1C'), 0.04, 6)
    # mur noir, boiseries dorées
    rect(im, 0, 0, W - 1, 47, hx('14181F'))
    for x in range(0, W, 32):
        rect(im, x + 2, 4, x + 29, 42, hx('1B2029'))
        rect(im, x + 2, 4, x + 29, 4, hx('B8923A')); rect(im, x + 2, 42, x + 29, 42, hx('B8923A'))
        rect(im, x + 2, 4, x + 2, 42, hx('B8923A')); rect(im, x + 29, 4, x + 29, 42, hx('B8923A'))
        # miroir
        rect(im, x + 6, 10, x + 25, 38, hx('2B3B4A')); rect(im, x + 8, 12, x + 10, 36, hx('4D6579'))
    rect(im, 0, 44, W - 1, 47, hx('B8923A')); rect(im, 0, 44, W - 1, 44, hx('F5C842'))
    # lustres noirs
    for lx in (60, 160, 260):
        rect(im, lx, 0, lx, 8, hx('0A0A0E'))
        ellipse(im, lx - 14, 8, lx + 14, 18, hx('0A0A0E'))
        rect(im, lx - 12, 16, lx + 12, 19, hx('2A2A36'))
        for k in range(-3, 4):
            rect(im, lx + k * 4, 20, lx + k * 4, 22, hx('E8E4DA'))
            px(im, lx + k * 4, 19, hx('FFF3B0')); px(im, lx + k * 4, 18, hx('F5C842'))
        lueur(im, lx, 20, 44, hx('FFD36B'), 55)
    # tables de jeu feutre vert
    def tapis(x0, y0, x1, y1):
        ombre(im, x0 + 4, y1 - 2, x1 + 4, y1 + 10, 70)
        rect(im, x0, y0, x1, y1, hx('2E8B57'))
        rect(im, x0, y0, x1, y0 + 1, hx('4FD18B')); rect(im, x0, y1 - 2, x1, y1, hx('7A4A28'))
        rect(im, x0, y0 - 3, x1, y0 - 1, hx('3A2418'))
        rect(im, x0 - 2, y0 - 3, x0 - 1, y1, hx('3A2418')); rect(im, x1 + 1, y0 - 3, x1 + 2, y1, hx('3A2418'))
        rect(im, x0 + 3, y1 + 1, x0 + 6, y1 + 9, hx('2A1A10')); rect(im, x1 - 6, y1 + 1, x1 - 3, y1 + 9, hx('2A1A10'))
    tapis(110, 74, 210, 104)
    tapis(20, 112, 78, 136)
    tapis(242, 112, 300, 136)
    # pièces d'or sur la table centrale
    for (cx, cy) in ((130, 80), (134, 78), (138, 81), (126, 83), (142, 84), (190, 80), (186, 83)):
        ellipse(im, cx - 3, cy - 2, cx + 3, cy + 1, OR); px(im, cx - 1, cy - 1, hx('FFF3B0'))
    # cartes/jetons
    for (cx, cy, c) in ((32, 120, hx('C9482B')), (40, 122, hx('1B1F3B')), (260, 120, hx('F4F1EA')), (270, 123, hx('C9482B'))):
        ellipse(im, cx - 3, cy - 2, cx + 3, cy + 1, c)
    # tapis rouge d'entrée
    rect(im, 136, 164, 184, 179, hx('7A1F2E')); rect(im, 138, 166, 182, 177, hx('B3243B'))
    rect(im, 136, 164, 184, 165, OR)
    brume(im, 0, 120, W - 1, H - 1, hx('2E8B57'), 17, 0.05)
    save(im, 'decor_salon')


# ===========================================================================
# 4. COULOIR DE PIERRE ROUGE (porte 3) — décor du lieu (le minijeu a le sien)
# ===========================================================================
def couloir():
    im = new(W, H, hx('0A0A18'))
    # ravin en bas
    rect(im, 0, 132, W - 1, H - 1, hx('0A0A18'))
    for y in range(134, H, 4):
        rect(im, 0, y, W - 1, y, hx('10102A') if (y // 4) % 2 else hx('0C0C20'))
    brume(im, 0, 136, W - 1, H - 1, hx('4A2A5A'), 21, 0.35)
    # sol de pierre rouge
    dalles(im, 0, 56, W - 1, 131, hx('7A2F40'), hx('8A3A4C'), hx('4A1A28'), 16)
    noise(im, 0, 56, W - 1, 131, hx('A8505E'), 0.02, 8)
    # bord du ravin irrégulier
    r = random.Random(5)
    y = 128
    for x in range(0, W):
        y += r.choice((-1, 0, 0, 1))
        y = max(124, min(133, y))
        rect(im, x, y, x, y + 3, hx('4A1A28'))
        rect(im, x, y - 1, x, y - 1, hx('A8505E'))
    # mur de briques rouges
    briques(im, 0, 0, W - 1, 47, hx('8E1A38'), hx('4A0F20'), 5)
    rect(im, 0, 44, W - 1, 55, hx('541020')); rect(im, 0, 48, W - 1, 48, hx('7A1530'))
    for y in range(48, 56):
        rect(im, 0, y, W - 1, y, shade(hx('541020'), 0.9 + (y - 48) * 0.02))
    # torches
    for tx in (50, 140, 230):
        rect(im, tx - 1, 16, tx + 1, 30, hx('3A2418'))
        rect(im, tx - 3, 12, tx + 3, 16, hx('5A5A68'))
        ImageDraw.Draw(im).polygon([(tx - 3, 12), (tx + 3, 12), (tx + 1, 4), (tx, 2), (tx - 1, 4)], fill=hx('F28A2B'))
        ImageDraw.Draw(im).polygon([(tx - 1, 12), (tx + 1, 12), (tx, 6)], fill=hx('FFE08A'))
        lueur(im, tx, 14, 36, hx('FF8A4A'), 55)
    # arche de sortie à droite
    rect(im, 296, 60, 319, 126, hx('2A0A14'))
    ellipse(im, 292, 52, 319, 72, hx('2A0A14'))
    rect(im, 300, 64, 319, 126, hx('FFD7A8'))
    ellipse(im, 298, 58, 319, 74, hx('FFD7A8'))
    for k in range(6):
        rect(im, 304 + k * 3, 66 + k * 8, 319, 68 + k * 8, hx('FFF3B0'))
    lueur(im, 312, 96, 40, hx('FFE08A'), 70)
    save(im, 'decor_couloir')


# ===========================================================================
# 5. TROTTOIR ENNEIGÉ (porte dorée) + fond de l'écran titre
# ===========================================================================
def batiment_bar(im, x0, y0, x1, y1):
    # façade
    rect(im, x0, y0, x1, y1, hx('3A2A3E'))
    briques(im, x0, y0 + 8, x1, y1, hx('4A3550'), hx('2A1E30'), 7)
    # toit enneigé
    rect(im, x0 - 3, y0, x1 + 3, y0 + 7, hx('F4F7FF')); rect(im, x0 - 3, y0 + 6, x1 + 3, y0 + 7, hx('B8C4DE'))
    # enseigne néon BAR
    rect(im, x0 + 34, y0 + 12, x0 + 80, y0 + 28, hx('140C1C'))
    texte_pixel(im, x0 + 40, y0 + 16, 'BAR', hx('FF4F9A'), 2, 2)
    lueur(im, x0 + 57, y0 + 20, 26, hx('FF4F9A'), 80)
    # vitrines chaudes
    for wx in (x0 + 6, x0 + 98):
        rect(im, wx, y0 + 32, wx + 26, y1 - 14, hx('FFD36B'))
        rect(im, wx + 13, y0 + 32, wx + 13, y1 - 14, hx('B8923A'))
        rect(im, wx, y0 + 43, wx + 26, y0 + 43, hx('B8923A'))
        rect(im, wx - 1, y0 + 31, wx + 27, y0 + 31, hx('1B1F3B'))
        lueur(im, wx + 13, y1 - 10, 30, hx('FFB04A'), 60)
    # porte
    rect(im, x0 + 54, y0 + 30, x0 + 76, y1, hx('5A3A24')); rect(im, x0 + 58, y0 + 34, x0 + 72, y1, hx('7A4D2E'))
    px(im, x0 + 70, y0 + 48, OR)


def lampadaire(im, x, y):
    rect(im, x, y - 40, x + 1, y, hx('2A2F55'))
    rect(im, x - 3, y - 44, x + 4, y - 40, hx('2A2F55'))
    rect(im, x - 2, y - 42, x + 3, y - 41, hx('FFF3B0'))
    lueur(im, x, y - 36, 30, hx('FFD36B'), 70)


def voiture(im, x, y, c=hx('7A8AA8')):
    ombre(im, x - 2, y + 20, x + 50, y + 28, 70)
    rect(im, x, y + 6, x + 48, y + 22, c)
    rect(im, x + 8, y, x + 36, y + 8, shade(c, 0.85))
    rect(im, x + 10, y + 2, x + 34, y + 7, hx('B8D8F0'))
    rect(im, x + 22, y + 2, x + 22, y + 7, hx('7A8AA8'))
    rect(im, x, y + 6, x + 48, y + 7, shade(c, 1.2))
    for wx in (x + 8, x + 36):
        ellipse(im, wx - 1, y + 18, wx + 7, y + 26, hx('15172B')); px(im, wx + 3, y + 22, hx('9A9AA6'))
    rect(im, x + 46, y + 10, x + 48, y + 13, hx('FFF3B0'))
    rect(im, x, y + 10, x + 1, y + 13, hx('C9482B'))
    # neige sur le toit
    rect(im, x + 8, y - 1, x + 36, y, hx('F4F7FF'))


def sapin(im, x, y):
    for k, (w, yy) in enumerate(((10, -26), (8, -18), (6, -10), (4, -3))):
        ImageDraw.Draw(im).polygon([(x - w, y + yy + 10), (x + w, y + yy + 10), (x, y + yy)], fill=hx('1F5A3B'))
        rect(im, x - w // 2, y + yy + 6, x + w // 2, y + yy + 7, hx('F4F7FF'))
    rect(im, x - 1, y + 7, x + 1, y + 12, hx('5A3A24'))
    for (ox, oy, c) in ((-3, -16, hx('FF4F5A')), (3, -8, OR), (-2, -4, hx('4FA8FF'))):
        px(im, x + ox, y + oy, c)


def rue(im, top_y):
    # ciel nocturne en haut
    for y in range(0, top_y):
        t = y / max(1, top_y)
        c = (int(14 + 30 * t), int(18 + 24 * t), int(48 + 40 * t), 255)
        rect(im, 0, y, W - 1, y, c)
    r = random.Random(3)
    for _ in range(40):
        px(im, r.randint(0, W - 1), r.randint(0, top_y - 10), hx('FFF3B0') if r.random() < .5 else hx('FFFFFF'))
    ellipse(im, 266, 6, 286, 26, hx('FFF3D0')); ellipse(im, 271, 5, 290, 24, hx('0E1A3A'))  # croissant de lune
    # silhouettes d'immeubles lointains
    for (bx, bw, bh) in ((0, 40, 40), (44, 30, 56), (250, 36, 50), (290, 40, 44)):
        rect(im, bx, top_y - bh + 10, bx + bw, top_y + 10, hx('141838'))
        for wx in range(bx + 4, bx + bw - 3, 8):
            for wy in range(top_y - bh + 16, top_y + 6, 10):
                if r.random() < 0.45:
                    rect(im, wx, wy, wx + 2, wy + 3, hx('F5C842'))
    # trottoir enneigé
    rect(im, 0, top_y + 10, W - 1, 112, hx('E8EEF8'))
    noise(im, 0, top_y + 10, W - 1, 112, hx('FFFFFF'), 0.08, 2)
    noise(im, 0, top_y + 10, W - 1, 112, hx('C4D0E8'), 0.05, 3)
    rect(im, 0, 112, W - 1, 116, hx('B8C4DE'))   # bordure
    rect(im, 0, 113, W - 1, 113, hx('F4F7FF'))
    # route
    rect(im, 0, 117, W - 1, H - 1, hx('3A4260'))
    noise(im, 0, 117, W - 1, H - 1, hx('525A7A'), 0.06, 4)
    noise(im, 0, 117, W - 1, H - 1, hx('E8EEF8'), 0.03, 5)
    for x in range(8, W, 36):
        rect(im, x, 150, x + 18, 152, hx('D9D5CA'))


def trottoir():
    im = new(W, H, hx('0E1A3A'))
    rue(im, 28)
    batiment_bar(im, 100, 8, 232, 70)
    # bandeau neige devant le bâtiment
    rect(im, 96, 70, 236, 74, hx('F4F7FF'))
    lampadaire(im, 60, 100); lampadaire(im, 262, 100)
    sapin(im, 20, 90); sapin(im, 300, 92)
    voiture(im, 236, 130)
    # congères
    for (cx, cy, rx) in ((10, 112, 20), (170, 114, 30), (300, 112, 24)):
        ellipse(im, cx - rx, cy - 5, cx + rx, cy + 4, hx('F4F7FF'))
    # guirlande
    for x in range(100, 233, 6):
        yy = 10 + int(2 * math.sin(x / 8.0))
        px(im, x, yy, [hx('FF4F5A'), OR, hx('4FA8FF'), hx('4FD18B')][(x // 6) % 4])
    save(im, 'decor_trottoir')


def titre():
    im = new(W, H, hx('0E1A3A'))
    rue(im, 40)
    batiment_bar(im, 20, 20, 152, 84)
    rect(im, 16, 84, 156, 88, hx('F4F7FF'))
    lampadaire(im, 176, 106)
    sapin(im, 300, 100)
    # voiture avec phares allumés (cône lumineux)
    voiture(im, 200, 126)
    lueur(im, 260, 140, 34, hx('FFF3B0'), 90)
    cone = new(W, H)
    for k in range(5):
        ImageDraw.Draw(cone).polygon([(250, 134 + k), (319, 120 - k * 6), (319, 160 + k * 4)], fill=(255, 243, 176, 18))
    im.alpha_composite(cone)
    for (cx, cy, rx) in ((60, 118, 28), (130, 116, 24)):
        ellipse(im, cx - rx, cy - 5, cx + rx, cy + 4, hx('F4F7FF'))
    save(im, 'decor_titre')


if __name__ == '__main__':
    salle_blanche()
    taverne()
    salon()
    couloir()
    trottoir()
    titre()
