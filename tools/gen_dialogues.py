"""Génère dialogues/dialogues.json à partir du scénario « Dernière Tournée ».
Chaque réplique est écrite « Nom : texte ». Éditez ce fichier OU directement dialogues.json.
Usage : py tools/gen_dialogues.py
"""
import json, os, re

D = {}

def d(id_, lignes, **effets):
    out = []
    for l in lignes.strip().split('\n'):
        l = l.strip()
        if not l:
            continue
        nom, texte = l.split(' : ', 1)
        out.append({"n": nom.strip(), "t": texte.strip()})
    D[id_] = {"lignes": out, **effets}

d('intro_accident', """
Narrateur : Nuit de Noël. La neige tombe sur une ville endormie.
Narrateur : Eldrion Vaskar sort du dernier bar ouvert, les clés en main, l'âme en miettes.
Narrateur : Plus de fortune. Plus d'épouse. Il lui reste une voiture, et assez d'alcool pour oublier les freins.
Narrateur : Les phares. La glace. Le virage… Puis le silence.
""")
d('ange_accueil', """
Aeliora : Réveille-toi, Eldrion.
Eldrion : Où… suis-je ? Cette lumière… Je suis mort ?
Aeliora : Ton corps repose sur la route. Ton âme, elle, hésite encore.
Eldrion : Et toi, qui es-tu ?
Aeliora : Aeliora, gardienne des secondes chances. Je n'en offre qu'une par siècle.
Aeliora : Trois portes se dressent devant toi. Chacune est un fléau qui t'a dévoré : l'ivresse, le pari, la tentation.
Aeliora : Franchis-les, et la dernière porte te ramènera à la nuit où tout a basculé.
Eldrion : Et si j'échoue ?
Aeliora : Tu recommences la porte. Mais chaque chute use un peu ton âme.
""", pose_drapeau='vu_salle')
d('ange_regles', """
Aeliora : Avance avec les flèches ou ZQSD. Appuie sur E pour parler et agir.
Aeliora : Tu as quelques cristaux d'âme. Ils se gagnent en vainquant les démons.
Aeliora : Dépense-les chez moi, à la boutique. Les démons ne jouent jamais franc jeu.
""")
d('ange_boutique', """
Aeliora : Bienvenue dans la boutique des limbes.
Aeliora : Un bonbon pour éviter une tentation, un chocolat pour courir plus vite, une loupe pour voir ce qui se cache dans les verres.
Aeliora : Choisis bien. Les cristaux ne repoussent pas.
""")
d('boutique_achat', "Aeliora : Excellent choix. Ne le gaspille pas.")
d('boutique_pauvre', "Aeliora : Tes cristaux ne suffisent pas. Reviens plus riche.")
d('boutique_plein', "Aeliora : Tu en as déjà assez. Garde ta monnaie pour plus tard.")
d('ange_conseil_0', """
Aeliora : Commence par la porte d'ambre. C'est là que tout a commencé.
Aeliora : Vyrelle ne triche pas, elle séduit. Ne bois pas plus vite que toi-même.
""")
d('ange_conseil_1', """
Aeliora : Tu as tenu debout. Ce n'était que l'échauffement.
Aeliora : La porte verte t'attend. Ozmaros ne perd jamais… sauf quand on a un peu de coton.
""")
d('ange_conseil_2', """
Aeliora : Tu as battu un tricheur à son propre jeu. Voilà de la lucidité.
Aeliora : La porte rouge est la plus douce, donc la plus dangereuse. Regarde droit devant toi.
""")
d('ange_conseil_3', """
Aeliora : Tu as traversé les trois fléaux. Écoute-moi bien.
Aeliora : La porte dorée vient d'apparaître. Derrière elle, tu pourras tout refaire. Ou tout reperdre.
""")
d('porte2_fermee', "Narrateur : La porte verte reste close. Il faut d'abord vaincre l'ivresse.")
d('porte3_fermee', "Narrateur : La porte rouge reste close. Il faut d'abord vaincre le pari.")
d('porte_ultime_fermee', "Narrateur : Aucune porte dorée ici. Pas encore.")
d('objet_bonbon', "Eldrion : Le bonbon fond sur ma langue. L'image se dissipe.")
d('objet_loupe', "Eldrion : À travers la loupe, un verre brille plus fort que les autres.")
d('objet_chocolat', "Eldrion : Le chocolat me réchauffe. Mes jambes sont plus légères.")

