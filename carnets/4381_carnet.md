# Carnet de bord — Dernière Tournée

| | |
|---|---|
| **Membre** | 4381 (nom et prénom à compléter) |
| **Rôle** | Direction artistique, développeur, assets et prologue |
| **Équipe** | 4257, 4247, 4381 |
| **Heures prévues** | 30 h |
| **Période** | Mardi 15 au vendredi 18 décembre 2026 |
| **Dépôt** | Vendredi 18 décembre 2026, 17 h |

---

## 1. Mon rôle

Je donne son visuel et son ambiance au jeu. Je prépare les ressources (polices, sons, sprites, décors) et je code les parties les plus visibles : les trois minijeux, le prologue animé et les effets visuels. Je m'occupe aussi du README et de l'aspect de la fiche de livraison. Charte graphique : nuit `#1B1F3B`, or `#F5C842`, crème `#F4F1EA`, polices Cinzel et Lato.

---

## 2. Tâches détaillées

### T1 — Arborescence et polices — 1 h
- **Quoi :** organiser le dossier `assets/` (art, fonts, sfx, sprites). Installer les polices Cinzel et Lato, et vérifier qu'elles s'affichent dans les titres et les dialogues.
- **Fichiers :** `assets/` (arborescence), `assets/fonts/Cinzel.ttf`, `assets/fonts/Lato-Regular.ttf`, `assets/fonts/Lato-Bold.ttf`
- **Terminé si :** tous les chemins `res://assets/...` des scènes pointent vers un fichier existant.

### T2 — Effets sonores et ambiances — 3 h
- **Quoi :** générer les effets synthétisés (`tools/gen_sfx.py`), intégrer les sons du pack fourni (porte, clic, notification), ajouter les ambiances de chaque lieu et l'ambiance de l'écran titre.
- **Fichiers :** `assets/sfx/*.wav`, `assets/sfx/*.mp3`, `tools/gen_sfx.py`
- **Terminé si :** chaque lieu a son ambiance, et les sons ne sont pas trop forts les uns par rapport aux autres.

### T3 — Sprites PNG détourés — 5 h
- **Quoi :** détourer les personnages (Aeliora, Eldrion, Elowen, Ozmaros, Sylmara, Vyrelle, mère, père), les objets (pièce, verre, bonbon, cristal, coton, balle, loupe, chocolat) et les portes. Mettre les personnages au même format avec `prepare_personnages.py`.
- **Fichiers :** `assets/sprites/*.png`, `tools/prepare_personnages.py`
- **Terminé si :** aucun contour blanc ni frange visible sur fond nuit, et les personnages ont le même format.

### T4 — Décors SVG — 5 h
- **Quoi :** dessiner à la main les décors vectoriels : taverne, salon, couloir, trottoir, limbes, comptoir, portes (ambre, verte, rouge, dorée) et débris. Les décors sont des SVG (pas de décor généré par script).
- **Fichiers :** `assets/art/*.svg` (taverne, salon, couloir, trottoir, limbes_salle, limbes_vortex, comptoir, porte_*, debris_*)
- **Terminé si :** chaque lieu s'affiche en 1280 x 720 sans déformation, et les portes sont reconnaissables.

