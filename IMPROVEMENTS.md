# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative.

## À faire en premier

- [x] **1. Son** (effort moyen) : moteur lié au régime, crissement des pneus, chocs. Peut être synthétisé dans Godot, donc sans asset externe.
- [x] **2. Traces de pneus et fumée** (effort faible) : rendre la glisse visible. `CarWheel` connaît déjà le glissement de chaque roue.
- [x] **3. Voiture fantôme et records sauvegardés** (effort moyen) : rejouer contre son meilleur tour.

## Donner son identité au jeu

- [x] **4. Destruction** (effort élevé) : d'abord des dégâts qui dégradent la direction ou le moteur, puis des pièces qui se détachent. La carrosserie en boîtes s'y prête bien.
- [x] **5. Mode « Deathruction »** (effort moyen, après la n° 4) : points pour les chocs infligés, ou élimination du dernier à chaque tour.
- [x] **15. Arène** (effort moyen) : détruire des voitures qui fuient, sans circuit ni tours.

## Enrichir le contenu

- [x] **6. Menu principal** (effort moyen) : choix du circuit, du nombre de tours et de la difficulté.
- [x] **7. Autres circuits** (effort faible) : copier `scenes/track.tscn` et modifier la courbe `Centerline`.
- [x] **8. Plusieurs voitures** (effort moyen) : légère, puissante, à traction avant. Aujourd'hui, toutes partagent `resources/default_car.tres` et la propulsion arrière est fixée dans le code.

## Approfondir la conduite

- [x] **9. Vraie rotation des roues** (effort élevé) : patinage visible et compte-tours qui s'emballe. `VehicleBody3D` ne le permet pas : il faut un modèle de pneu maison et refaire les réglages de conduite.
- [x] **10. Aspiration** (effort faible) : moins de traînée derrière une voiture. Aiderait aussi les IA de rythme proche à se doubler.
- [x] **11. IA moins parfaites** (effort moyen) : petites erreurs sous pression et difficulté réglable.

## Plus tard

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## À vérifier

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.

## Nouvelles idées : arène et destruction

- [x] **16. Records en arène** (effort faible) : meilleur temps de nettoyage selon la voiture et le nombre d'adversaires.
- [x] **17. Mode « Proie »** (effort faible) : les rôles s'inversent, toutes les voitures vous chassent et il faut survivre. `EvaderController` et `Hunter` offrent déjà les deux comportements.
- [x] **18. Vagues** (effort moyen) : des adversaires de plus en plus nombreux et solides, sans réparation entre les vagues.
- [ ] **19. Bonus à ramasser** (effort moyen) : réparation, turbo, blindage ou onde de choc, posés dans l'arène.
- [x] **20. Autres arènes** (effort faible) : grande, étroite, en étoile. Avec un choix dans le menu, comme pour les circuits.
- [ ] **21. Caméra d'épave** (effort faible) : bref ralenti et plan large quand une voiture est détruite.
- [ ] **22. Roues arrachées et incendie** (effort moyen) : une roue perdue changerait vraiment la conduite, puisque chaque roue a sa propre physique.

## Nouvelles idées : conduite

- [ ] **23. Pluie** (effort moyen) : adhérence réduite, flaques, gerbes d'eau. Les revêtements sont déjà des ressources réglables.
- [ ] **24. Relief** (effort élevé) : côtes, bosses et virages relevés. Il faudrait revoir la génération du circuit et le profil de vitesse des IA, qui supposent un sol plat.
- [ ] **25. Usure des pneus et stands** (effort élevé) : pour des courses longues avec un peu de stratégie.
- [ ] **26. Boîte manuelle** (effort faible) : passage des rapports au clavier ou à la manette.
- [ ] **27. Réglages de la voiture** (effort moyen) : appui, freinage, rapports et motricité, modifiables avant la course.

## Nouvelles idées : contenu et confort

- [ ] **28. Championnat** (effort moyen) : plusieurs courses à la suite, points cumulés et progression sauvegardée.
- [ ] **29. Course de nuit** (effort moyen) : vrais phares et feux de freinage qui s'allument.
- [ ] **30. Écran d'options** (effort moyen) : volumes, qualité graphique et touches modifiables, conservés entre les parties.
- [ ] **31. Vues de caméra** (effort faible) : capot, habitacle et regard vers l'arrière.
- [ ] **32. Ralenti de fin de course** (effort moyen) : revoir les meilleurs moments. L'enregistrement du fantôme peut servir de base.
- [ ] **33. Décor** (effort moyen) : tribunes, arbres, panneaux et bâtiments, toujours en formes simples.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. L'export Linux est prêt (`tools/export_linux.sh`) ; restent Windows et la publication.
- [ ] **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel.
2. Bonus à ramasser (n° 19) : une réparation à aller chercher donnerait un vrai dilemme en Vagues et en Proie.
3. Vues de caméra et caméra d'épave (n° 31 et 21), pour mieux profiter des dégâts.
4. Écran d'options puis version téléchargeable (n° 30 et 34), avant de faire essayer le jeu à d'autres.