# Porte 1
d('porte1_arrivee', """
Narrateur : Une taverne de brume. Des verres alignés, une odeur de rhum et de cire chaude.
Aeliora : Chaque verre cache un degré différent. Observe, Eldrion. Ne bois pas à l'aveugle.
Vyrelle : Tiens, un habitué ! Assieds-toi, mon beau.
Vyrelle : La règle est simple : tu lances la balle, et dans le verre où elle tombe, mon verre se vide… dans ma gorge. Ou dans la tienne, si c'est moi qui vise.
Vyrelle : Le premier à cent pour cent s'effondre. Et son âme est à moi.
Eldrion : Je n'ai pas peur d'un verre.
Vyrelle : C'est exactement ce que disent tous mes clients.
""")
d('porte1_echec', """
Vyrelle : Déjà à terre ? Ils font pourtant tous la même tête.
Aeliora : Relève-toi. Cherche le verre le plus fort, et vise-le.
""")
d('porte1_victoire', """
Vyrelle : Impossible… Moi, sous la table ?
Eldrion : Je connais trop bien cette sensation. Je n'ai plus envie de la retrouver.
Vyrelle : Tu me fais pitié, et c'est rare. Prends ce que tu veux, et file.
""")
d('porte1_coton', """
Narrateur : Sur le comptoir traîne un coton hydrophile, gorgé de rien du tout. Eldrion le ramasse.
Aeliora : Garde-le précieusement. À la prochaine porte, tu en auras besoin.
""", donne_objet='Coton hydrophile', pose_drapeau='coton_pris')
d('porte1_sortie_bloquee', "Narrateur : Quelque chose sur le comptoir semble utile. Fouille avant de partir.")
d('porte1_vyrelle', "Vyrelle : Tu me fais pitié, et c'est rare. Prends ce que tu veux, et file.")

# Porte 2
d('porte2_arrivee', """
Narrateur : Un salon de jeu aux lustres noirs. Deux verres d'eau, un tas de pièces d'or.
Ozmaros : Bienvenue, monsieur Vaskar. J'ai suivi votre carrière avec un intérêt… comptable.
Ozmaros : Deux verres. Chacun y glisse des pièces, une à cinq par tour. Le premier qui fait déborder le sien perd.
Eldrion : Ton verre est à moitié vide, et le mien est plein à ras bord !
Ozmaros : Ah bon ? Je n'avais pas remarqué.
Aeliora : Si tu poses plus d'une pièce, tu perds sur-le-champ. Mais regarde ce que tu tiens dans la main.
Eldrion : Le coton. Il boit l'eau…
Aeliora : Tamponne, doucement, petit à petit. Garde ton sang-froid.
""")
d('porte2_sans_coton', "Aeliora : Tu n'as pas pris le coton ! Retourne à la porte d'ambre.")
d('porte2_echec', """
Ozmaros : Débordement. Quelle tristesse. Recommençons, voulez-vous ?
Aeliora : Une pièce par tour, pas plus. Le coton fait le reste.
""")
d('porte2_victoire', """
Ozmaros : Mon verre… déborde ?! Non, c'est impossible. J'avais tout calculé !
Eldrion : Tu avais tout truqué. Ce n'est pas pareil.
Ozmaros : Prenez vos gains, monsieur Vaskar. Et ne revenez jamais.
""")
d('porte2_ozmaros', "Ozmaros : Prenez vos gains, monsieur Vaskar. Et ne revenez jamais.")

