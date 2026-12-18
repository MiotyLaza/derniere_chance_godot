#!/usr/bin/env python3
"""Prépare les feuilles de personnages (pack « personnages ») pour le jeu.

Chaque personnage source est une planche générée avec un fond opaque et une
grille propre à chaque fichier. Ce script extrait les images utiles, retire le
fond, puis assemble une feuille normalisée 3 colonnes x 4 lignes
(bas, gauche, droite, haut ; colonnes repos, pas A, pas B) avec des cases de
80 x 112 px, identiques pour tous les personnages.

Ozmaros a sa propre découpe : sa planche est une grille de 8 x 4 cases dont
les colonnes ne sont pas alignées sur la grille régulière (découper au huitième
de la largeur coupait les personnages en deux). On détecte donc chaque
personnage à partir de sa silhouette, puis on recolore ses galons en vert
émeraude et on lui ajoute un nœud papillon de croupier.

Usage : python3 tools/prepare_personnages.py <dossier_sources>
"""
import os
import sys
from collections import deque
from PIL import Image

CIBLE_L, CIBLE_H = 80, 112
L, H = 3, 4  # colonnes, lignes de la feuille de sortie
SORTIE = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")

# (fichier source, colonnes, lignes, mode de fond, {direction: (ligne, [colonnes])}, miroir_gauche)
PLANS = {
    "aeliora": ("Aeliora.png", 7, 6, "blanc", {
        "bas": (0, [0, 1, 2]),
        "haut": (1, [0, 1, 2]),
        "gauche": (2, [3, 1, 5]),
        "droite": (3, [3, 1, 5]),
    }, False),
    "elowen": ("Elowen.png", 7, 6, "blanc", {
        "bas": (0, [0, 1, 2]),
        "haut": (1, [0, 1, 2]),
        "gauche": (2, [3, 1, 5]),
        "droite": (3, [3, 1, 5]),
    }, False),
    "vyrelle": ("Vyrelle.png", 7, 4, "blanc", {
        "bas": (0, [0, 1, 2]),
        "haut": (1, [0, 1, 2]),
        "gauche": (2, [3, 1, 5]),
        "droite": (3, [3, 1, 5]),
    }, False),
    "sylmara": ("Sylmara.png", 7, 4, "blanc", {
        "bas": (0, [0, 1, 2]),
        "haut": (1, [0, 1, 2]),
        "gauche": (2, [3, 1, 5]),
        "droite": (3, [3, 1, 5]),
    }, False),
    "eldrion": ("Eldrion.png", 5, 4, "damier", {
        "bas": (0, [0, 1, 2]),
        "haut": (0, [0, 1, 2]),
        "gauche": (1, [0, 2, 4]),
        "droite": (1, [0, 2, 4]),
    }, True),
}

# Ozmaros : lignes de la planche source (8 images par ligne).
#   ligne 0 : de face, tourné vers la gauche   -> bas (0, 2, 4) et gauche (1, 3, 5)
#   ligne 1 : de face, tourné vers la droite   -> droite (1, 3, 5)
#   ligne 2 : de dos, tourné vers la gauche    -> haut (0, 2, 4)
OZMAROS_PLAN = {
    "bas": (0, [0, 2, 4]),
    "gauche": (0, [1, 3, 5]),
    "droite": (1, [1, 3, 5]),
    "haut": (2, [0, 2, 4]),
}


def est_fond(r, g, b, mode):
    mx, mn = max(r, g, b), min(r, g, b)
    neutre = (mx - mn) <= 20
    if mode == "blanc":
        return mn >= 236 and neutre
    if mode == "gris":
        return neutre and 150 <= mn and mx <= 205
    if mode == "damier":
        return neutre and mn >= 170
    return False


