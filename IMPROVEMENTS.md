# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative. Les idées déjà réalisées sont dans [FEATURES.md](FEATURES.md) ; les numéros ne changent jamais.

## Jeu à plusieurs

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## Course et circuits

- [ ] **67. Circuits à partager** (effort faible) : exporter et importer un circuit dessiné, comme les fantômes. Sans lui, un ami ne peut pas courir contre un fantôme établi dessus.
- [ ] **71. Météo changeante** (effort moyen) : la pluie arrive en pleine course, avec des pneus pluie à monter aux stands.
- [ ] **72. Circuit en huit** (effort moyen) : un croisement à niveau, où l'on risque le choc à chaque tour. Il faudrait assouplir le contrôle des portions trop proches.
- [ ] **73. Mode « Poursuite »** (effort moyen) : semer la police sur un circuit, avec barrages et renforts. Les IA savent déjà chasser.
- [ ] **74. Mode « Convoi »** (effort moyen) : escorter un Cargo fragile jusqu'à l'arrivée, l'inverse du mode Contrat.
- [ ] **75. Piste piégée** (effort faible) : les débris et l'huile restent en piste jusqu'à la fin de la course.

## Arènes

- [ ] **70. Éditeur d'arènes** (effort élevé) : placer piliers, tremplins et pièges à la souris, sur le modèle de l'éditeur de circuits.

## Championnat et progression

- [ ] **68. Arènes au championnat** (effort moyen) : des manches de Démolition totale ou de Bagnole-ball, avec un calendrier qui change à chaque saison.
- [ ] **69. Contrats de sponsors** (effort faible) : un objectif facultatif par manche contre une prime, comme détruire un pilote désigné ou finir sans pénalité.
- [ ] **76. Série du défi du jour** (effort faible) : jours consécutifs, historique et résultat à copier pour ses amis.
- [ ] **77. Récompenses à débloquer** (effort faible) : jantes, bandes et couleurs gagnées avec les succès.
- [ ] **78. Pilotes qui évoluent** (effort moyen) : selon les rivalités, un pilote devient un ennemi juré ou un allié, et change de voiture entre les saisons.

## Confort et diffusion

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. Les exports Linux et web sont prêts (`tools/`) ; restent Windows et la publication.
- [ ] **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.
- [ ] **65. Accessibilité** (effort faible) : palettes pour daltoniens, taille du texte, conduite assistée et réglage des secousses de caméra.
- [ ] **66. Vibrations et sensations** (effort faible) : retour de force de la manette et légère secousse de caméra dans les chocs.
- [ ] **79. Traduction anglaise** (effort moyen) : les textes sont écrits en français dans le code ; il faut d'abord les en extraire.
- [ ] **80. Qualité automatique** (effort moyen) : baisser les effets quand le nombre d'images par seconde chute, surtout sur le web.

## Ordre conseillé

1. Tests automatiques (n° 35) : avec quinze modes de jeu, ils éviteraient les mauvaises surprises dans tout ce qui suit.
2. Manette (n° 14), rapide à vérifier avec du matériel, puis vibrations (n° 66).
3. Circuits à partager (n° 67) : peu d'effort pour un vrai manque.
4. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
5. Accessibilité (n° 65), pour que ces autres puissent tous jouer.
6. Arènes au championnat (n° 68), pour varier la progression.
7. Météo changeante (n° 71), qui donnerait tout leur intérêt aux stands.
8. Écran partagé (n° 12) : les modes Chat, Équipes et Bagnole-ball n'attendent que lui.
