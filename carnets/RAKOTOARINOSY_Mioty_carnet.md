# Carnet de bord — Dernière Tournée

| | |
|---|---|
| **Membre** | 4257 (nom et prénom à compléter) |
| **Rôle** | Développeur gameplay (logique de jeu) |
| **Équipe** | 4257, 4247, 4381 |
| **Heures prévues** | 24 h |
| **Période** | Mardi 15 au vendredi 18 décembre 2026 |
| **Dépôt** | Vendredi 18 décembre 2026, 17 h |

---

## 1. Mon rôle

Je m'occupe de la mécanique du jeu : ce qui se passe quand le joueur parle, agit, change de lieu, fait un choix ou gagne des cristaux. Je relie les scripts de logique aux scènes faites par les autres membres. Mon objectif pour la livraison : aucun blocage dans la partie, et toutes les conséquences des choix bien enregistrées.

---

## 2. Tâches détaillées

### T1 — Mémoire de partie (GameState) — 3 h
- **Quoi :** stocker les drapeaux de l'histoire, les objets, les résultats des minijeux, les cristaux d'âme, la confiance d'Aeliora et les choix faits. Ajouter la remise à zéro d'une nouvelle partie.
- **Fichiers :** `scripts/game_state.gd` (autoload `GameState`)
- **Terminé si :** quitter puis relancer le jeu repart du prologue, et les drapeaux posés par un lieu sont lus par la porte suivante.

### T2 — Boîte de dialogue et choix — 3 h
- **Quoi :** afficher les répliques depuis `dialogues/dialogues.json`, passer une ligne avec E, Espace ou Entrée, et proposer des choix numérotés (`Dialogue.choisir`) avec la souris ou le clavier.
- **Fichiers :** `scripts/dialogue.gd` (autoload `Dialogue`)
- **Terminé si :** un choix renvoie l'index choisi et le dialogue reprend au bon endroit.

### T3 — Transitions entre les lieux — 1 h
- **Quoi :** fondu noir entre deux scènes, sans écran blanc ni double déclenchement.
- **Fichiers :** `scripts/transition.gd` (autoload `Transition`)
- **Terminé si :** aller et venir entre les trois lieux ne fige jamais le jeu.

### T4 — Déplacement du joueur — 3 h
- **Quoi :** déplacement fluide au clavier (flèches ou ZQSD), inertie, course éclair avec Maj, collisions avec les murs.
- **Fichiers :** `scripts/joueur.gd`, `scenes/joueur.tscn`
- **Terminé si :** le joueur ne traverse aucun mur et la course éclair fonctionne dans les trois lieux.

### T5 — PNJ et interactions — 2 h
- **Quoi :** les personnages flânent, lancent leur dialogue à l'approche ou sur E, et peuvent marcher vers un point (`aller_vers`). Les objets interactifs réagissent de la même manière.
- **Fichiers :** `scripts/pnj.gd`, `scripts/interactif.gd`, `scenes/pnj.tscn`
- **Terminé si :** chaque PNJ parle une fois puis propose son dialogue « après » quand le drapeau est posé.

### T6 — Boutique et cristaux d'âme — 3 h
- **Quoi :** dans la salle blanche, chez Aeliora (touche E), acheter un bonbon, un chocolat ou une loupe avec les cristaux gagnés contre les démons.
- **Fichiers :** `scripts/boutique.gd`
- **Terminé si :** un achat déduit les cristaux, ajoute l'objet et ne permet pas un solde négatif.

### T7 — Logique des lieux et sorties — 4 h
- **Quoi :** taverne (porte d'ambre, Vyrelle, bouteille), salon de jeu (porte verte, pari d'Ozmaros), couloir (porte rouge, Sylmara), lieu de fin. Sorties verrouillées selon les drapeaux, et message qui explique pourquoi une porte est fermée.
- **Fichiers :** `scripts/lieu.gd`, `scripts/lieu_taverne.gd`, `scripts/lieu_salon.gd`, `scripts/lieu_salle.gd`, `scripts/lieu_fin.gd`, `scripts/sortie.gd`, `scenes/lieu_*.tscn`, `scenes/sortie.tscn`
- **Terminé si :** les trois lieux sont accessibles dans l'ordre prévu et le dernier lieu mène à la fin.

### T8 — Écrans titre et de fin — 2 h
- **Quoi :** écran titre avec « Vers la lumière » et les touches. Écran de fin avec générique défilant, cristaux, étoiles, bilan des choix et crédits, après la bonne fin.
- **Fichiers :** `scripts/ecran_titre.gd`, `scripts/ecran_fin.gd`, `scenes/ecran_titre.tscn`, `scenes/ecran_fin.tscn`
- **Terminé si :** le titre lance la partie et le générique affiche le bilan réel de la partie.

### T9 — Effets sonores (intégration) — 1 h
- **Quoi :** brancher les effets (clic, porte, pièce, verre, succès) sur les bons événements.
- **Fichiers :** `scripts/sfx.gd`
- **Terminé si :** chaque action a son son, sans superposition gênante.

### T10 — Crédits, LISEZMOI, .gitignore et dossier de livraison — 2 h
- **Quoi :** mettre à jour `CREDITS.txt` (ressources externes et équipe), `LISEZMOI.md`, vérifier que `.godot/` est exclu, remplir le dossier de livraison (docx).
- **Fichiers :** `CREDITS.txt`, `LISEZMOI.md`, `.gitignore`, `Dossier de livraison.docx`
- **Terminé si :** la checklist du dossier de livraison ne contient plus de ligne fausse.

**Total : 3 + 3 + 1 + 3 + 2 + 3 + 4 + 2 + 1 + 2 = 24 h**

---

## 3. Planning

| Jour | Heures | Ce que je fais |
|---|---|---|
| **Mardi 15** | 6 h | T1 GameState (3 h) · T2 boîte de dialogue et choix (3 h) |
| **Mercredi 16** | 6 h | T3 transitions (1 h) · T4 déplacement du joueur (3 h) · T5 PNJ (2 h) |
| **Jeudi 17** | 6 h | T6 boutique (3 h) · T7 lieux et sorties, première moitié (3 h) |
| **Vendredi 18** | 6 h | T7 fin des lieux (1 h) · T8 écrans titre et fin (2 h) · T9 sons (1 h) · T10 crédits et dossier (2 h) |

**Points de contrôle**
- Mercredi soir : le joueur se déplace et parle à un PNJ dans la taverne.
- Jeudi soir : la boutique fonctionne et les trois lieux sont reliés.
- Vendredi avant 14 h 30 : premier export de test pour repérer les problèmes d'export. Plus aucune fonctionnalité après.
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

- **Mécaniques ajoutées :** choix à conséquences (loupe, pari, bouteille) et boutique avec cristaux d'âme. Je suis responsable de leur logique dans `GameState` et `Dialogue`.
- **Fichiers dont je suis responsable :** `scripts/game_state.gd`, `scripts/dialogue.gd`, `scripts/transition.gd`, `scripts/joueur.gd`, `scripts/pnj.gd`, `scripts/boutique.gd`, `scripts/lieu*.gd`, `scripts/sortie.gd`, `scripts/ecran_titre.gd`, `scripts/ecran_fin.gd`.
- **Ressources externes :** aucune ressource externe créée par moi. Les sources sont listées dans `CREDITS.txt`.

## 6. Bilan personnel

- **Ce qui a bien marché :**
- **Ce que je referais autrement :**
- **Limites connues dont je suis responsable :** pas de sauvegarde (quitter ramène au prologue), pas de menu pause, clavier et souris uniquement. Ces limites sont déclarées dans la fiche de livraison, section 6.6.
