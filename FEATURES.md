# Fonctionnalités réalisées

Idées venues de [IMPROVEMENTS.md](IMPROVEMENTS.md) et déjà dans le jeu. Chacune garde son numéro et sa description d'origine.

## Course et circuits

- **5. Mode « Deathruction »** (effort moyen, après la n° 4) : points pour les chocs infligés, ou élimination du dernier à chaque tour.
- **7. Autres circuits** (effort faible) : copier `scenes/track.tscn` et modifier la courbe `Centerline`.
- **48. Générateur de circuits** (effort moyen) : un tracé aléatoire à partir d'un numéro à partager. Les contrôles de tracé de l'éditeur serviraient de filtre.
- **25. Usure des pneus et stands** (effort élevé) : pour des courses longues avec un peu de stratégie.
- **3. Voiture fantôme et records sauvegardés** (effort moyen) : rejouer contre son meilleur tour.
- **24. Relief** (effort élevé) : côtes, bosses et virages relevés. Il faudrait revoir la génération du circuit et le profil de vitesse des IA, qui supposent un sol plat.
- **41. Stratégie de pneus** (effort moyen) : gommes tendres ou dures au choix à l'arrêt, et réparation facultative pour repartir plus vite.
- **42. Drapeaux et pénalités** (effort moyen) : drapeau jaune après un accident, pénalité si l'on coupe un virage ou si l'on roule trop vite aux stands.
- **43. Contre-la-montre avec médailles** (effort faible) : bronze, argent et or sur chaque circuit, avec un fantôme à battre pour chaque médaille.
- **62. Défi du jour** (effort faible) : circuit aléatoire, voiture et ciel tirés de la date, avec un record à battre. Le générateur de circuits fait déjà l'essentiel.
- **63. Fantômes à partager** (effort faible) : exporter son record dans un fichier et courir contre celui d'un ami.
- **64. Éditeur de circuits en jeu** (effort élevé) : déplacer les points d'un tracé à la souris, avec les contrôles de l'éditeur Godot.
- **67. Circuits à partager** (effort faible) : exporter et importer un circuit dessiné, comme les fantômes. Sans lui, un ami ne peut pas courir contre un fantôme établi dessus.
- **71. Météo changeante** (effort moyen) : la pluie arrive en pleine course, avec des pneus pluie à monter aux stands.
- **72. Circuit en huit** (effort moyen) : un croisement à niveau, où l'on risque le choc à chaque tour. Il faudrait assouplir le contrôle des portions trop proches.
- **73. Mode « Poursuite »** (effort moyen) : semer la police sur un circuit, avec barrages et renforts. Les IA savent déjà chasser.
- **74. Mode « Convoi »** (effort moyen) : escorter un Cargo fragile jusqu'à l'arrivée, l'inverse du mode Contrat.
- **75. Piste piégée** (effort faible) : les débris et l'huile restent en piste jusqu'à la fin de la course.
- **81. Spéciale contre la montre** (effort moyen) : départs décalés, un seul passage, et des dégâts gardés d'une spéciale à l'autre.
- **82. Copilote** (effort faible) : il annonce les virages à l'écran, comme « épingle gauche, 80 m ». `TrackLine` connaît déjà les courbures.
- **83. Neige et verglas** (effort faible) : un circuit d'hiver. Il suffit d'un revêtement de plus pour `Track.road_surface`.
- **84. Pneus terre** (effort faible) : un choix de plus aux stands, bon sur la terre et mauvais sur le bitume.
- **85. Revêtement dans l'éditeur** (effort faible) : terre, bitume ou neige pour les circuits dessinés, y compris ceux qu'on partage.
- **91. Convoi blindé** (effort moyen) : arrêter un Colosse escorté avant son arrivée, à l'inverse du mode Convoi (n° 74).
- **92. Course de côte** (effort moyen) : du bas au sommet, seul en piste. Demande des circuits qui ne forment pas une boucle.

## Arènes

