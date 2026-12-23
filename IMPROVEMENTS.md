# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative.

## À faire en premier

- [x] **1. Son** (effort moyen) : moteur lié au régime, crissement des pneus, chocs. Peut être synthétisé dans Godot, donc sans asset externe.
- [x] **2. Traces de pneus et fumée** (effort faible) : rendre la glisse visible. `CarWheel` connaît déjà le glissement de chaque roue.
- [ ] **3. Voiture fantôme et records sauvegardés** (effort moyen) : rejouer contre son meilleur tour.

## Donner son identité au jeu

- [x] **4. Destruction** (effort élevé) : d'abord des dégâts qui dégradent la direction ou le moteur, puis des pièces qui se détachent. La carrosserie en boîtes s'y prête bien.
- [x] **5. Mode « Deathruction »** (effort moyen, après la n° 4) : points pour les chocs infligés, ou élimination du dernier à chaque tour.

## Enrichir le contenu

- [x] **6. Menu principal** (effort moyen) : choix du circuit, du nombre de tours et de la difficulté.
- [x] **7. Autres circuits** (effort faible) : copier `scenes/track.tscn` et modifier la courbe `Centerline`.
- [x] **8. Plusieurs voitures** (effort moyen) : légère, puissante, à traction avant. Aujourd'hui, toutes partagent `resources/default_car.tres` et la propulsion arrière est fixée dans le code.

## Approfondir la conduite

- [x] **9. Vraie rotation des roues** (effort élevé) : patinage visible et compte-tours qui s'emballe. `VehicleBody3D` ne le permet pas : il faut un modèle de pneu maison et refaire les réglages de conduite.
- [x] **10. Aspiration** (effort faible) : moins de traînée derrière une voiture. Aiderait aussi les IA de rythme proche à se doubler.
- [ ] **11. IA moins parfaites** (effort moyen) : petites erreurs sous pression et difficulté réglable.

## Plus tard

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## À vérifier

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel.
2. Voiture fantôme et records (n° 3), pour donner envie de rejouer.
3. IA moins parfaites (n° 11) : la difficulté est déjà réglable, restent les erreurs sous pression.
