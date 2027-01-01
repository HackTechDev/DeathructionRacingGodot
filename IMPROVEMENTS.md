# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative. Les idées déjà réalisées sont dans [FEATURES.md](FEATURES.md) ; les numéros ne changent jamais.

## Jeu à plusieurs

- [ ] **12. Deux joueurs en écran partagé** (effort élevé) : les commandes sont déjà séparées de la voiture (`CarController`), mais tout le reste suppose un seul joueur.
  - **À faire :** deux caméras, deux affichages, le choix de la voiture de chacun, et un écran où chaque joueur appuie sur une touche pour choisir son clavier ou sa manette.
  - **Commandes sans rien ajouter :** deux manettes, une manette et un clavier, ou des touches différentes pour chacun, même sur deux claviers. Godot réunit en effet tous les claviers en un seul.
  - **Deux claviers avec les mêmes touches, sous Linux :** le jeu lance `xinput test-xi2 --root` et lit sa sortie, qui donne le numéro du clavier de chaque touche. Aucun droit particulier, mais il faut `xinput` et une session X11. Sous Wayland, il faudrait lire `/dev/input/event*`, donc ajouter le compte au groupe `input`, ce qui laisse tous ses programmes lire les touches. À essayer avec deux claviers branchés.
  - **Ailleurs :** une extension native sous Windows (Raw Input) ; impossible dans la version web.
  - **Risque :** la scène est dessinée deux fois. Mesurer tôt le nombre d'images par seconde sur une carte graphique intégrée, et prévoir de baisser les effets (n° 80).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## Confort et diffusion

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. Les exports Linux, Windows et web sont prêts (`tools/`) ; restent un essai sous Windows et la publication.
- [ ] **65. Accessibilité** (effort faible) : palettes pour daltoniens, taille du texte et conduite assistée. Les secousses de caméra se règlent déjà (n° 109).
- [ ] **66. Vibrations et sensations** (effort faible) : retour de force de la manette. La secousse de caméra dans les chocs est faite (n° 109).
- [ ] **79. Traduction anglaise** (effort moyen) : les textes sont écrits en français dans le code ; il faut d'abord les en extraire.
- [ ] **80. Qualité automatique** (effort moyen) : baisser les effets quand le nombre d'images par seconde chute, surtout sur le web.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel, puis vibrations (n° 66).
2. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
3. Accessibilité (n° 65), pour que ces autres puissent tous jouer.
4. Écran partagé (n° 12) : les modes Chat, Équipes et Bagnole-ball n'attendent que lui.