# Porte 3
d('porte3_arrivee', """
Narrateur : Un long couloir de pierre rouge. À sa gauche, un ravin sans fond.
Aeliora : Traverse. C'est tout. Le plus simple de tous tes défis.
Sylmara : Si simple… que je me demande si tu y arriveras.
Sylmara : Je ne te pousserai pas, Eldrion. C'est toi qui sauteras.
Aeliora : Ne l'écoute pas. Quand les images apparaissent, clique sur les boutons avant qu'elles t'attirent.
""")
d('porte3_illusion_femme', "Sylmara (voix d'Elowen) : Eldrion… viens, je te pardonne tout. Il suffit d'un pas.")
d('porte3_illusion_mere', "Sylmara (voix de sa mère) : Mon fils, tu as l'air si fatigué. Viens te reposer.")
d('porte3_illusion_pere', "Sylmara (voix de son père) : Je suis fier de toi, mon garçon. Approche.")
d('porte3_illusion_resiste', "Eldrion : Vous n'êtes pas réels. Je ne vous suivrai plus.")
d('porte3_echec', """
Sylmara : Tu es tombé si facilement. Je n'ai même pas eu à insister.
Aeliora : Tu as le droit de recommencer. Ne l'oublie pas.
""")
d('porte3_victoire', """
Sylmara : Personne ne résiste à ceux qu'il aime. Sauf toi, apparemment.
Eldrion : Je les aime trop pour les laisser me voir tomber encore.
Sylmara : Alors va. La porte dorée t'attend.
""")

# Fin
d('fin_arrivee', """
Narrateur : La porte s'ouvre sur un trottoir enneigé. Le bar est là, ses néons clignotent.
Narrateur : C'est la nuit de Noël. Eldrion tient les clés de sa voiture. Rien n'a encore eu lieu.
Aeliora : Voilà le moment où tout a basculé. Tu connais la suite.
Aeliora : Cette fois, c'est toi qui choisis.
""")
d('fin_mauvaise', """
Narrateur : Les phares. La glace. Le virage…
Aeliora : Tu n'as rien appris, Eldrion. Reviens quand tu l'auras compris.
""")
d('fin_bonne', """
Eldrion : Les clés ne servent plus à rien. Un taxi, s'il vous plaît.
Narrateur : Il compose un numéro qu'il n'avait plus osé appeler depuis des mois.
Elowen : Eldrion ? Il est tard… Tu vas bien ?
Eldrion : Pas encore. Mais je vais mieux, Elowen. Je te le promets.
Aeliora : Une seconde chance ne se mérite pas. Elle se prend.
Narrateur : Le taxi passe sous la neige. Pour la première fois depuis longtemps, la nuit est paisible.
""", pose_drapeau='fin_jeu')
d('fin_bonne_etoiles', """
Eldrion : Les clés ne servent plus à rien. Un taxi, s'il vous plaît.
Narrateur : Il compose un numéro qu'il n'avait plus osé appeler depuis des mois.
Elowen : Eldrion ? Il est tard… Tu vas bien ?
Eldrion : Pas encore. Mais je vais mieux, Elowen. Je te le promets.
Elowen : Je t'attendrai à la maison. Rentre doucement.
Aeliora : Une seconde chance ne se mérite pas. Elle se prend.
Narrateur : Le taxi passe sous la neige. Pour la première fois depuis longtemps, la nuit est paisible.
""", pose_drapeau='fin_jeu')

out = os.path.join(os.path.dirname(__file__), '..', 'dialogues', 'dialogues.json')
with open(out, 'w', encoding='utf-8') as f:
    json.dump(D, f, ensure_ascii=False, indent=1)
print(len(D), 'dialogues,', sum(len(v['lignes']) for v in D.values()), 'répliques')