- **15. Arène** (effort moyen) : détruire des voitures qui fuient, sans circuit ni tours.
- **16. Records en arène** (effort faible) : meilleur temps de nettoyage selon la voiture et le nombre d'adversaires.
- **17. Mode « Proie »** (effort faible) : les rôles s'inversent, toutes les voitures vous chassent et il faut survivre. `EvaderController` et `Hunter` offrent déjà les deux comportements.
- **18. Vagues** (effort moyen) : des adversaires de plus en plus nombreux et solides, sans réparation entre les vagues.
- **20. Autres arènes** (effort faible) : grande, étroite, en étoile. Avec un choix dans le menu, comme pour les circuits.
- **37. Mode « Démolition totale »** (effort moyen) : en arène, chacun pour soi. La dernière voiture qui roule gagne. Les IA savent déjà fuir et chasser ; il faut leur apprendre à choisir.
- **19. Bonus à ramasser** (effort moyen) : réparation, turbo, blindage ou onde de choc, posés dans l'arène.
- **40. Mode « Contrat »** (effort moyen) : une cible désignée, protégée par des gardes du corps, à détruire avant la fin du temps.
- **52. Obstacles mobiles en arène** (effort moyen) : presse, boule de démolition ou scie qui balaient la piste, à éviter ou à utiliser contre les autres.
- **53. Sol piégé** (effort faible) : flaques d'huile, glace et bandes de turbo. Les revêtements sont déjà des ressources réglables.
- **54. Tremplins et boucles de cascade** (effort moyen) : rampes à placer dans l'éditeur, avec un score de saut. L'arène est le bon terrain d'essai avant un vrai relief (n° 24).
- **55. Mode « Bagnole-ball »** (effort moyen) : deux équipes, un ballon géant et des buts. La physique et les arènes existent déjà.
- **56. Mode « Chat »** (effort faible) : la voiture touchée devient le chat ; le perdant est celui qui l'a été le plus longtemps. Les IA savent déjà chasser et fuir.
- **57. Équipes** (effort moyen) : deux camps en Démolition totale, avec des IA qui protègent leurs partenaires.
- **58. Boss** (effort moyen) : une Tumbler pilotée par l'IA, avec turbo et mitrailleuse, face à vous ou à toutes les autres voitures.
- **70. Éditeur d'arènes** (effort élevé) : placer piliers, tremplins et pièges à la souris, sur le modèle de l'éditeur de circuits.
- **90. Roi de la colline** (effort moyen) : tenir une zone de l'arène le plus longtemps possible.

## Destruction

- **4. Destruction** (effort élevé) : d'abord des dégâts qui dégradent la direction ou le moteur, puis des pièces qui se détachent. La carrosserie en boîtes s'y prête bien.
- **22. Roues arrachées et incendie** (effort moyen) : une roue perdue changerait vraiment la conduite, puisque chaque roue a sa propre physique.
- **36. Tôle vraiment froissée** (effort élevé) : déformer les maillages au point d'impact, au lieu de déplacer des pièces entières.
- **38. Décor destructible** (effort moyen) : piles de pneus, barrières et panneaux qui volent en éclats.
- **59. Armes pour toutes les voitures** (effort moyen) : flaque d'huile, mines ou harpon, à monter à l'atelier. Le groupe « Équipement » d'une voiture s'y prête.
- **89. Bonus d'écrasement** (effort faible) : des points pour une voiture projetée contre un mur, avec un ralenti dédié.

## Voitures et conduite

- **8. Plusieurs voitures** (effort moyen) : légère, puissante, à traction avant.
- **9. Vraie rotation des roues** (effort élevé) : patinage visible et compte-tours qui s'emballe. `VehicleBody3D` ne le permet pas : il faut un modèle de pneu maison et refaire les réglages de conduite.
- **10. Aspiration** (effort faible) : moins de traînée derrière une voiture. Aiderait aussi les IA de rythme proche à se doubler.
- **27. Réglages de la voiture** (effort moyen) : appui, freinage, rapports et motricité, modifiables avant la course.
- **39. Équipement de la Tumbler** (effort moyen) : turbo de la turbine, saut et mitrailleuse, à utiliser avec parcimonie. Son blindage s'arrache par plaques.
- **47. Atelier de personnalisation** (effort moyen) : bandes, numéro, jantes et couleur libre, enregistrés par voiture.
- **26. Boîte manuelle** (effort faible) : passage des rapports au clavier ou à la manette.
- **45. Score de dérapage** (effort faible) : l'angle et la glisse sont déjà mesurés ; il reste à les récompenser.
- **86. Une arme propre à chaque voiture** (effort moyen) : pare-buffle renforcé pour le Colosse, treuil pour le Bison, clous pour l'Intercepteur…
- **87. Bélier à l'atelier** (effort faible) : le monter sur les autres voitures, en moins puissant.
- **88. Bélier pour toutes les Tumbler de l'IA** (effort faible) : aujourd'hui, seule celle du mode Boss s'en sert.
- **94. Sensibilité de la direction** (effort faible) : un curseur dans les options, car la vivacité est une affaire de goût.

## Pilotes IA

- **11. IA moins parfaites** (effort moyen) : petites erreurs sous pression et difficulté réglable.
- **60. Radio de rivalités** (effort faible) : un pilote percuté s'en souvient, vous vise à la course suivante et le speaker le raconte.
- **78. Pilotes qui évoluent** (effort moyen) : selon les rivalités, un pilote devient un ennemi juré ou un allié, et change de voiture entre les saisons.

## Image et caméra

