# Idées d'amélioration

Pistes pour la suite du prototype, sans engagement. L'effort est une estimation relative. Les idées déjà réalisées sont dans [FEATURES.md](FEATURES.md) ; les numéros ne changent jamais.

## Jeu à plusieurs

- [ ] **12. Écran partagé** (effort moyen) : les commandes sont déjà séparées de la voiture (`CarController`).
- [ ] **13. Jeu en ligne** (effort très élevé) : synchroniser la physique entre joueurs.

## Arène et destruction

- [ ] **19. Bonus à ramasser** (effort moyen) : réparation, turbo, blindage ou onde de choc, posés dans l'arène.
- [ ] **40. Mode « Contrat »** (effort moyen) : une cible désignée, protégée par des gardes du corps, à détruire avant la fin du temps.
- [ ] **52. Obstacles mobiles en arène** (effort moyen) : presse, boule de démolition ou scie qui balaient la piste, à éviter ou à utiliser contre les autres.
- [ ] **53. Sol piégé** (effort faible) : flaques d'huile, glace et bandes de turbo. Les revêtements sont déjà des ressources réglables.
- [ ] **54. Tremplins et boucles de cascade** (effort moyen) : rampes à placer dans l'éditeur, avec un score de saut. L'arène est le bon terrain d'essai avant un vrai relief (n° 24).
- [ ] **55. Mode « Bagnole-ball »** (effort moyen) : deux équipes, un ballon géant et des buts. La physique et les arènes existent déjà.
- [ ] **56. Mode « Chat »** (effort faible) : la voiture touchée devient le chat ; le perdant est celui qui l'a été le plus longtemps. Les IA savent déjà chasser et fuir.
- [ ] **57. Équipes** (effort moyen) : deux camps en Démolition totale, avec des IA qui protègent leurs partenaires.
- [ ] **58. Boss** (effort moyen) : une Tumbler pilotée par l'IA, avec turbo et mitrailleuse, face à vous ou à toutes les autres voitures.
- [ ] **59. Armes pour toutes les voitures** (effort moyen) : flaque d'huile, mines ou harpon, à monter à l'atelier. Le groupe « Équipement » d'une voiture s'y prête.

## Conduite

- [ ] **23. Pluie** (effort moyen) : adhérence réduite, flaques, gerbes d'eau. Les revêtements sont déjà des ressources réglables.
- [ ] **24. Relief** (effort élevé) : côtes, bosses et virages relevés. Il faudrait revoir la génération du circuit et le profil de vitesse des IA, qui supposent un sol plat.
- [ ] **26. Boîte manuelle** (effort faible) : passage des rapports au clavier ou à la manette.
- [ ] **45. Score de dérapage** (effort faible) : l'angle et la glisse sont déjà mesurés ; il reste à les récompenser.

## Course et progression

- [ ] **28. Championnat** (effort moyen) : plusieurs courses à la suite, points cumulés et progression sauvegardée.
- [ ] **41. Stratégie de pneus** (effort moyen) : gommes tendres ou dures au choix à l'arrêt, et réparation facultative pour repartir plus vite.
- [ ] **42. Drapeaux et pénalités** (effort moyen) : drapeau jaune après un accident, pénalité si l'on coupe un virage ou si l'on roule trop vite aux stands.
- [ ] **43. Contre-la-montre avec médailles** (effort faible) : bronze, argent et or sur chaque circuit, avec un fantôme à battre pour chaque médaille.
- [ ] **44. École de conduite** (effort moyen) : courtes épreuves de freinage, trajectoire et dérapage, qui expliquent aussi l'ABS et les réglages.
- [ ] **60. Radio de rivalités** (effort faible) : un pilote percuté s'en souvient, vous vise à la course suivante et le speaker le raconte.
- [ ] **61. Garage et argent** (effort élevé) : les courses rapportent de quoi réparer, améliorer et acheter des voitures. Donnerait un but au championnat (n° 28).
- [ ] **62. Défi du jour** (effort faible) : circuit aléatoire, voiture et ciel tirés de la date, avec un record à battre. Le générateur de circuits fait déjà l'essentiel.
- [ ] **63. Fantômes à partager** (effort faible) : exporter son record dans un fichier et courir contre celui d'un ami.

## Monde et présentation

- [ ] **29. Course de nuit** (effort moyen) : vrais phares et feux de freinage qui s'allument.
- [ ] **64. Éditeur de circuits en jeu** (effort élevé) : déplacer les points d'un tracé à la souris, avec les contrôles de l'éditeur Godot.

## Confort et diffusion

- [ ] **14. Manette** : conduite et menus n'ont pas encore été testés avec du matériel réel.
- [ ] **34. Version téléchargeable** (effort faible) : exécutables Linux et Windows, publiés sur GitHub. L'export Linux est prêt (`tools/export_linux.sh`) ; restent Windows et la publication.
- [ ] **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.
- [ ] **65. Accessibilité** (effort faible) : palettes pour daltoniens, taille du texte, conduite assistée et réglage des secousses de caméra.
- [ ] **66. Vibrations et sensations** (effort faible) : retour de force de la manette et légère secousse de caméra dans les chocs.

## Ordre conseillé

1. Manette (n° 14), rapide à vérifier avec du matériel.
2. Boss (n° 58) : la Tumbler est prête, il reste à apprendre aux IA à se servir de son équipement.
3. Bonus à ramasser (n° 19) et sol piégé (n° 53), pour renouveler les arènes.
4. Défi du jour (n° 62) : peu d'effort, et une raison de revenir.
5. Championnat (n° 28), pour donner un but aux réglages, aux pneus et aux stands.
6. Version téléchargeable (n° 34), avant de faire essayer le jeu à d'autres.
