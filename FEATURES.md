# Fonctionnalités réalisées

Idées venues de [IMPROVEMENTS.md](IMPROVEMENTS.md) et déjà dans le jeu. Chacune garde son numéro et sa description d'origine.

## Course et circuits

- **5. Mode « Deathruction »** (effort moyen, après la n° 4) : points pour les chocs infligés, ou élimination du dernier à chaque tour.
- **7. Autres circuits** (effort faible) : copier `scenes/track.tscn` et modifier la courbe `Centerline`.
- **48. Générateur de circuits** (effort moyen) : un tracé aléatoire à partir d'un numéro à partager. Les contrôles de tracé de l'éditeur serviraient de filtre.
- **25. Usure des pneus et stands** (effort élevé) : pour des courses longues avec un peu de stratégie.
- **3. Voiture fantôme et records sauvegardés** (effort moyen) : rejouer contre son meilleur tour.

## Arènes

- **15. Arène** (effort moyen) : détruire des voitures qui fuient, sans circuit ni tours.
- **16. Records en arène** (effort faible) : meilleur temps de nettoyage selon la voiture et le nombre d'adversaires.
- **17. Mode « Proie »** (effort faible) : les rôles s'inversent, toutes les voitures vous chassent et il faut survivre. `EvaderController` et `Hunter` offrent déjà les deux comportements.
- **18. Vagues** (effort moyen) : des adversaires de plus en plus nombreux et solides, sans réparation entre les vagues.
- **20. Autres arènes** (effort faible) : grande, étroite, en étoile. Avec un choix dans le menu, comme pour les circuits.
- **37. Mode « Démolition totale »** (effort moyen) : en arène, chacun pour soi. La dernière voiture qui roule gagne. Les IA savent déjà fuir et chasser ; il faut leur apprendre à choisir.

## Destruction

- **4. Destruction** (effort élevé) : d'abord des dégâts qui dégradent la direction ou le moteur, puis des pièces qui se détachent. La carrosserie en boîtes s'y prête bien.
- **22. Roues arrachées et incendie** (effort moyen) : une roue perdue changerait vraiment la conduite, puisque chaque roue a sa propre physique.
- **36. Tôle vraiment froissée** (effort élevé) : déformer les maillages au point d'impact, au lieu de déplacer des pièces entières.
- **38. Décor destructible** (effort moyen) : piles de pneus, barrières et panneaux qui volent en éclats.

## Voitures et conduite

- **8. Plusieurs voitures** (effort moyen) : légère, puissante, à traction avant.
- **9. Vraie rotation des roues** (effort élevé) : patinage visible et compte-tours qui s'emballe. `VehicleBody3D` ne le permet pas : il faut un modèle de pneu maison et refaire les réglages de conduite.
- **10. Aspiration** (effort faible) : moins de traînée derrière une voiture. Aiderait aussi les IA de rythme proche à se doubler.
- **27. Réglages de la voiture** (effort moyen) : appui, freinage, rapports et motricité, modifiables avant la course.
- **39. Équipement de la Tumbler** (effort moyen) : turbo de la turbine, saut et mitrailleuse, à utiliser avec parcimonie. Son blindage s'arrache par plaques.
- **47. Atelier de personnalisation** (effort moyen) : bandes, numéro, jantes et couleur libre, enregistrés par voiture.

## Pilotes IA

- **11. IA moins parfaites** (effort moyen) : petites erreurs sous pression et difficulté réglable.

## Image et caméra

- **2. Traces de pneus et fumée** (effort faible) : rendre la glisse visible. `CarWheel` connaît déjà le glissement de chaque roue.
- **21. Caméra d'épave** (effort faible) : bref ralenti et plan large quand une voiture est détruite.
- **31. Vues de caméra** (effort faible) : capot, habitacle et regard vers l'arrière.
- **32. Ralenti de fin de course** (effort moyen) : revoir les meilleurs moments. L'enregistrement du fantôme peut servir de base.
- **33. Décor** (effort moyen) : tribunes, arbres, panneaux et bâtiments, toujours en formes simples.
- **46. Ciel et heure du jour** (effort faible) : matin, midi, coucher de soleil ou brume, au choix dans le menu.
- **49. Mode photo** (effort faible) : caméra libre pendant la pause ou un ralenti, et capture enregistrée.

## Son

- **1. Son** (effort moyen) : moteur lié au régime, crissement des pneus, chocs. Peut être synthétisé dans Godot, donc sans asset externe.
- **50. Ambiance sonore** (effort moyen) : public qui réagit aux chocs, speaker en texte et musique synthétisée.

## Menus et progression

- **6. Menu principal** (effort moyen) : choix du circuit, du nombre de tours et de la difficulté.
- **30. Écran d'options** (effort moyen) : volumes, qualité graphique et touches modifiables, conservés entre les parties.
- **51. Statistiques et succès** (effort faible) : épaves, kilomètres, roues perdues et défis à accomplir.
