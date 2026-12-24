# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative. Les idées déjà réalisées sont dans [FEATURES.md](FEATURES.md) ; les numéros ne changent jamais.

## Jeu à plusieurs

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## Confort et diffusion

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. Les exports Linux et web sont prêts (`tools/`) ; restent Windows et la publication.
- [ ] **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.
- [ ] **65. Accessibilité** (effort faible) : palettes pour daltoniens, taille du texte, conduite assistée et réglage des secousses de caméra.
- [ ] **66. Vibrations et sensations** (effort faible) : retour de force de la manette et légère secousse de caméra dans les chocs.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel, puis vibrations (n° 66).
2. Tests automatiques (n° 35) : avec quinze modes de jeu, ils éviteraient les mauvaises surprises.
3. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
4. Accessibilité (n° 65), pour que ces autres puissent tous jouer.
5. Écran partagé (n° 12) : les modes Chat, Équipes et Bagnole-ball n'attendent que lui.
