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
- [x] **21. Caméra d'épave** (effort faible) : bref ralenti et plan large quand une voiture est détruite.
- [x] **22. Roues arrachées et incendie** (effort moyen) : une roue perdue changerait vraiment la conduite, puisque chaque roue a sa propre physique.

## Nouvelles idées : conduite

- [ ] **23. Pluie** (effort moyen) : adhérence réduite, flaques, gerbes d'eau. Les revêtements sont déjà des ressources réglables.
- [ ] **24. Relief** (effort élevé) : côtes, bosses et virages relevés. Il faudrait revoir la génération du circuit et le profil de vitesse des IA, qui supposent un sol plat.
- [x] **25. Usure des pneus et stands** (effort élevé) : pour des courses longues avec un peu de stratégie.
- [ ] **26. Boîte manuelle** (effort faible) : passage des rapports au clavier ou à la manette.
- [x] **27. Réglages de la voiture** (effort moyen) : appui, freinage, rapports et motricité, modifiables avant la course.

## Nouvelles idées : contenu et confort

- [ ] **28. Championnat** (effort moyen) : plusieurs courses à la suite, points cumulés et progression sauvegardée.
- [ ] **29. Course de nuit** (effort moyen) : vrais phares et feux de freinage qui s'allument.
- [x] **30. Écran d'options** (effort moyen) : volumes, qualité graphique et touches modifiables, conservés entre les parties.
- [x] **31. Vues de caméra** (effort faible) : capot, habitacle et regard vers l'arrière.
- [x] **32. Ralenti de fin de course** (effort moyen) : revoir les meilleurs moments. L'enregistrement du fantôme peut servir de base.
- [x] **33. Décor** (effort moyen) : tribunes, arbres, panneaux et bâtiments, toujours en formes simples.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. L'export Linux est prêt (`tools/export_linux.sh`) ; restent Windows et la publication.
- [ ] **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.

## Nouvelles idées : destruction

- [ ] **36. Tôle vraiment froissée** (effort élevé) : déformer les maillages au point d'impact, au lieu de déplacer des pièces entières.
- [ ] **37. Mode « Démolition totale »** (effort moyen) : en arène, chacun pour soi. La dernière voiture qui roule gagne. Les IA savent déjà fuir et chasser ; il faut leur apprendre à choisir.
- [ ] **38. Décor destructible** (effort moyen) : piles de pneus, barrières et panneaux qui volent en éclats.
- [ ] **39. Équipement de la Tumbler** (effort moyen) : turbo de la turbine et saut, à utiliser avec parcimonie.
- [ ] **40. Mode « Contrat »** (effort moyen) : une cible désignée, protégée par des gardes du corps, à détruire avant la fin du temps.

## Nouvelles idées : course

- [ ] **41. Stratégie de pneus** (effort moyen, prolonge la n° 25) : gommes tendres ou dures au choix à l'arrêt, et réparation facultative pour repartir plus vite.
- [ ] **42. Drapeaux et pénalités** (effort moyen) : drapeau jaune après un accident, pénalité si l'on coupe un virage ou si l'on roule trop vite aux stands.
- [ ] **43. Contre-la-montre avec médailles** (effort faible) : bronze, argent et or sur chaque circuit, avec un fantôme à battre pour chaque médaille.
- [ ] **44. École de conduite** (effort moyen) : courtes épreuves de freinage, trajectoire et dérapage, qui expliquent aussi l'ABS et les réglages.
- [ ] **45. Score de dérapage** (effort faible) : l'angle et la glisse sont déjà mesurés ; il reste à les récompenser.

## Nouvelles idées : monde et présentation

- [ ] **46. Ciel et heure du jour** (effort faible) : matin, midi, coucher de soleil ou brume, au choix dans le menu. Prépare la course de nuit (n° 29).
- [ ] **47. Atelier de personnalisation** (effort moyen) : bandes, numéro, jantes et couleur libre, enregistrés par voiture.
- [ ] **48. Générateur de circuits** (effort moyen) : un tracé aléatoire à partir d'un numéro à partager. Les contrôles de tracé de l'éditeur serviraient de filtre.
- [ ] **49. Mode photo** (effort faible) : caméra libre pendant la pause ou un ralenti, et capture enregistrée.
- [ ] **50. Ambiance sonore** (effort moyen) : public qui réagit aux chocs, speaker en texte et musique synthétisée.
- [ ] **51. Statistiques et succès** (effort faible) : épaves, kilomètres, roues perdues et défis à accomplir.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel.
2. Démolition totale (n° 37) : tout est déjà là, arènes, dégâts et ralentis.
3. Bonus à ramasser (n° 19) : une réparation à aller chercher donnerait un vrai dilemme en Vagues et en Proie.
4. Championnat (n° 28), pour donner un but aux réglages, aux pneus et aux stands.
5. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