- **2. Traces de pneus et fumée** (effort faible) : rendre la glisse visible. `CarWheel` connaît déjà le glissement de chaque roue.
- **21. Caméra d'épave** (effort faible) : bref ralenti et plan large quand une voiture est détruite.
- **31. Vues de caméra** (effort faible) : capot, habitacle et regard vers l'arrière.
- **109. Caméra dynamique** (effort faible) : elle suit la glisse, se penche en virage, s'élève dans les sauts et tremble dans les chocs, avec un réglage dans les options.
- **32. Ralenti de fin de course** (effort moyen) : revoir les meilleurs moments. L'enregistrement du fantôme peut servir de base.
- **33. Décor** (effort moyen) : tribunes, arbres, panneaux et bâtiments, toujours en formes simples.
- **46. Ciel et heure du jour** (effort faible) : matin, midi, coucher de soleil ou brume, au choix dans le menu.
- **49. Mode photo** (effort faible) : caméra libre pendant la pause ou un ralenti, et capture enregistrée.
- **23. Pluie** (effort moyen) : adhérence réduite, flaques, gerbes d'eau. Les revêtements sont déjà des ressources réglables.
- **29. Course de nuit** (effort moyen) : vrais phares et feux de freinage qui s'allument.
- **93. Poussière et boue** (effort faible) : un nuage derrière les roues sur la terre, et une carrosserie qui se salit.

## Son

- **1. Son** (effort moyen) : moteur lié au régime, crissement des pneus, chocs. Peut être synthétisé dans Godot, donc sans asset externe.
- **50. Ambiance sonore** (effort moyen) : public qui réagit aux chocs, speaker en texte et musique synthétisée.

## Menus et progression

- **6. Menu principal** (effort moyen) : choix du circuit, du nombre de tours et de la difficulté.
- **30. Écran d'options** (effort moyen) : volumes, qualité graphique et touches modifiables, conservés entre les parties.
- **51. Statistiques et succès** (effort faible) : épaves, kilomètres, roues perdues et défis à accomplir.
- **28. Championnat** (effort moyen) : plusieurs courses à la suite, points cumulés et progression sauvegardée.
- **44. École de conduite** (effort moyen) : courtes épreuves de freinage, trajectoire et dérapage, qui expliquent aussi l'ABS et les réglages.
- **61. Garage et argent** (effort élevé) : les courses rapportent de quoi réparer, améliorer et acheter des voitures. Donnerait un but au championnat (n° 28).
- **76. Série du défi du jour** (effort faible) : jours consécutifs, historique et résultat à copier pour ses amis.
- **77. Récompenses à débloquer** (effort faible) : jantes, bandes et couleurs gagnées avec les succès.
- **68. Arènes au championnat** (effort moyen) : des manches de Démolition totale ou de Bagnole-ball, avec un calendrier qui change à chaque saison.
- **69. Contrats de sponsors** (effort faible) : un objectif facultatif par manche contre une prime, comme détruire un pilote désigné ou finir sans pénalité.

## Ocean Drive, ville ouverte

- **95. Courses de taxi** (effort moyen) : prendre un passager au bord du trottoir et le déposer à temps, avec un pourboire pour une conduite douce ou spectaculaire.
- **96. Poursuite de police** (effort élevé) : trop de chocs ou de vitesse, et une patrouille prend le joueur en chasse. On la sème dans les ruelles, ou dans un atelier de peinture.
- **97. Courses de rue** (effort moyen) : des pilotes attendent à certains feux ; un appel de phares lance un duel jusqu'à un point de la carte.
- **98. Livraisons discrètes** (effort faible) : traverser la baie avec un colis, sans abîmer la voiture.
- **99. Flamants roses à trouver** (effort faible) : cachés dans toute la ville, ils débloquent une peinture.
- **100. Feux qui fonctionnent** (effort moyen) : la circulation s'y arrête et les piétons traversent.
- **101. Orage tropical** (effort moyen) : averse soudaine, éclairs sur les tours, passants qui courent s'abriter.
- **102. Circulation d'époque** (effort moyen) : les modèles des années 80 déjà garés prennent la route, avec un bus et des taxis.
- **103. Pont basculant** (effort moyen) : une digue se lève pour laisser passer un yacht, et sert de tremplin.
- **104. Mobilier qui casse** (effort moyen) : bornes d'incendie qui jaillissent, poubelles, parasols et distributeurs de journaux qui volent.
- **105. Autoradio** (effort moyen) : plusieurs stations générées par le jeu, à changer en roulant.
- **106. Lever du soleil** (effort faible) : la nuit finit par laisser place à l'aube.
- **107. Grande carte** (effort moyen) : plein écran, avec un point à choisir et un itinéraire tracé sur la mini-carte.
- **108. Filtres du mode photo** (effort faible) : des ambiances de couleur pour les images.

## Développement

- **35. Tests automatiques** (effort moyen) : garder dans le dépôt les courses simulées qui servent aujourd'hui de vérification ponctuelle.
