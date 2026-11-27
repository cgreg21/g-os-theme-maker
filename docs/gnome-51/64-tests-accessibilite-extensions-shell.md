# GNOME Shell 51 : tests d’accessibilité et de qualité d’usage des extensions

Les chapitres 61 à 63 couvrent la compatibilité, le cycle de vie, les performances et la stabilité. Ce chapitre ajoute une dimension complémentaire : vérifier qu’une extension reste utilisable avec différentes capacités sensorielles, motrices et cognitives.

Une interface qui fonctionne à la souris et avec un thème standard n’est pas nécessairement accessible. Les éléments peuvent être impossibles à atteindre au clavier, mal annoncés par un lecteur d’écran, illisibles avec un contraste élevé ou inutilisables lorsque le texte est agrandi.

Les extensions GNOME Shell utilisent St et Clutter. Elles ne bénéficient donc pas automatiquement des mécanismes et des contrôles de GTK. Les tests doivent examiner les acteurs réellement créés par l’extension et leurs interactions avec le Shell.

## 1. Définir le périmètre des tests

Commencez par dresser la liste des fonctions de l’extension et des moyens nécessaires pour les utiliser.

Pour chaque fonction, identifiez :

- le point d’entrée visuel ;
- les actions possibles au pointeur ;
- les actions équivalentes au clavier ;
- les informations qui doivent être annoncées par une technologie d’assistance ;
- les états qui doivent être perceptibles sans dépendre uniquement de la couleur ;
- les contraintes de taille, de contraste et de mouvement ;
- le comportement lorsque les préférences d’accessibilité changent.

Une extension qui ajoute uniquement un indicateur informatif n’a pas les mêmes exigences qu’un panneau interactif contenant des boutons, des menus et des champs de saisie.

Ne déclarez pas une fonction accessible parce qu’elle est techniquement visible. Vérifiez qu’une personne peut la découvrir, la comprendre et l’utiliser dans les conditions concernées.

## 2. Vérifier la navigation au clavier

Effectuez un premier passage sans utiliser la souris.

Contrôlez que :

- chaque commande interactive peut recevoir le focus ;
- l’ordre de navigation suit une logique compréhensible ;
- le focus reste visible ;
- Entrée ou Espace déclenche l’action attendue ;
- les flèches servent aux déplacements internes lorsqu’ils sont prévus ;
- Échap ferme les menus et dialogues sans perdre un état important ;
- les raccourcis ne détournent pas abusivement ceux du Shell ;
- le focus revient à un emplacement cohérent après fermeture d’un panneau.

Les acteurs décoratifs ne doivent pas encombrer inutilement l’ordre de navigation. Inversement, un acteur qui déclenche une action ne doit pas être uniquement accessible au pointeur.

Vérifiez aussi les changements d’état : ouverture d’un menu, apparition d’un dialogue, mise à jour d’une liste et fermeture d’un panneau. Le focus ne doit pas disparaître dans un acteur détruit ni rester sur un élément devenu invisible.

## 3. Examiner le focus et les interactions St

Le comportement du focus dépend de la hiérarchie des acteurs, de leur réactivité et de la gestion des événements. Inspectez les acteurs créés par l’extension et confirmez que les éléments interactifs sont identifiables et activables.

Un acteur purement visuel peut être non réactif. Un bouton personnalisé doit exposer un comportement cohérent pour le pointeur et le clavier, et ne doit pas simuler un bouton uniquement en changeant son apparence.

Testez notamment :

- l’entrée et la sortie du focus ;
- les états actif, désactivé et indisponible ;
- les menus imbriqués ;
- les éléments dynamiques ajoutés après l’ouverture ;
- la suppression d’un acteur actuellement focalisé ;
- le retour du focus après une action ou une fermeture.

Ne supposez pas qu’un style CSS de focus suffit à rendre un acteur accessible. Le rendu visuel, la navigation et l’exposition aux technologies d’assistance sont trois vérifications différentes.