### T5 — Classe de base des minijeux et minijeux — 6 h
- **Quoi :** classe `Minijeu` (résultat, score, écran de fin, retour au lieu, réessai). Trois minijeux :
  - Tournée d'ambre (bière-pong contre Vyrelle) : lancer une balle dans les verres aux degrés cachés.
  - Le verre qui déborde (pari d'Ozmaros) : poser des pièces et tamponner avec du coton.
  - Le couloir de l'oubli (couloir de la tentation) : cliquer sur les illusions avant la fin de l'anneau, sans atteindre 100 % de tentation.
- **Fichiers :** `scripts/minijeu.gd`, `scripts/minijeu_ivresse.gd`, `scripts/minijeu_pari.gd`, `scripts/minijeu_tentation.gd`, `scenes/minijeux/*.tscn`
- **Terminé si :** rater le premier minijeu renvoie au lieu avec possibilité de réessayer, et réussir débloque le passage attendu.

### T6 — Prologue animé — 4 h
- **Quoi :** prologue en plans successifs (textes, durées, flashs), qui se passe en maintenant Entrée, Espace ou Échap. Toute la chronologie est dans `_lancer()`.
- **Fichiers :** `scenes/prologue.tscn`, `scripts/prologue.gd`, `assets/art/pro_*.svg`
- **Terminé si :** le prologue se joue en entier, et la touche de passage fonctionne à tout moment.

### T7 — Effets visuels et shader film — 2 h
- **Quoi :** effets animés par lieu (tourbillon, débris, rayons, brume, braises, déchirures) et shader de film (grain, vignette, aberration chromatique, glitch).
- **Fichiers :** `scripts/fx_lieu.gd`, `shaders/film.gdshader`
- **Terminé si :** les effets sont visibles sans faire chuter la fluidité du jeu.

### T8 — Écran titre — 1 h
- **Quoi :** afficher l'illustration « Vers la lumière » et le titre, avec l'ambiance sonore de titre.
- **Fichiers :** `assets/art/titre.png`, `scripts/ecran_titre.gd` (partagé avec le membre 4257 pour la logique)
- **Terminé si :** l'écran titre est entièrement affiché dans la fenêtre.

### T9 — README et dossier de livraison — 3 h
- **Quoi :** mettre à jour `LISEZMOI.md` (touches, nouveautés v4, recettes) et préparer la mise en page de la fiche de livraison (sections 6.1 à 6.9) avec le reste de l'équipe.
- **Fichiers :** `LISEZMOI.md`, `Dossier de livraison.docx`
- **Terminé si :** le README décrit le jeu tel qu'il est livré, et la fiche ne contient plus de case vide.

**Total : 1 + 3 + 5 + 5 + 6 + 4 + 2 + 1 + 3 = 30 h**

---

## 3. Planning

| Jour | Heures | Ce que je fais |
|---|---|---|
| **Mardi 15** | 7 h | T1 arborescence et polices (1 h) · T2 sons et ambiances (3 h) · T3 sprites, première partie (3 h) |
| **Mercredi 16** | 8 h | T3 sprites, fin (2 h) · T4 décors SVG (5 h) · T8 écran titre (1 h) |
| **Jeudi 17** | 8 h | T5 classe de base et minijeux (6 h) · T6 prologue, première partie (2 h) |
| **Vendredi 18** | 7 h | T6 prologue, fin (2 h) · T7 effets visuels et shader (2 h) · T9 README et fiche (3 h) |

**Points de contrôle**
- Mardi soir : les polices et les sons sont en place dans le projet.
- Mercredi soir : les décors SVG des lieux sont en place et les personnages sont détourés.
- Jeudi soir : les trois minijeux sont jouables.
- Vendredi avant 14 h 30 : premier export de test, et vérification que les décors s'affichent dans le jeu exporté. Plus aucun visuel ajouté après le gel des fonctionnalités.
- Vendredi 17 h : dépôt.

---

## 4. Journal de bord

À compléter chaque jour : heures réelles, ce qui a été fait, problèmes rencontrés.

### Mardi 15 décembre — ___ h réalisées
- **Fait :**
- **Problèmes :**
- **Prochaine étape :**

### Mercredi 16 décembre — ___ h réalisées
- **Fait :**
- **Problèmes :**
- **Prochaine étape :**

### Jeudi 17 décembre — ___ h réalisées
- **Fait :**
- **Problèmes :**
- **Prochaine étape :**

### Vendredi 18 décembre — ___ h réalisées
- **Fait :**
- **Problèmes :**
- **Bilan du dépôt :**

---

## 5. Ma contribution à la livraison

- **Ce que j'ai produit :** polices, sons, sprites détourés, décors SVG, classe de base et trois minijeux, prologue animé, effets visuels et shader, écran titre, README.
- **Fichiers dont je suis responsable :** `assets/` (art, fonts, sfx, sprites), `scripts/minijeu*.gd`, `scripts/prologue.gd`, `scripts/fx_lieu.gd`, `shaders/film.gdshader`, `scenes/prologue.tscn`, `LISEZMOI.md`.
- **Ressources externes :** Cinzel et Lato (SIL OFL 1.1), sons du pack fourni, Mixkit. Les sources et licences sont listées dans `CREDITS.txt`.

## 6. Bilan personnel

- **Ce qui a bien marché :**
- **Ce que je referais autrement :**
- **Ce que je n'ai pas pu faire :**
