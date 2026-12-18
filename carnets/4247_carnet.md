# Carnet de bord — Dernière Tournée

| | |
|---|---|
| **Membre** | 4247 (nom et prénom à compléter) |
| **Rôle** | Outils, données et scènes |
| **Équipe** | 4257, 4247, 4381 |
| **Heures prévues** | 18 h |
| **Période** | Mardi 15 au vendredi 18 décembre 2026 |
| **Dépôt** | Vendredi 18 décembre 2026, 17 h |

---

## 1. Mon rôle

Je fournis le squelette technique du jeu : les scènes Godot dans lesquelles les autres membres placent leur code, les données de dialogue, la configuration du projet et les outils qui produisent ou vérifient les ressources. Je m'occupe aussi des tests automatisés, puis je vérifie la version exportée comme un joueur qui ne connaît pas le projet.

---

## 2. Tâches détaillées

### T1 — Scripts Python de génération — 4 h
- **Quoi :** scripts qui produisent les accessoires, les ailes de démon, les dialogues, les sons et la préparation des planches de personnages. Chaque script est relançable sans effacer le reste.
- **Fichiers :** `tools/gen_ailes.py`, `tools/gen_sfx.py`, `tools/prepare_personnages.py`
- **Terminé si :** lancer chaque script depuis le dossier du projet produit les fichiers attendus, sans erreur.

### T2 — Scènes Godot — 6 h
- **Quoi :** carte centrale qui relie les trois lieux, scènes des lieux, joueur, PNJ, sorties, minijeux, écrans titre et de fin, prologue. Chaque scène a un seul propriétaire à la fois (règle de l'équipe).
- **Fichiers :** `scenes/carte.tscn`, `scenes/lieu_1_taverne.tscn`, `scenes/lieu_2_salon.tscn`, `scenes/lieu_3_couloir.tscn`, `scenes/lieu_fin.tscn`, `scenes/joueur.tscn`, `scenes/pnj.tscn`, `scenes/sortie.tscn`, `scenes/minijeux/*.tscn`, `scenes/ecran_titre.tscn`, `scenes/ecran_fin.tscn`
- **Terminé si :** chaque scène s'ouvre sans erreur, et la carte permet d'aller dans les trois lieux.

### T3 — Dialogues et configuration — 3 h
- **Quoi :** écrire la structure et les textes de `dialogues/dialogues.json` (noms, répliques, drapeaux posés, objets donnés). Configurer `project.godot` : autoloads, fenêtre 1280 x 720, touches.
- **Fichiers :** `dialogues/dialogues.json`, `project.godot`
- **Terminé si :** le fichier JSON est valide (pas de virgule en trop), aucun texte de l'exemple d'origine ne reste, et les autoloads sont déclarés.

### T4 — Tests automatisés — 3 h
- **Quoi :** scripts de test qui vérifient les animations, l'ivresse, le pari, la tentation, les choix, le déplacement et une partie complète.
- **Fichiers :** `tools/test_animations.gd`, `tools/test_ivresse.gd`, `tools/test_pari.gd`, `tools/test_tentation.gd`, `tools/test_choix.gd`, `tools/test_deplacement.gd`, `tools/test_partie.gd`
- **Terminé si :** chaque test se termine avec un résultat clair (réussi ou échec précis), et la partie complète va jusqu'à la fin.

### T5 — Test d'acceptation sur le jeu exporté — 2 h
- **Quoi :** faire le scénario de la section 5 du dossier de livraison sur l'exécutable, sur un ordinateur sans Godot. Noter chaque résultat et les remarques.
- **Fichiers :** `Dossier de livraison.docx` (section 5)
- **Terminé si :** les 10 étapes sont cochées ou expliquées. Le résultat est reporté dans la fiche de livraison.

**Total : 4 + 6 + 3 + 3 + 2 = 18 h**

---

## 3. Planning

| Jour | Heures | Ce que je fais |
|---|---|---|
| **Mardi 15** | 4 h | T1 scripts Python de génération (4 h) |
| **Mercredi 16** | 4 h | T2 scènes : carte, lieux, joueur, PNJ, sorties (4 h) |
| **Jeudi 17** | 5 h | T2 scènes : minijeux et écrans (2 h) · T3 dialogues et `project.godot` (3 h) |
| **Vendredi 18** | 5 h | T4 tests automatisés (3 h) · T5 test d'acceptation sur le jeu exporté (2 h) |

**Points de contrôle**
- Mercredi soir : les trois lieux s'ouvrent dans l'éditeur.
- Jeudi soir : tous les minijeux et écrans sont présents dans leurs scènes.
- Vendredi avant 14 h 30 : premier export de test. Plus aucune scène ajoutée après le gel des fonctionnalités.
- Vendredi après l'export : test d'acceptation, puis rapport des résultats à l'équipe avant 17 h.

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
- **Résultat du test d'acceptation :** (étapes 1 à 10 de la section 5)

---

## 5. Ma contribution à la livraison

- **Ce que j'ai produit :** les scènes Godot du jeu, `dialogues/dialogues.json`, `project.godot`, les scripts Python et les tests automatisés.
- **Fichiers dont je suis responsable :** `scenes/*.tscn`, `scenes/minijeux/*.tscn`, `dialogues/dialogues.json`, `project.godot`, `tools/*.py`, `tools/test_*.gd`.
- **Test d'acceptation :** réalisé sur le jeu exporté, sans l'éditeur Godot. Résultat reporté dans la fiche de livraison.
- **Ressources externes :** aucune ressource externe ajoutée par moi. Les sources sont listées dans `CREDITS.txt`.

## 6. Bilan personnel

- **Ce qui a bien marché :**
- **Ce que je referais autrement :**
- **Remarques sur le test final :** (le docx signale « Déplacement à améliorer »)