## 4. Tester avec Orca et AT-SPI

[Orca](https://orca.gnome.org/) est le lecteur d’écran du projet GNOME. Il communique avec les interfaces accessibles exposées via AT-SPI.

Activez Orca dans une session de test GNOME, puis parcourez les fonctions de l’extension. Vérifiez si les commandes, les états et les changements importants sont annoncés avec des informations utiles.

Pour chaque élément interactif, contrôlez :

- son nom accessible ;
- son rôle ;
- son état lorsque celui-ci est pertinent ;
- sa disponibilité et son état activé/désactivé ;
- la description nécessaire à la compréhension ;
- l’annonce d’un changement dynamique ;
- la possibilité de déclencher l’action sans dépendre du pointeur.

Les acteurs St ne disposent pas nécessairement des mêmes propriétés accessibles que les widgets GTK. Ne transposez pas directement les propriétés de `GtkAccessible` à une extension Shell. Vérifiez les capacités réellement exposées par la version du Shell et par l’interface AT-SPI.

Si un acteur personnalisé n’est pas annoncé correctement, documentez le cas et recherchez une API d’accessibilité prise en charge par GNOME Shell 51. N’inventez pas une propriété CSS ou un attribut JavaScript non documenté pour simuler cette prise en charge.

## 5. Utiliser Accerciser pour inspecter l’arbre accessible

[Accerciser](https://wiki.gnome.org/Apps/Accerciser) permet d’explorer les objets accessibles exposés par les applications et le bureau.

Utilisez-le pour examiner l’arbre accessible pendant que l’extension est activée. Recherchez les éléments ajoutés, leurs rôles, leurs noms et les relations disponibles.

La vérification doit être effectuée dans plusieurs états :

1. extension désactivée ;
2. extension activée mais interface fermée ;
3. interface ouverte ;
4. sous-menu ou dialogue ouvert ;
5. contenu dynamique mis à jour ;
6. interface fermée et extension désactivée.

Cette comparaison aide à repérer les éléments qui restent exposés après fermeture ou ceux qui ne sont jamais présentés à la technologie d’assistance.

Accerciser est un outil d’inspection, pas une preuve automatique de conformité. Complétez l’examen avec une utilisation réelle d’Orca et une navigation au clavier.

## 6. Vérifier contraste, couleurs et états

Les informations ne doivent pas être transmises uniquement par la couleur. Un état d’erreur, une sélection, une alerte ou une progression doit disposer d’un autre indice perceptible : texte, icône, forme, motif ou libellé.

Testez les éléments avec :

- les thèmes clair et sombre ;
- les variantes à contraste élevé disponibles dans l’environnement ;
- les couleurs personnalisées du système ;
- des fonds et contenus visuels différents ;
- les états de survol, de focus, sélectionné et désactivé.

Vérifiez le contraste entre le texte et son arrière-plan, mais aussi celui des icônes et des contours nécessaires à la compréhension. Une bordure presque invisible peut rendre un contrôle difficile à identifier même si son libellé est lisible.

Ne codez pas en dur une couleur supposée représenter une erreur ou une réussite. Utilisez les couleurs sémantiques appropriées lorsqu’elles sont disponibles et prévoyez un indice non chromatique.

## 7. Tester le texte agrandi et les langues

Les extensions doivent rester utilisables lorsque la taille du texte augmente et lorsque les libellés sont plus longs que prévu.

Testez :

- une taille de texte supérieure à la valeur habituelle ;
- des traductions longues ;
- des chaînes contenant des accents et des caractères Unicode ;
- les langues utilisant une écriture de droite à gauche si elles sont prises en charge ;
- les noms de fichiers, valeurs et contenus dynamiques de longueur inhabituelle.

Évitez les dimensions fixes qui coupent les libellés. Préférez des tailles minimales adaptées au contenu, des marges cohérentes et une disposition qui peut s’étendre.

Vérifiez que les icônes restent alignées et que les contrôles ne se chevauchent pas. Une interface qui s’adapte à une traduction française courte peut échouer avec une traduction allemande ou une langue dont le sens de lecture est différent.

## 8. Réduire les dépendances au mouvement

Les animations peuvent aider à comprendre une transition, mais elles ne doivent pas être indispensables pour accéder à une fonction.

Vérifiez que :

- l’action reste disponible si une animation est interrompue ;
- les transitions ne retardent pas inutilement une commande ;
- les clignotements rapides sont évités ;
- les animations répétées ne détournent pas l’attention ;
- le contenu reste compréhensible sans effet de mouvement ;
- la désactivation de l’extension interrompt les animations et callbacks associés.

Respectez les préférences de réduction du mouvement lorsqu’une API adaptée est disponible dans la plateforme ciblée. Ne supposez pas qu’un réglage GTK est automatiquement exposé à St : confirmez l’API GNOME Shell 51 et testez son comportement.

Les animations décoratives doivent rester secondaires. Une information essentielle ne doit pas être disponible uniquement pendant une transition.

## 9. Vérifier les cibles tactiles et l’usage au pointeur

Les contrôles doivent être suffisamment faciles à viser, séparés des actions voisines et utilisables sans précision excessive.

Testez les interactions avec :

- une souris ;
- un pavé tactile ;
- un écran tactile lorsque le matériel le permet ;
- un facteur d’échelle élevé ;
- une densité d’interface différente.

Les petites icônes isolées peuvent être difficiles à activer. Agrandissez la zone interactive plutôt que l’icône seule lorsque l’architecture le permet.

Évitez les actions déclenchées uniquement au survol. Une action importante doit pouvoir être activée explicitement et ne doit pas dépendre d’un mouvement très précis du pointeur.

## 10. Préparer une matrice de tests manuels

La matrice doit relier une fonctionnalité à un mode d’utilisation et à un résultat observable.

Pour chaque scénario, consignez :

- la version GNOME Shell et celle de l’extension ;
- la fonctionnalité testée ;
- le mode d’entrée ;
- les préférences d’accessibilité actives ;
- le résultat attendu ;
- le résultat observé ;
- la gravité et la reproductibilité du défaut.

Évitez une matrice énorme qui répète tous les scénarios sans apporter d'information. Commencez par les fonctions principales et ajoutez des cas lorsque le code ou les retours de test révèlent un risque.

Une campagne minimale peut couvrir la navigation clavier, le lecteur d’écran, le contraste, le texte agrandi et les changements d’état. Les scénarios tactiles, RTL et réduction du mouvement sont ajoutés selon les fonctions et les environnements annoncés.

## 11. Automatiser ce qui est stable

Les tests automatisés peuvent vérifier des invariants simples : présence d’un élément accessible attendu, nom non vide, état correct ou disponibilité d’une action.

Les outils fondés sur AT-SPI, comme Dogtail, peuvent aider à automatiser certains scénarios de bureau. Leur fiabilité dépend cependant de l’environnement, de l’arbre accessible et des possibilités d’injection d’événements de la session.

Automatisez en priorité :

- les tests unitaires des fonctions de calcul et de formatage ;
- les vérifications des noms et états accessibles lorsqu’ils sont exposés ;
- les parcours déterministes de menus ;
- les scénarios d’ouverture et de fermeture ;
- la non-régression des raccourcis et commandes.

Conservez une validation manuelle avec Orca. Un test qui vérifie seulement la présence d’un nom accessible ne garantit pas que l’annonce soit compréhensible ou que le parcours soit utilisable.

N’ajoutez pas un environnement graphique complet à la CI rapide si le dépôt ne dispose pas déjà d’une infrastructure de session GNOME reproductible. Les tests interactifs peuvent être exécutés dans un job dédié.

## 12. Intégrer l’accessibilité dans les revues de code

Lorsqu’une modification ajoute un bouton, un menu, une liste ou un dialogue, la revue doit poser quelques questions simples :

- l’action est-elle disponible au clavier ?
- le focus est-il visible et correctement restitué ?
- le nom et le rôle sont-ils compréhensibles par Orca ?
- l’état est-il annoncé lorsqu’il change ?
- l’information reste-t-elle compréhensible sans couleur ?
- le texte peut-il s’agrandir sans être coupé ?
- les animations peuvent-elles être interrompues ?
- les contrôles restent-ils utilisables avec des zones de clic raisonnables ?

Cette revue est plus efficace lorsqu’elle accompagne chaque changement d’interface plutôt que lorsqu’elle est reportée à la fin du développement.

## 13. Diagnostiquer les défauts courants

- **Élément absent d’Orca** : inspecter l’arbre AT-SPI et vérifier si l’acteur expose une représentation accessible.
- **Nom annoncé de façon vague** : fournir un libellé concis et distinctif par le mécanisme pris en charge.
- **Commande inaccessible au clavier** : revoir la gestion du focus et les événements de l’acteur.
- **Focus perdu après fermeture** : identifier l’acteur détruit et définir un retour vers un élément encore valide.
- **Contrôle illisible en contraste élevé** : supprimer les couleurs codées en dur et vérifier les états et contours.
- **Libellé coupé** : supprimer les contraintes fixes inutiles et tester les chaînes longues.
- **Animation gênante** : réduire son intensité, sa fréquence ou la dépendance fonctionnelle à cette animation.
- **Test AT-SPI instable** : attendre un état observable plutôt qu'une durée arbitraire et isoler la session de test.

Documentez les limitations de la plateforme séparément des défauts de l’extension. Une fonctionnalité absente de l’API Shell ne doit pas être présentée comme une implémentation complète.

## 14. Checklist de validation

- [ ] Les fonctions interactives sont accessibles au clavier.
- [ ] L’ordre de navigation et le retour du focus sont cohérents.
- [ ] Le focus est visuellement identifiable.
- [ ] Les éléments interactifs sont annoncés avec un nom et un rôle pertinents.
- [ ] Les états importants sont perceptibles et annoncés.
- [ ] Les scénarios principaux ont été testés avec Orca.
- [ ] L’arbre accessible a été inspecté avec Accerciser ou un outil équivalent.
- [ ] Les couleurs ne sont pas l’unique moyen de transmettre une information.
- [ ] Le contraste reste suffisant dans les variantes prises en charge.
- [ ] Le texte agrandi et les chaînes longues ne cassent pas la disposition.
- [ ] Les animations ne bloquent pas les actions et peuvent être interrompues.
- [ ] Les zones interactives restent faciles à viser.
- [ ] Les tests automatisés sont complétés par une vérification manuelle.
- [ ] Les limitations de GNOME Shell 51 sont documentées sans promesse excessive.

## 15. Références

- [GNOME Human Interface Guidelines : accessibilité](https://developer.gnome.org/hig/guidelines/accessibility.html)
- [GNOME : tests d’accessibilité](https://wiki.gnome.org/Accessibility/Testing)
- [Orca : documentation et guide utilisateur](https://gnome.pages.gitlab.gnome.org/orca/help/introduction.html)
- [Accerciser : outil d’inspection de l’accessibilité](https://wiki.gnome.org/Apps/Accerciser)
- [GTK 4 : documentation de l’accessibilité](https://gnome.pages.gitlab.gnome.org/gtk/gtk4/section-accessibility.html)

La qualité d’accessibilité ne se résume pas à une propriété technique. Elle se vérifie en parcourant les fonctions réelles avec les modes d’entrée et les technologies d’assistance concernés. Les captures d’écran et les tests purement visuels complètent ces vérifications, mais ne peuvent pas remplacer un parcours au clavier ni un test avec Orca.