def retirer_fond(cell, mode):
    """Rend transparent le fond relié aux bords de la case (remplissage)."""
    w, h = cell.size
    px = cell.load()
    vu = [[False] * w for _ in range(h)]
    file = deque()
    for x in range(w):
        for y in (0, h - 1):
            if not vu[y][x] and est_fond(*px[x, y][:3], mode):
                vu[y][x] = True
                file.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not vu[y][x] and est_fond(*px[x, y][:3], mode):
                vu[y][x] = True
                file.append((x, y))
    while file:
        x, y = file.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not vu[ny][nx]:
                if est_fond(*px[nx, ny][:3], mode):
                    vu[ny][nx] = True
                    file.append((nx, ny))


def garder_personnage(cell):
    """Efface tout ce qui n'est pas le personnage : texte, cadre, poussières."""
    w, h = cell.size
    px = cell.load()
    vus = [[False] * w for _ in range(h)]
    composantes = []
    for sy in range(h):
        for sx in range(w):
            if vus[sy][sx] or px[sx, sy][3] == 0:
                continue
            comp = []
            f = deque([(sx, sy)])
            vus[sy][sx] = True
            while f:
                x, y = f.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1),
                               (x + 1, y + 1), (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not vus[ny][nx] and px[nx, ny][3] != 0:
                        vus[ny][nx] = True
                        f.append((nx, ny))
            composantes.append(comp)
    if not composantes:
        return
    principale = max(composantes, key=len)
    xs = [p[0] for p in principale]
    ys = [p[1] for p in principale]
    garde = set(principale)
    # On rattache seulement les morceaux proches du personnage (mèches, rubans) ;
    # les petites taches isolées (lettres, poussières) sont supprimées.
    x0, x1, y0, y1 = min(xs) - 4, max(xs) + 4, min(ys) - 8, max(ys) + 3
    for comp in composantes:
        if comp is principale:
            continue
        if len(comp) >= 18:
            cx = sum(p[0] for p in comp) / len(comp)
            cy = sum(p[1] for p in comp) / len(comp)
            if x0 <= cx <= x1 and y0 <= cy <= y1:
                garde.update(comp)
    for y in range(h):
        for x in range(w):
            if (x, y) not in garde:
                px[x, y] = (0, 0, 0, 0)


def eroder_ombre(cell):
    """Retire l'ellipse d'ombre grise dessinée sous les pieds (bas de la case).

    On part des pixels transparents et on mange les pixels neutres et clairs
    reliés, uniquement dans la bande basse : les contours sombres des
    chaussures arrêtent la progression.
    """
    w, h = cell.size
    bb = cell.getbbox()
    if not bb:
        return
    y_debut = bb[3] - max(8, int((bb[3] - bb[1]) * 0.22))
    px = cell.load()
    file = deque()
    for y in range(max(0, y_debut), h):
        for x in range(w):
            if px[x, y][3] == 0:
                file.append((x, y))
    vus = set(file)
    while file:
        x, y = file.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and max(0, y_debut) <= ny < h and (nx, ny) not in vus:
                r, g, b, a = px[nx, ny]
                if a > 0 and (max(r, g, b) - min(r, g, b)) <= 26 and min(r, g, b) >= 120:
                    vus.add((nx, ny))
                    px[nx, ny] = (0, 0, 0, 0)
                    file.append((nx, ny))


def extraire(source, cols, lignes, mode):
    """Découpe une planche en cases régulières (liste de lignes de PIL.Image RGBA)."""
    im = source.convert("RGBA")
    w, h = im.size
    grille = []
    for j in range(lignes):
        ligne = []
        y0, y1 = round(j * h / lignes), round((j + 1) * h / lignes)
        for i in range(cols):
            x0, x1 = round(i * w / cols), round((i + 1) * w / cols)
            cell = im.crop((x0, y0, x1, y1))
            retirer_fond(cell, mode)
            if mode != "blanc":
                garder_personnage(cell)
            else:
                eroder_ombre(cell)
            ligne.append(cell)
        grille.append(ligne)
    return grille


# ------------------------------------------------------------------ assemblage

def _echelle_commune(frames):
    """Facteur d'échelle commun à toutes les cases du personnage."""
    boites = [f.getbbox() for f in frames if f.getbbox()]
    max_w = max(b[2] - b[0] for b in boites)
    max_h = max(b[3] - b[1] for b in boites)
    return min((CIBLE_L - 4) / max_w, (CIBLE_H - 4) / max_h)


def _placer(feuille, img, k, facteur, bas=3):
    bb = img.getbbox()
    if not bb:
        return
    img = img.crop(bb)
    nw, nh = max(1, round(img.width * facteur)), max(1, round(img.height * facteur))
    img = img.resize((nw, nh), Image.LANCZOS)
    col, lig = k % 3, k // 3
    dx = col * CIBLE_L + (CIBLE_L - nw) // 2
    dy = lig * CIBLE_H + CIBLE_H - bas - nh
    feuille.alpha_composite(img, (dx, max(0, dy)))


def assembler(nom, frames_par_direction):
    frames = []
    for direction in ("bas", "gauche", "droite", "haut"):
        frames.extend(frames_par_direction[direction])
    facteur = _echelle_commune(frames)
    feuille = Image.new("RGBA", (CIBLE_L * 3, CIBLE_H * 4), (0, 0, 0, 0))
    for k, img in enumerate(frames):
        _placer(feuille, img, k, facteur)
    sortie = os.path.join(SORTIE, "perso_%s.png" % nom)
    feuille.save(sortie)
    print("écrit", os.path.normpath(sortie), "échelle %.2f" % facteur)


def traiter(nom, src_dir):
    fichier, cols, lignes, mode, plan, miroir = PLANS[nom]
    source = Image.open(os.path.join(src_dir, fichier))
    grille = extraire(source, cols, lignes, mode)
    par_direction = {}
    for direction in ("bas", "gauche", "droite", "haut"):
        ligne, indices = plan[direction]
        images = []
        for idx in indices:
            img = grille[ligne][min(idx, cols - 1)]
            if direction == "gauche" and miroir:
                img = img.transpose(Image.FLIP_LEFT_RIGHT)
            images.append(img.copy())
        par_direction[direction] = images
    assembler(nom, par_direction)


# --------------------------------------------------------------------- Ozmaros

def _composants_personnages(im, y0, y1):
    """Silhouettes des personnages d'une bande (8 attendues), triées de gauche à droite."""
    w = im.width
    px = im.load()
    hb = y1 - y0
    masque = [[False] * w for _ in range(hb)]
    for y in range(y0, y1):
        for x in range(w):
            r, g, b = px[x, y][:3]
            if not est_fond(r, g, b, "gris") and max(r, g, b) > 95:
                masque[y - y0][x] = True
    vus = [[False] * w for _ in range(hb)]
    boites = []
    for sy in range(hb):
        for sx in range(w):
            if not masque[sy][sx] or vus[sy][sx]:
                continue
            f = deque([(sx, sy)])
            vus[sy][sx] = True
            pts = []
            while f:
                x, y = f.popleft()
                pts.append((x, y))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < hb and masque[ny][nx] and not vus[ny][nx]:
                            vus[ny][nx] = True
                            f.append((nx, ny))
            if len(pts) < 1500:
                continue
            xs = [p[0] for p in pts]
            ys = [p[1] for p in pts]
            bw, bh = max(xs) - min(xs), max(ys) - min(ys)
            if 45 < bw < 110 and bh > 90:  # écarte traits de séparation et étiquettes
                boites.append((min(xs), min(ys) + y0, max(xs) + 1, max(ys) + y0 + 1))
    boites.sort()
    return boites


def _recolorer_ozmaros(cell):
    """Galons et bottes bordeaux -> vert émeraude ; blancs légèrement glacés."""
    bb = cell.getbbox()
    if not bb:
        return
    x0, y0, x1, y1 = bb
    px = cell.load()
    w, h = cell.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            # Tons chauds sombres (galons, bottes) : deviennent émeraude.
            # La peau (visage, cou, mains) est claire ou dans la zone de la tête :
            # on ne la touche pas.
            dans_tete = (y - y0) < (y1 - y0) * 0.40 and x0 + (x1 - x0) * 0.18 < x < x1 - (x1 - x0) * 0.18
            if not dans_tete and max(r, g, b) < 180 and r > g + 20 and r > b + 25:
                lum = 0.30 * r + 0.59 * g + 0.11 * b
                px[x, y] = (int(min(255, lum * 0.22)), int(min(255, lum * 0.98)),
                            int(min(255, lum * 0.58)), a)
            elif max(r, g, b) - min(r, g, b) <= 18 and max(r, g, b) > 150:
                # Gris et blancs (manteau, cheveux) : reflet bleu-vert glacial.
                px[x, y] = (max(0, r - 10), min(255, g + 2), min(255, b + 3), a)


def _poser_noeud(cell):
    """Ajoute un nœud papillon émeraude au col (images de face uniquement)."""
    bb = cell.getbbox()
    if not bb:
        return
    x0, y0, x1, y1 = bb
    cx = (x0 + x1) // 2
    cy = y0 + int((y1 - y0) * 0.43)
    px = cell.load()
    w, h = cell.size

    def point(x, y, color):
        if 0 <= x < w and 0 <= y < h:
            px[x, y] = color

    sombre = (14, 52, 34, 255)
    vert = (32, 128, 78, 255)
    clair = (96, 208, 140, 255)
    # Deux ailes du nœud (triangles) et leur contour.
    for dy in range(-3, 4):
        largeur = 5 - abs(dy) // 2
        for dx in range(1, 1 + largeur):
            point(cx - dx, cy + dy, vert)
            point(cx + dx, cy + dy, vert)
        point(cx - largeur - 1, cy + dy, sombre)
        point(cx + largeur + 1, cy + dy, sombre)
    for dy in (-4, 4):
        for dx in range(-4, 5):
            point(cx + dx, cy + dy, sombre)
    # Reflet clair en haut des ailes et nœud central.
    for dx in (-3, -2, 2, 3):
        point(cx + dx, cy - 1, clair)
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            point(cx + dx, cy + dy, clair if dy == -1 else vert)
    point(cx, cy + 2, sombre)


def traiter_ozmaros(src_dir):
    source = Image.open(os.path.join(src_dir, "Ozmaros.jpg")).convert("RGBA")
    w, h = source.size
    rangees = []
    for j in range(4):
        y0, y1 = round(j * h / 4), round((j + 1) * h / 4)
        boites = _composants_personnages(source, y0 + 26, y1 - 2)
        if len(boites) != 8:
            raise RuntimeError("Ozmaros : %d personnages détectés sur la ligne %d" % (len(boites), j))
        cellules = []
        for (bx0, by0, bx1, by1) in boites:
            pad = 3
            cell = source.crop((max(0, bx0 - pad), max(0, by0 - pad),
                                min(w, bx1 + pad), min(h, by1 + pad)))
            retirer_fond(cell, "gris")
            garder_personnage(cell)
            _recolorer_ozmaros(cell)
            if j in (0, 1):
                _poser_noeud(cell)
            cellules.append(cell)
        rangees.append(cellules)
    par_direction = {}
    for direction in ("bas", "gauche", "droite", "haut"):
        ligne, indices = OZMAROS_PLAN[direction]
        par_direction[direction] = [rangees[ligne][i].copy() for i in indices]
    assembler("ozmaros", par_direction)


# ------------------------------------------------------------------ anciens sprites

def agrandir_ancien(nom):
    """Remet un ancien sprite (cases 20x28, x4) au format 80x112."""
    chemin = os.path.join(SORTIE, "perso_%s.png" % nom)
    im = Image.open(chemin).convert("RGBA")
    if im.size == (CIBLE_L * 3, CIBLE_H * 4):
        return
    im = im.resize((CIBLE_L * 3, CIBLE_H * 4), Image.NEAREST)
    im.save(chemin)
    print("agrandi", os.path.normpath(chemin))


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    src_dir = sys.argv[1]
    for nom in PLANS:
        traiter(nom, src_dir)
    traiter_ozmaros(src_dir)
    for nom in ("mere", "pere"):
        agrandir_ancien(nom)


if __name__ == "__main__":
    main()
