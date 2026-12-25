# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative. Les idées déjà réalisées sont dans [FEATURES.md](FEATURES.md) ; les numéros ne changent jamais.

## Jeu à plusieurs

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## Rallye

- [ ] **81. Spéciale contre la montre** (effort moyen) : départs décalés, un seul passage, et des dégâts gardés d'une spéciale à l'autre.
- [ ] **82. Copilote** (effort faible) : il annonce les virages à l'écran, comme « épingle gauche, 80 m ». `TrackLine` connaît déjà les courbures.
- [ ] **83. Neige et verglas** (effort faible) : un circuit d'hiver. Il suffit d'un revêtement de plus pour `Track.road_surface`.
- [ ] **84. Pneus terre** (effort faible) : un choix de plus aux stands, bon sur la terre et mauvais sur le bitume.
- [ ] **85. Revêtement dans l'éditeur** (effort faible) : terre, bitume ou neige pour les circuits dessinés, y compris ceux qu'on partage.

## Combat

- [ ] **86. Une arme propre à chaque voiture** (effort moyen) : pare-buffle renforcé pour le Colosse, treuil pour le Bison, clous pour l'Intercepteur…
- [ ] **87. Bélier à l'atelier** (effort faible) : le monter sur les autres voitures, en moins puissant.
- [ ] **88. Bélier pour toutes les Tumbler de l'IA** (effort faible) : aujourd'hui, seule celle du mode Boss s'en sert.
- [ ] **89. Bonus d'écrasement** (effort faible) : des points pour une voiture projetée contre un mur, avec un ralenti dédié.

## Nouveaux modes

- [ ] **90. Roi de la colline** (effort moyen) : tenir une zone de l'arène le plus longtemps possible.
- [ ] **91. Convoi blindé** (effort moyen) : arrêter un Colosse escorté avant son arrivée, à l'inverse du mode Convoi (n° 74).
- [ ] **92. Course de côte** (effort moyen) : du bas au sommet, seul en piste. Demande des circuits qui ne forment pas une boucle.

## Sensations

- [ ] **93. Poussière et boue** (effort faible) : un nuage derrière les roues sur la terre, et une carrosserie qui se salit.
- [ ] **94. Sensibilité de la direction** (effort faible) : un curseur dans les options, car la vivacité est une affaire de goût.

## Championnat et progression

- [ ] **68. Arènes au championnat** (effort moyen) : des manches de Démolition totale ou de Bagnole-ball, avec un calendrier qui change à chaque saison.
- [ ] **69. Contrats de sponsors** (effort faible) : un objectif facultatif par manche contre une prime, comme détruire un pilote désigné ou finir sans pénalité.
- [ ] **78. Pilotes qui évoluent** (effort moyen) : selon les rivalités, un pilote devient un ennemi juré ou un allié, et change de voiture entre les saisons.

## Confort et diffusion

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. Les exports Linux, Windows et web sont prêts (`tools/`) ; restent un essai sous Windows et la publication.
- [ ] **65. Accessibilité** (effort faible) : palettes pour daltoniens, taille du texte, conduite assistée et réglage des secousses de caméra.
- [ ] **66. Vibrations et sensations** (effort faible) : retour de force de la manette et légère secousse de caméra dans les chocs.
- [ ] **79. Traduction anglaise** (effort moyen) : les textes sont écrits en français dans le code ; il faut d'abord les en extraire.
- [ ] **80. Qualité automatique** (effort moyen) : baisser les effets quand le nombre d'images par seconde chute, surtout sur le web.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel, puis vibrations (n° 66).
2. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
3. Accessibilité (n° 65), pour que ces autres puissent tous jouer.
4. Arènes au championnat (n° 68), pour varier la progression.
5. Contrats de sponsors (n° 69) : peu d'effort, et les modes existants fournissent déjà les objectifs.
6. Poussière (n° 93), copilote (n° 82) et sensibilité de la direction (n° 94) : peu d'effort, et le rallye y gagne tout de suite.
7. Bélier pour toutes les Tumbler de l'IA (n° 88), pour en être la cible ailleurs qu'en mode Boss.
8. Spéciale contre la montre (n° 81), une fois le rallye plus vivant.
9. Écran partagé (n° 12) : les modes Chat, Équipes et Bagnole-ball n'attendent que lui.
