# Deathruction Racing

Prototype de jeu de course 3D à la conduite arcade ou orientée simulation, au choix, réalisé avec Godot 4.7 en GDScript typé. Vous affrontez jusqu'à cinq voitures IA sur sept circuits, sur des tracés aléatoires ou sur ceux que vous dessinez. Vingt et un modes de jeu vont de la course classique au football en voiture, avec un championnat, une école de conduite et neuf arènes.

Les visuels sont des formes simples générées dans Godot, les sons et la musique sont synthétisés : le projet n'utilise aucun asset externe.

![Course en mode Deathruction au coucher du soleil, dans le premier virage](docs/capture.png)

| | |
|---|---|
| ![La Tumbler, turbo allumé, fonce sur une voiture dans une arène](docs/arene.jpg) | ![Voiture à l'arrêt aux stands du circuit Canyon](docs/stands.jpg) |
| **Démolition totale :** la Tumbler, turbo allumé | **Stands :** pneus neufs et réparations |
| ![Course dans la brume vue depuis l'habitacle](docs/habitacle.jpg) | ![Ralenti d'une voiture en feu percutée par la Tumbler](docs/ralenti.jpg) |
| **Vue habitacle :** dans la brume, sur un circuit aléatoire | **Ralenti :** les meilleurs moments après l'arrivée |
| ![Menu principal avec le tracé d'un circuit aléatoire](docs/menu.jpg) | ![Atelier : couleur, bandes, jantes et numéro](docs/atelier.jpg) |
| **Menu :** un numéro à partager pour chaque circuit aléatoire | **Atelier :** une décoration par voiture |

## Lancer le jeu

Il faut [Godot 4.7](https://godotengine.org/download) ou plus récent, en version standard (sans .NET).

```sh
git clone https://github.com/HackTechDev/DeathructionRacingGodot.git
cd DeathructionRacingGodot
godot --path . --import   # une seule fois, après le clonage
godot --path .
```

Remplacez `godot` par le chemin de votre exécutable. Sous Linux, `tools/play.sh` fait tout cela : il trouve Godot, prépare le jeu si besoin et le lance. Vous pouvez aussi importer `project.godot` dans l'éditeur, puis appuyer sur F5.

## Commandes

| Action | Clavier | Manette |
|---|---|---|
| Accélérer | ↑ ou Z | Gâchette droite |
| Freiner, puis reculer à l'arrêt | ↓ ou S | Gâchette gauche |
| Tourner | ← → ou Q D | Stick gauche |
| Frein à main | Espace | A |
| Replacer la voiture | R | Y |
| Changer de vue : poursuite, capot, habitacle | C | R1 / RB |
| Regarder derrière (maintenir) | V | L1 / LB |
| Turbo (Tumbler, Intercepteur, Chevalier) | Maj | X |
| Sauter (Tumbler, Chevalier) | E | B |
| Tirer à la mitrailleuse (Tumbler, maintenir) | X | Clic du stick droit |
| Bélier à gauche, à droite (Tumbler) | B, N | Stick droit à gauche, à droite |
| Utiliser l'arme montée à l'atelier | W (AZERTY) ou Z (QWERTY) | Clic du stick gauche |
| Rapport supérieur, inférieur (boîte manuelle) | F, A (AZERTY) ou Q (QWERTY) | Croix haut, bas |
| Pneus du prochain arrêt | T | Croix gauche |
| Réparer ou non au prochain arrêt | Y | Croix droite |
| Grande carte (Ocean Drive) | I | |
| Appel de phares (Ocean Drive) | L | |
| Changer de station de radio (balades) | O | |
| Mode photo | P | |
| Filmer la partie, puis arrêter | K | |
| Pause | Échap | Start |
| ABS | F1 | |
| Antipatinage | F2 | |
| Télémétrie | F3 | |
| Images par seconde et effets graphiques | F4, puis 1 à 9 et 0 pour chaque effet | |
| Couper le son | M | |
| Afficher ou masquer le fantôme | G | |

Les lettres suivent la position des touches : ZQSD sur un clavier AZERTY, WASD sur un QWERTY. Si les deux flèches de direction sont enfoncées, la dernière l'emporte. Les touches du clavier se changent dans **Options**, sauf celles de la pause, de la télémétrie et des effets graphiques. La manette n'a pas encore été testée avec du matériel réel.

## Modes de jeu

- **Classique :** le premier à l'arrivée gagne.
- **Deathruction :** chaque choc que vous infligez rapporte des points, une épave en rapporte plus, et les places à l'arrivée comptent aussi. Points et classement sont figés à votre arrivée. Une voiture détruite repart réparée après trois secondes.
- **Élimination :** à chaque tour, la dernière voiture à passer la ligne est éliminée.
- **Arène :** pas de circuit ni de tours. Détruisez toutes les voitures d'une piste close, le plus vite possible. Elles vous fuient, et paniquent parfois quand vous les serrez de près.
- **Proie :** les rôles s'inversent. Toutes les voitures vous chassent, de plus en plus vite, et celles que vous poussez à la faute reviennent réparées. Survivez le plus longtemps possible.
- **Vagues :** des attaquants de plus en plus nombreux, solides et rapides, et aucune réparation pour vous. Détruisez-en le plus possible.

- **Démolition totale :** chacun pour soi. Les IA s'attaquent aussi entre elles, et la dernière voiture qui roule gagne. La tôle fatigue avec le temps : les chocs font de plus en plus mal.

- **Cascades :** 90 secondes pour marquer des points sur des tremplins et un looping. Chaque atterrissage abîme la voiture, surtout après une longue chute ou sur le toit : visez une réception à plat. Si la voiture reste sur le toit ou sur le flanc, un menu propose après quelques secondes de la redresser. Avant de revenir au menu, vos six meilleures cascades se revoient au ralenti, une par une ou à la suite.
- **Chat :** la voiture touchée devient le chat. Le perdant est celui qui l'a été le plus longtemps.
- **Équipes :** bleus contre rouges, en démolition.
- **Contrat :** deux minutes pour détruire une cible protégée par ses gardes du corps.
- **Boss :** une Tumbler armée, contre vous et vos alliés.
- **Roi de la colline :** deux minutes pour tenir, seul, une zone lumineuse. À deux dedans, elle ne compte pour personne. Elle se déplace toutes les 30 secondes.
- **Bagnole-ball :** deux équipes, un ballon géant et deux buts.
- **Contre-la-montre :** seul en piste, contre le fantôme de la prochaine médaille.
- **Poursuite :** semez la police jusqu'à l'arrivée. Deux voitures vous chassent, les autres tiennent des barrages, et les renforts se placent plus loin devant vous. Arrêté près d'un policier pendant trois secondes, ou votre voiture détruite, c'est perdu.
- **Convoi :** escortez un fourgon fragile jusqu'à l'arrivée. Les adversaires ne visent que lui ; détruits, ils reviennent douze secondes plus tard.
- **Convoi blindé :** l'inverse. Un Colosse escorté file vers l'arrivée : détruisez-le avant. Seuls vos coups l'abîment vraiment. Son escorte ne vise que vous ; détruite, elle revient douze secondes plus tard, et vous après trois.
- **Spéciale :** un rallye contre la montre. Les voitures partent toutes les cinq secondes, une par une, pour un seul passage. Le classement additionne les temps ; les dégâts restent d'une spéciale à l'autre, chacune sur un autre circuit. Choisissez le nombre de spéciales dans le menu.
- **Course de côte :** du bas au sommet, seul en piste, départ arrêté et un seul passage. Des médailles, un record et des fantômes, comme au contre-la-montre. Deux routes : le Col du Vautour, en bitume, et la Mine abandonnée, en terre.
- **Balade :** aucune course, juste le paysage. La route de la Corniche fait le tour d'une île, la mer à droite : plages, falaises, villages, champs de lavande, pinèdes et phare. Le soleil se couche sur l'eau, puis viennent les étoiles, la lune et les fenêtres éclairées. Des voitures tranquilles sont à doubler ; la ligne **Circulation** règle leur nombre, « Aucun » compris. Ni chrono, ni dégâts, ni usure, et une musique calme. La nuit tombe en quatre minutes environ, un tour d'île sans se presser. Sur le circuit **Ocean Drive**, la balade passe en ville, ambiance années 80, et la ville est ouverte : on prend n'importe quelle rue, dans n'importe quel sens, on roule sur les trottoirs et la plage, on traverse la baie par le grand pont ou l'une des deux digues. Ni tour, ni arrivée, ni alerte de contresens ; l'heure de la ville s'affiche en haut à gauche, et la carte montre les rues. Les immeubles, eux, sont solides, et ici les chocs abîment les voitures ; détruite, la vôtre est réparée après trois secondes. Une voiture tombée à l'eau revient dans la rue la plus proche. La circulation choisit sa route à chaque carrefour. Passants de toutes sortes, qui s'écartent d'un bond, terrasses, marchands de glaces, voitures garées d'époque ; hôtels Art déco à néons devant la plage, grand pont à haubans face au soleil couchant, tours dont les fenêtres s'allument une à une, marina et ses yachts. Le bitume mouillé reflète les lumières sans rien changer à l'adhérence, sauf pendant un orage ; la circulation est plus dense, la nuit tombe en trois minutes, et la musique est au synthétiseur. Dans les autres modes, Ocean Drive reste un circuit fermé. Ce qu'on peut y faire est décrit dans [Vivre à Ocean Drive](#vivre-à-ocean-drive). Les autres circuits s'y prêtent aussi.
- **École de conduite :** cinq leçons de freinage, d'ABS, de slalom, de trajectoire et de dérapage. Trois essais par leçon.

Les modes sans circuit se jouent dans l'une des neuf arènes. Certaines ont leurs pièges : glace et huile dans la Patinoire, scies et presses dans l'Usine. Des bonus à ramasser peuvent s'y ajouter. Le meilleur résultat est conservé pour chaque arène, mode, voiture, nombre d'adversaires, difficulté et style de conduite. Modifier une arène remet ses records à zéro.

## Vivre à Ocean Drive

En balade, la ville d'Ocean Drive propose de quoi s'occuper. L'argent gagné se garde d'une partie à l'autre, à part de celui du championnat.

- **Cercles au sol :** chacun marque un lieu où s'arrêter, avec un rayon lumineux visible de loin. Son nom et ce qu'on y fait s'affichent quand vous approchez.
- **Taxi :** arrêtez-vous dans un anneau jaune pour prendre un client, puis dans celui de sa destination. Certains veulent du calme : chaque choc réduit le pourboire. D'autres veulent des sensations : glissez et sautez. En retard, la course est payée moitié prix.
- **Livraisons :** même principe avec les anneaux bleus. Les chocs abîment le colis, et la police le saisit si elle vous arrête.
- **Duels :** faites un appel de phares près d'une autre voiture. Le premier au point indiqué gagne 120 $. Le bus et la police refusent.
- **Police :** une patrouille roule en ville dès que la circulation compte deux voitures, et une seconde à partir de cinq. Un accrochage, un excès de vitesse (120 km/h), un feu rouge grillé ou du mobilier renversé sous ses yeux lance la poursuite. Restez assez loin d'elle, ou passez à l'atelier de peinture (anneau violet) hors de sa vue. Immobile près d'elle, vous êtes arrêté et payez l'amende.
- **Peinture :** l'anneau violet répare et repeint la voiture pour 25 $, ou pour ce qu'il vous reste.
- **Grande carte :** elle arrête le jeu et montre missions, ateliers et circulation. Un clic, ou les flèches puis Entrée, pose un repère ; l'itinéraire s'affiche sur le petit plan. Retour arrière l'enlève, ou abandonne la mission.
- **Flamants roses :** vingt sont cachés au bord des rues. Les trouver tous débloque une teinte.
- **Rues vivantes :** la circulation s'arrête aux feux et les piétons traversent. Taxi, bus et modèles des années 80 y roulent. Bornes d'incendie, poubelles et parasols s'envolent sous vos roues.
- **Pont basculant :** la digue du sud se lève de temps en temps pour un yacht. Au début, elle fait un tremplin.
- **Ciel :** la nuit laisse place à l'aube puis au jour, avant un nouveau couchant. Un orage éclate parfois ; la route devient alors glissante.
- **Radio :** cinq stations, ou le silence. Elle marche dans toutes les balades, et vous pouvez y ajouter les vôtres.

### Ajouter vos radios

Le didacticiel [Créer sa propre radio](docs/creer-une-radio.md) explique tout pas à pas. En résumé :

Vos radios se mêlent à celles du jeu, rangées par fréquence. Tout tient dans le dossier `radios` du jeu : à côté de l'exécutable, ou à la racine du projet si vous avez le code source. **Options**, **Mes radios : ouvrir le dossier** le crée et l'ouvre, avec un fichier `radios.json` à compléter :

```json
{
	"radios": [
		{
			"nom": "Radio Garage",
			"frequence": 95.5,
			"fichiers": ["garage/morceau1.mp3", "garage/morceau2.mp4"]
		}
	]
}
```

- Les chemins partent de ce dossier : copiez-y vos MP3 ou MP4 (`.mp4`, `.m4a`), dans des sous-dossiers si vous voulez. Les autres formats et les fichiers rangés ailleurs sont ignorés.
- D'un MP4, seul le son est joué. Il faut pour cela que [ffmpeg](https://ffmpeg.org) soit installé et accessible dans le PATH. Au premier passage, la préparation demande quelques secondes ; le son est ensuite gardé dans les données du jeu, dans la limite de 1 Go.
- `tools/build_radios.py` écrit `radios.json` tout seul, après avoir converti les MP4 en MP3 : une radio pour le dossier, une par sous-dossier. Relancé après un ajout, il garde les noms et fréquences que vous avez choisis.
- Les morceaux passent dans l'ordre, puis reprennent au début. Une station quittée reprend là où elle en était, le temps de la balade.
- Le fichier est relu au début de chaque balade. S'il contient une erreur, le jeu vous le dit peu après le départ.
- La version web n'a pas accès à vos dossiers et garde ses cinq stations.

### Affiches

Dans tous les modes, des affiches bordent le circuit et couvrent des tours, avec des bannières sur les lampadaires et des enseignes assorties. **Options**, ligne **Affiches d'Ocean Drive**, choisit la collection : **Aucune**, **Miami** (front de mer et années 80, celle de départ), **Sam** (l'IA, les tokens, la chaîne MetalHorreur et le metal) ou **Les miennes**. Cette dernière se lit dans `posters.json`, dans le dossier `Deathruction Racing` de vos Images : slogans dessinés par le jeu ou images PNG et JPG. Le didacticiel [Créer ses affiches](docs/creer-ses-affiches.md) explique tout.

## Fantôme et records

Votre meilleur tour est conservé pour chaque voiture sur chaque circuit et chaque style de conduite, tous modes confondus. Il est rejoué par une voiture fantôme translucide, sans collision, et le HUD affiche votre écart avec elle au même endroit de la piste.

Arcade et Simulation ont chacun leurs records et leurs fantômes ; ceux établis avant ce choix vont avec Simulation. Un tour ou une partie en arène où vous changez de conduite ne compte pas.

Les records sont rangés dans `user://records/` (ceux d'Arcade dans son sous-dossier `arcade`), dans le dossier de données du jeu, les options et la décoration des voitures dans `user://settings.cfg`, et les statistiques dans `user://stats.cfg`. Supprimez un fichier pour effacer son contenu. Modifier le tracé ou la largeur d'un circuit rend ses anciens records caducs.

En contre-la-montre, les temps d'or, d'argent et de bronze sont calculés pour chaque circuit et chaque voiture. **Exporter** enregistre votre meilleur tour dans un petit fichier ; un ami l'ouvre avec **Importer** et court contre votre fantôme, en violet. Il lui faut le même circuit, la même voiture et la même conduite ; un circuit que vous avez dessiné s'exporte depuis l'éditeur.

Le **défi du jour** tire de la date un circuit, une voiture et un ciel : les mêmes pour tout le monde. Son écran montre vos derniers jours et votre série de jours consécutifs, et **Copier le résultat** prépare un message pour vos amis. L'historique est dans `user://daily.cfg`. La date est celle du temps universel.

## Championnat

Huit manches par saison, face aux cinq pilotes : six sur circuit, une de Démolition totale et une de Bagnole-ball. Le calendrier change à chaque saison. Un sponsor propose un contrat à chaque manche, comme détruire un pilote désigné, finir sans pénalité ou marquer deux buts : le remplir rapporte une prime, le manquer ne coûte rien. Les pilotes se souviennent de vous : malmené, l'un d'eux devient votre ennemi juré, plus rapide et toujours sur vous ; respecté, un autre devient votre allié et vous épargne. Entre deux saisons, ils changent de voiture, sauf le mieux classé. Chaque place rapporte des points et de l'argent. Au garage, vous réparez la voiture, dont les dégâts restent d'une manche à l'autre, vous améliorez moteur, pneus et blindage, et vous achetez d'autres modèles. Les adversaires progressent à chaque saison. Tout est conservé dans `user://career.cfg`.

## Avant et pendant la course

- **Réglages :** appui, répartition du freinage, longueur des rapports, motricité et suspension se règlent dans le menu, et sont conservés pour chaque voiture. Les records restent communs à tous les réglages d'un modèle.
- **Équipement de la Tumbler :** quatre jauges, à côté des dégâts, montrent la réserve de turbo, la recharge du saut, l'échauffement de la mitrailleuse et la recharge du bélier. En surchauffe, elle s'arrête le temps de refroidir. Le tir se corrige un peu vers une voiture proche de l'axe. Très solide, elle perd peu de solidité dans un choc, mais ses plaques de blindage s'arrachent. La mitrailleuse finit par partir aussi. Le bélier sort du flanc gauche ou droit, au choix, et repousse violemment la voiture d'à côté ; une légère part plus loin qu'un camion. Contre un mur, il déporte brutalement la Tumbler de l'autre côté, sans l'abîmer. Les deux côtés partagent la même recharge. Les touches sont rappelées au départ.
- **Atelier :** couleur, peinture, bandes, numéro, jantes et vitres (fumées, noires ou colorées), conservés pour chaque voiture. Dix-huit décorations sont à gagner avec les succès.
- **Choix conservés :** au lancement, le menu reprend le mode, le circuit, la voiture et les autres réglages de la dernière fois.
- **Voir la voiture de près :** au menu, à l'atelier et au garage, la molette zoome, le clic droit maintenu tourne autour de la voiture, et le clic gauche arrête ou relance la rotation automatique.
- **Armes :** l'atelier monte sur n'importe quelle voiture un bidon d'huile, des mines ou un harpon. Les adversaires sont alors armés eux aussi.
- **Arme maison :** chaque modèle a aussi la sienne, à choisir à l'atelier. Elle s'utilise avec la même touche.
  - Colosse, pare-buffle : un élan, puis la voiture de devant est projetée.
  - Bison, treuil : un harpon plus long et bien plus fort.
  - Intercepteur, clous : ils crèvent les pneus.
  - Puce, ressorts : un saut, et une onde de choc à l'atterrissage.
  - Sprint, nitro : une forte accélération.
  - Rallye, jet de gravier : il ralentit les poursuivants.
  - Titan, trompe de choc : elle repousse tout le monde autour.
  - Mistral, souffle : il renvoie en arrière les poursuivants.
  - Cargo et Megan 3 Break, caisses : deux obstacles qui freinent net.
  - Dune, sable : une grande nappe glissante.
  - Tumbler, chapelet de mines : trois d'un coup, en travers de la route.
  - Chevalier, brouilleur : il coupe le moteur de la voiture de devant pendant 2,5 secondes.
  - Ventura, flash : un éclair rose éblouit les poursuivants, qui ralentissent et font un écart.
- **Bélier à l'atelier :** il se monte sur toutes les voitures, en moins puissant que celui de la Tumbler. Mêmes touches (B et N) ; celle de l'arme le sort du côté où il y a quelqu'un. Sur la Tumbler, il recharge plus vite.
- **Écrasement :** envoyer une voiture contre un mur rapporte 30 points en Deathruction et 1 en Démolition totale, avec un ralenti pour le vôtre.
- **Duel de Tumbler :** si vous prenez la Tumbler en Deathruction, Proie, Vagues, Démolition totale ou Équipes, un adversaire en prend une aussi, et se sert de son bélier.
- **Boîte manuelle :** dans les options.
- **Sensibilité de la direction :** dans les options, de 20 % (douce) à 150 % (vive), au clavier comme à la manette. Elle change la vitesse du volant, pas l'angle des roues.
- **Copilote :** en spéciale et sur les pistes de rallye, il annonce à l'écran les virages et les bosses, comme « Épingle gauche, 80 m ». Les options le proposent aussi sur tous les circuits, ou jamais.
- **Ciel :** matin, midi, coucher de soleil, brume, pluie ou nuit. Sous la pluie, l'adhérence baisse et des flaques se forment. La nuit, les phares éclairent la piste. Avec **Variable**, la course part sur le sec et la pluie arrive en route, puis cesse parfois avant la fin. Une image HDR, peinte d'après le ciel choisi, donne la lumière des ombres et les reflets ; un ciel peut recevoir une vraie photo HDRI à la place (`panorama`, dans `resources/skies/`).
- **Circuit aléatoire :** à la fin de la liste des circuits, juste avant les vôtres. Un même numéro donne toujours le même tracé : partagez-le pour courir sur le même. Chaque numéro a ses records et son fantôme.
- **Poussière et boue :** sur la terre et la neige, les roues lèvent un nuage qui gêne ceux qui suivent, et la carrosserie se salit. La pluie la rince ; un arrêt aux stands la lave.
- **Pneus :** ils s'usent en roulant, et surtout en glissant, jusqu'à perdre 30 % d'adhérence. Le menu les propose inusables, normaux ou fragiles. Les pneus pluie tiennent la route mouillée mais s'usent vite sur le sec : montez-les aux stands quand l'averse arrive. Une course avec stands qui commence sous la pluie part en pneus pluie. Les pneus terre mordent dans la terre et la neige, mais glissent et s'usent sur le bitume : sur une piste de rallye, tout le monde part avec.
- **Débris :** avec « Piste piégée », les débris et le décor cassé restent sur la piste jusqu'à la fin, et les gros chocs y laissent de l'huile.
- **État des pneus :** autour des dégâts, en bas de l'écran, quatre repères montrent leur usure.
- **Stands :** ils sont à droite, juste après la ligne de départ. Arrêtez-vous entre la ligne jaune et le mur : la voiture repart avec des pneus neufs et réparée, après 2,5 secondes ou plus selon les dégâts. Choisissez en roulant la gomme du prochain arrêt : les tendres accrochent mieux, les durs durent plus longtemps. Vous pouvez aussi renoncer aux réparations pour repartir plus vite. Les IA s'y arrêtent aussi, sauf en Deathruction et en Élimination.
- **Drapeaux et pénalités :** en course classique, ne doublez pas sous drapeau jaune, ne coupez pas les virages et roulez à moins de 90 km/h aux stands. Chaque faute ajoute 3 ou 5 secondes à votre temps.
- **Rivalités :** un pilote que vous percutez vous le dit à la radio, s'en souvient, et peut vous viser à la course suivante.
- **Dérapages :** une belle glisse rapporte des points, ajoutés à vos statistiques.
- **Ralenti :** à la fin, « Revoir les meilleurs moments » rejoue les épaves, les gros chocs et votre arrivée.
- **Caméra dynamique :** en vue de poursuite, elle suit la voiture dans ses dérapages, regarde vers la sortie du virage, se penche, prend de la hauteur dans les sauts et accuse les chocs. Trois réglages dans les options : non, légère ou forte. Elle est plus calme en conduite simulation.
- **Mode photo :** depuis la pause ou pendant un ralenti, avec caméra libre et zoom, et six filtres : néon, carte postale, noir et blanc, sépia, cassette vidéo et cinéma. Les touches de changement de rapport passent de l'un à l'autre. Les images vont dans le dossier Images, sous `Deathruction Racing`.
- **Vidéo :** K commence à filmer la partie, et K arrête. La vidéo (AVI, son compris) va dans le dossier Vidéos, sous `Deathruction Racing`. Le compteur rouge en haut de l'écran apparaît aussi dans la vidéo. Comptez environ 200 Mo par minute, et dix minutes au plus ; quitter la partie l'enregistre aussi. Indisponible dans la version web.
- **Ambiance :** le public réagit aux chocs près des tribunes et un speaker commente. La musique et le speaker se règlent dans les options.
- **Succès :** dix-huit défis, chacun avec sa récompense, et vos statistiques, depuis le menu. Une épave vous est attribuée si vous avez touché la voiture dans les quatre secondes.
- **Chargement :** un message couvre l'écran pendant que le décor se construit, quelques secondes pour Ocean Drive.
- **Options :** volumes, conduite arcade ou simulation, qualité graphique, résolution, plein écran, synchronisation verticale, caméra dynamique, caméra d'épave et touches. Elles s'ouvrent depuis le menu ou la pause. Si le jeu manque de fluidité, essayez la qualité basse, ou une résolution plus faible. En fenêtre, la résolution règle la taille de celle-ci ; en plein écran, la finesse de l'image, sans toucher aux textes. « Automatique » garde une fenêtre de 1280 × 720, ou la définition de l'écran.
- **Qualité graphique :** trois niveaux. *Basse* réduit l'image et retire les ombres, les halos et les reflets. *Moyenne* ajoute les ombres, le halo des phares et des néons, et les reflets du décor dans les flaques. *Haute* y ajoute les reflets de l'écran sur route mouillée et les faisceaux de lumière dans la brume : elle demande une vraie carte graphique. F4 puis un chiffre change un effet à la fois, jusqu'au prochain changement de niveau.
- **Quitter :** la croix de la fenêtre, Échap dans le menu principal et les boutons **Quitter** demandent confirmation.

## Contenu

- **Conduite :** couple moteur selon le régime, vraie rotation des roues avec patinage et blocage, boîte automatique ou manuelle, transferts de charge, appui, aspiration, ABS, antipatinage et aide au virage, qui s'efface au frein à main pour laisser déraper. **Options**, ligne **Conduite**, propose deux styles, pour toutes les voitures. **Arcade**, celui de départ : direction souple, même à haute vitesse, et freinage renforcé ; le champ de vision s'élargit, la caméra recule à l'accélération et tremble légèrement, et des traits de vitesse filent aux bords de l'écran. **Simulation** : direction plus ferme à haute vitesse, freinage plus long, pneus qui décrochent davantage, caméra plus haute et sans effets.
- **Voitures :** quatorze modèles, en traction, propulsion ou quatre roues motrices : quatre berlines (Puce, Sprint, Rallye, Titan), quatre coupés (Mistral ; Intercepteur, un V8 noir à compresseur inspiré de *Mad Max* ; Chevalier, inspiré de KITT dans *K 2000*, avec son balayage rouge, son turbo et son saut ; Ventura, blanche et large, aux flancs striés, dans l'esprit de *Miami Vice*), un break familial rouge (Megan 3 Break), un pick-up (Bison), un fourgon (Cargo), un camion américain (Colosse), un buggy (Dune) et un blindé à turbine (Tumbler). Chacun a ses détails : phares ronds et galerie chargée pour la Puce, rampe de phares pour la Rallye, calandre chromée pour la Titan, V10 visible sous la lunette de la Mistral, treuil et snorkel pour le Bison, ressorts apparents pour le Dune… Les vitres laissent voir l'habitacle et le pilote, casqué aux couleurs de la voiture. La vue de l'intérieur montre le véritable habitacle de chaque modèle, avec un volant qui tourne, un compte-tours et un compteur de vitesse qui fonctionnent. Chaque modèle a son dessin de jante, et les plus grandes roues portent des pneus à crampons.
- **Dégâts :** avant, arrière et flancs s'abîment séparément, avec un effet sur la puissance, la direction et l'appui. Où que soient les dégâts, la voiture ralentit, selon sa zone la plus touchée. Sur circuit, elle ne tient plus que 110 à 135 km/h quand celle-ci est orange, 60 à 80 km/h quand elle est toute rouge, et moins de 70 au bord de l'épave, même dans le sillage d'un adversaire. En arène, la perte est moins forte, pour garder de l'élan. Une réparation lui rend sa vitesse. La tôle se froisse au point d'impact. Les portières s'entrouvrent puis s'arrachent, les vitres cassent, et les frottements laissent des rayures et des étincelles. Une roue trop touchée s'arrache, et une voiture presque détruite prend feu.
- **Décor destructible :** pneus, chevrons, cônes, barrières et caisses volent en éclats, puis se remettent en place après 25 secondes.
- **Décor :** tribunes à bancs et spectateurs, garages ouverts et meublés, immeubles à vitrines, arbres, rochers et falaises en couches. Au loin et en qualité basse, des modèles simples les remplacent.
- **Circuits :** neuf tracés, dont un de montagne avec côtes et virages relevés, un rallye en terre, glissant, qui grimpe en lacets puis plonge entre les épingles, un circuit d'hiver, enneigé et semé de plaques de verglas, un en huit, qui se croise à niveau, une longue route côtière de 5,5 km et une ville balnéaire de 5,3 km, modifiables dans l'éditeur, avec tribunes, garages, panneaux, végétation et bâtiments générés autour.
- **IA :** même physique que le joueur, cinq pilotes et trois niveaux de difficulté. Talonnez-les : sous pression, ils freinent trop tard, élargissent ou hésitent, selon leur sang-froid.
- **Course :** checkpoints à franchir dans l'ordre, chronos au millième, classement en direct, mini-carte et résultats.

## Dessiner un circuit dans le jeu

**Éditeur**, dans le menu, ouvre le plan d'un circuit vu du dessus :

- Glissez les points, cliquez sur la piste pour en ajouter un, et faites un clic droit pour en supprimer. La molette zoome.
- Réglez la largeur, le dégagement et la hauteur de chaque point : le circuit prend du relief dès qu'un point monte.
- Choisissez le revêtement : bitume, terre ou neige. Il part avec le circuit quand vous le partagez.
- Le message en haut à gauche dit si le tracé est bon, ou ce qui ne va pas.
- **Essayer** lance trois tours sur le circuit, et **Enregistrer** l'ajoute à la liste des circuits du menu. Un tracé à corriger est gardé comme brouillon.

Les stands disparaissent s'il n'y a pas assez de ligne droite après le départ. La piste peut se croiser, à condition d'être plate, avec un croisement proche de l'angle droit et loin du départ. Les circuits sont rangés dans `user://circuits/`.

**Exporter** enregistre le circuit dans un fichier `.circuit` à envoyer à un ami, qui l'ouvre avec **Importer**. Si le nom est déjà pris par un autre tracé, le circuit reçu est numéroté.

## Dessiner une arène dans le jeu

**Éditeur**, puis **Arènes…** :

- Choisissez une pièce (pilier, tremplin, scie, huile, caisse…) et cliquez pour la poser. Glissez-la pour la déplacer, réglez son angle, ou supprimez-la d'un clic droit.
- Réglez le rayon et la forme, ronde ou en étoile. Jusqu'à quarante pièces.
- Laissez libres le centre et la bande le long de l'enceinte, où démarrent les voitures : le message en haut à gauche signale ce qui gêne.

**Essayer**, **Enregistrer**, **Exporter** et **Importer** marchent comme pour les circuits. Les arènes enregistrées s'ajoutent à la liste de tous les modes en arène. Elles sont rangées dans `user://arenas/`.

## Créer ou modifier un circuit dans Godot

1. Pour modifier un circuit, ouvrez une scène de `scenes/tracks/`. Pour en créer un, dupliquez-la d'abord : le nouveau fichier apparaîtra tout seul dans le menu.
2. Sélectionnez le nœud `Centerline`. Dans la vue 3D, déplacez les points et leurs poignées, ou servez-vous de la barre d'outils de la courbe pour en ajouter ou en supprimer. Le circuit se reconstruit aussitôt. La courbe reste fermée, et à plat sauf si `has_relief` est coché sur la racine.
3. Sélectionnez le nœud racine pour changer le nom, la largeur, les murs, le revêtement et la couleur de la route ou celle du terrain. Le bouton **Arrondir toute la courbe** recalcule toutes les poignées, et **Inverser le sens** retourne le circuit. Ctrl+Z annule les deux.
4. Si un triangle jaune apparaît sur la racine, survolez-le : il signale un virage trop serré, deux portions trop proches ou une grille de départ ou des stands en virage.

### Modifier la ville d'Ocean Drive

Ouvrez `scenes/tracks/ocean_drive.tscn`. La ville se reconstruit à chaque changement.

- **Rues :** chaque `Path3D` rangé sous le nœud `Streets` est une rue. Déplacez ses points, dupliquez-la ou supprimez-la. Elle se raccorde au circuit ou à une rue voisine si son bout en est proche, et forme un carrefour là où elle en croise une autre. Au-dessus de l'eau, elle devient une digue ; élevez alors ses points.
- **Bâtiments :** ajoutez un nœud `CityLandmark` sous la racine, choisissez son genre (hôtel, tour, villa, camion à glaces, panneau…) et sa couleur, puis placez-le. Le décor automatique lui laisse la place.
- **Pont basculant :** le repère `Drawbridge` se déplace ; le pont s'installe sur la digue la plus proche. Supprimez-le pour s'en passer.
- **Animation :** sur le nœud `Scenery`, le groupe **Ville** règle les voitures garées, les passants et le mobilier. `layout_seed` redistribue le tout.
- **Affiches :** dans le même groupe, `propaganda` les affiche ou les retire toutes. Les collections livrées sont dans `resources/city/posters/`, les dessins dans `poster_art.gd`, `poster_hero.gd` (le personnage) et `poster_scenes.gd`.

Le premier point de la courbe est la ligne de départ. Prévoyez environ 50 m de ligne droite avant lui pour la grille, et 110 m après pour les stands. Ces derniers se déplacent ou se suppriment avec `pit_start` et `pit_length` sur la racine.

Le décor se replace tout seul derrière les murs. Le nœud `Scenery` règle le paysage (campagne ou désert), le nombre d'arbres et de bâtiments, et leur répartition (`layout_seed`). Le nœud `Props` place les objets destructibles dans les virages : décochez `is_enabled` pour les retirer.

## Créer ou modifier une arène

Les arènes sont dans `scenes/arenas/`. Dupliquez-en une pour en créer une nouvelle : elle apparaît dans le menu.

- Sur le nœud racine, réglez le nom, le rayon, l'enceinte et le nombre de branches (0 pour une arène ronde).
- `has_scenery` affiche ou retire les gradins et l'éclairage.
- Sous `Obstacles`, déplacez, dupliquez ou supprimez les piliers et les blocs : les voitures les contournent d'après leur `avoid_radius`. Laissez libre une bande de 20 m le long de l'enceinte, où les voitures démarrent.
- Sous `Patches` et `Movers`, ajoutés au besoin, placez les sols piégés et les obstacles mobiles. Prenez modèle sur la Patinoire et l'Usine.
- Sous `Props`, faites de même avec les objets destructibles, ou glissez-en d'autres depuis `scenes/props/`.

## Régler le jeu

| Emplacement | Contenu |
|---|---|
| `resources/cars/` | Physique, gabarit et solidité de chaque voiture |
| `scenes/bodies/` | Carrosseries |
| `resources/drivers/` | Niveau, sang-froid, style et voiture de chaque IA |
| `resources/skies/` | Lumière, ciel, brume et pluie |
| `resources/surfaces/` | Adhérence, traces et poussière des revêtements |
| `scenes/tracks/` | Circuits |
| `scenes/arenas/` | Arènes |
| `scenes/props/` | Objets destructibles |
| `resources/default_race.tres` | Course jouée quand on lance `scenes/race.tscn` directement |

Une voiture, un pilote ou un ciel ajouté dans son dossier apparaît aussi dans le menu.

### Créer un modèle de voiture

1. Dans l'éditeur, faites un clic droit sur `scenes/bodies/berline.tscn`, puis « Nouvelle scène héritée ». Déplacez, masquez ou ajoutez des pièces, sans renommer celles d'origine. Portières, ailes, `Nose` et `Tail` gardent un maillage `TaperedBoxMesh`, dont dépendent les rayures. Une pièce sans matériau prend la couleur de la voiture. Réutilisez les matériaux de `resources/materials/` : les pièces d'un même matériau sont dessinées en une fois. Placez l'habitacle (`Interior`) pour que le casque soit au point `cockpit_eye`, et choisissez la jante avec `rim_style`.
2. Sur la racine, réglez la longueur jusqu'aux pare-chocs (`reach`) pour que rien n'entre dans les murs, la collision de l'habitacle, les points de vue du conducteur, la position du moteur, le recul de la caméra (`chase_scale`), celle de l'équipement et la liste des pièces ajoutées qui peuvent s'arracher.
3. Les pièces sont réunies au lancement en un maillage par matériau (`CarBatch`). Réutilisez les matériaux de `resources/materials/` : chaque matériau de plus coûte un dessin. Un script qui modifie une pièce doit ensuite appeler `car.batch.refresh()`.
4. Dupliquez un fichier de `resources/cars/`, choisissez la nouvelle scène dans `body_scene`, puis réglez la physique et la couleur d'origine (`factory_color`). Le groupe « Équipement » donne à n'importe quel modèle un turbo, un saut ou une mitrailleuse ; cette dernière demande aussi des canons dans la carrosserie. Les arêtes des boîtes et des cylindres sont arrondies à l'affichage, et les ailes, joints et rivets s'ajoutent tout seuls : réglez-les dans le groupe « Finitions » de la carrosserie.

## Tester le jeu

```sh
GODOT=/chemin/vers/godot tools/test.sh            # tout
GODOT=/chemin/vers/godot tools/test.sh --quick    # tests unitaires et écrans
GODOT=/chemin/vers/godot tools/test.sh "simulate 15"   # un seul mode
GODOT=/chemin/vers/godot tools/effects_cost.sh    # coût de chaque effet graphique sur cette machine
```

Le script joue sans affichage une partie dans chaque mode, la termine et vérifie ses résultats. Le moindre avertissement de Godot compte comme un échec. Vos records ne sont pas touchés, et le rendu n'est pas vérifié. `JOBS` règle le nombre de parties simultanées.

## Exporter le jeu

Les modèles d'exportation de votre version de Godot doivent être installés (Éditeur > Gérer les modèles d'exportation). `GODOT` est inutile si `godot` est dans le PATH. Avec `--debug`, les scripts exportent une version de débogage.

### Linux

```sh
GODOT=/chemin/vers/godot tools/export_linux.sh
```

Le script crée dans `export/linux/` un exécutable autonome et une archive à partager, après avoir vérifié que le jeu démarre.

### Windows

```sh
GODOT=/chemin/vers/godot tools/export_windows.sh
```

L'export se fait depuis Linux, sans Wine ; il faut la commande `zip`. Le script crée dans `export/windows/` un `.exe` autonome et une archive à partager. Il vérifie que le contenu du jeu démarre, mais l'exécutable lui-même reste à essayer sous Windows. Comme il n'est pas signé, Windows peut afficher un avertissement au premier lancement : « Informations complémentaires », puis « Exécuter quand même ».

### Web

```sh
GODOT=/chemin/vers/godot tools/export_web.sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory export/web/DeathructionRacing
```

Ouvrez ensuite http://localhost:8000 : un navigateur refuse de lancer le jeu directement depuis le disque. Le script crée dans `export/web/` un dossier à héberger et une archive zip prête pour itch.io. Aucun réglage particulier du serveur n'est nécessaire.

Différences avec la version Linux :

- Le jeu est plus lent : il démarre en qualité graphique basse. Sur un ordinateur modeste, il peut passer au ralenti dans les carambolages : réduisez alors le nombre d'adversaires.
- Les bandes et les numéros des voitures ne s'affichent pas.
- Les photos arrivent dans les téléchargements du navigateur.
- Records et options restent dans le navigateur, et disparaissent si l'on efface ses données.

### Site web

```sh
GODOT=/chemin/vers/godot tools/build_website.sh
```

Le script refait les exports web, Linux et Windows et les copie dans le site du jeu, cherché dans `../DeathructionRacing_website` ou dans la variable `DEATHRUCTION_WEBSITE`. Il met aussi à jour les tailles affichées et les empreintes des archives. `--no-export` reprend les exports existants, et `--serve` ouvre le site en local. Rien n'est mis en ligne.

## Organisation

- `scenes/` : menu, voiture, circuits, course et terrain d'essai (`test_ground.tscn`)
- `scripts/` : code, réparti entre voiture, commandes, IA, circuit, arène, course, championnat, école, éditeurs, décor, objets destructibles, ralentis, statistiques, options, effets, sons et caméra
- `ui/` : HUD, mini-carte, menus et télémétrie
- `resources/` : réglages
- `tests/` : tests unitaires et parties simulées

## Suite du projet

- [FEATURES.md](FEATURES.md) : idées déjà réalisées
- [IMPROVEMENTS.md](IMPROVEMENTS.md) : idées à venir

## Licence

Distribué sous [licence MIT](LICENSE).
