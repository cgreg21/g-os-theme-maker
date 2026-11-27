# GNOME Shell 51 : tests de performance et de stabilité des extensions

Le chapitre 62 vérifie que les ressources d'une extension sont correctement libérées. Ce chapitre mesure un autre aspect : le coût de son fonctionnement et sa capacité à rester stable pendant une session prolongée.

Une extension peut respecter parfaitement son cycle de vie tout en ralentissant le Shell : callbacks trop fréquents, calculs dans la boucle principale, animations coûteuses, reconstructions répétées d'acteurs ou accès synchrones aux fichiers. À l'inverse, une hausse ponctuelle de mémoire ne prouve pas à elle seule une fuite.

L'objectif est de construire des mesures comparables, de reproduire les scénarios qui posent problème et d'attribuer les coûts à l'extension sans confondre son activité avec celle du bureau entier.

## 1. Définir ce que l'on mesure

Commencez par décrire les opérations réellement effectuées par l'extension. Une mesure utile répond à une question précise : quelle action est lente, quelle ressource augmente, ou à quel moment le Shell cesse de répondre correctement ?

Les indicateurs pertinents peuvent inclure :

- durée entre le début et la fin de l'activation ;
- délai avant que l'interface ajoutée soit visible et utilisable ;
- durée des callbacks importants ;
- fréquence des callbacks, timers et sources idle ;
- utilisation CPU pendant une interaction identifiée ;
- évolution de la mémoire sur une série de cycles ;
- nombre d'acteurs, de signaux et de sources appartenant à l'extension ;
- latence perceptible, saccades et frames manquées ;
- avertissements, erreurs et exceptions pendant le scénario.

Ne cherchez pas à mesurer toutes ces valeurs dans chaque test. Choisissez quelques indicateurs directement liés au comportement de l'extension et conservez les autres pour le diagnostic.

## 2. Séparer le coût de l'extension de celui du Shell

Une extension est chargée dans le processus GNOME Shell. Les compteurs du processus comprennent donc aussi Mutter, St, les autres extensions, le rendu et les activités du bureau.

Une hausse CPU ou mémoire observée sur `gnome-shell` ne peut pas être attribuée automatiquement à l'extension testée.

Pour améliorer l'attribution :

1. relever une référence avec la session de test et les extensions non nécessaires désactivées ;
2. exécuter exactement le même scénario sans l'extension ;
3. répéter le scénario avec l'extension activée ;
4. comparer les écarts sur plusieurs exécutions ;
5. examiner les piles d'appels et les événements au moment précis du coût ;
6. noter les extensions et composants actifs pendant les mesures.

La différence entre deux mesures est un indice, pas une preuve suffisante. Les variations du système, du GPU, du cache et des tâches de fond doivent être prises en compte.

## 3. Construire un scénario reproductible

Un benchmark doit décrire son environnement et ses actions. Sans cela, deux résultats ne sont pas comparables.

Consignez au minimum :

- version exacte de GNOME Shell, GJS, Mutter et de l'extension ;
- distribution, noyau et type de session Wayland ou X11 ;
- résolution, fréquence d'écran et nombre de moniteurs ;
- matériel utilisé, notamment CPU et GPU ;
- extensions complémentaires activées ;
- état initial des paramètres et des espaces de travail ;
- scénario, nombre de répétitions et durée de chaque phase.

Exécutez les scénarios dans un compte utilisateur ou une VM de test, avec un ensemble d'extensions maîtrisé. Évitez de lancer plusieurs benchmarks simultanément sur la même session.

Un scénario d'activation simple peut suivre cette séquence :

1. démarrer la session et attendre que le Shell soit stable ;
2. relever une mesure de référence ;
3. activer l'extension ;
4. mesurer le temps d'activation et le délai d'apparition de son interface ;
5. effectuer une interaction représentative ;
6. attendre une période définie sans interaction ;
7. désactiver l'extension ;
8. répéter le cycle selon un nombre fixe d'itérations.

Séparez le temps de préparation du temps réellement mesuré. Les premières exécutions peuvent subir des coûts de chargement ou de cache différents.

## 4. Mesurer activation, interface et interactions

Mesurez les étapes séparément plutôt que de produire une seule durée globale.

- **Activation** : temps passé dans le chemin synchrone d'activation. Cette mesure ne garantit pas que tous les traitements différés soient terminés.
- **Disponibilité visuelle** : délai avant que l'acteur attendu soit présent et visible.
- **Première interaction** : coût de la première action après activation.
- **Interactions répétées** : coût après échauffement, sur un nombre fixe d'actions.
- **Désactivation** : durée du nettoyage et absence de travail résiduel attribuable à l'extension.

Si l'extension planifie un travail différé, identifiez explicitement le point où elle considère l'interface prête. Ne confondez pas la fin de `enable()` avec la fin de toutes les opérations asynchrones.

Pour une mesure manuelle temporaire, utilisez une horloge monotone et retirez l'instrumentation après le diagnostic. Évitez d'ajouter des journaux détaillés dans chaque callback d'une boucle fréquente : la journalisation peut elle-même modifier le résultat.

## 5. Contrôler la boucle principale et les callbacks

Les callbacks exécutés dans la boucle principale peuvent bloquer le traitement des événements et retarder le rendu. Le problème peut provenir d'un seul traitement long ou d'une succession de traitements courts trop fréquents.

Inspectez en priorité :

- les callbacks de signaux déclenchés à chaque mouvement ou changement d'état ;
- les sources `timeout` et `idle` qui se reprogramment ;
- les calculs répétés alors que les données n'ont pas changé ;
- les parcours complets d'acteurs ou de fichiers dans un callback ;
- les accès synchrones au disque ou au réseau ;
- les reconstructions de l'interface qui pourraient être limitées à une mise à jour ciblée.

Un callback court appelé des centaines de fois peut coûter davantage qu'une opération isolée plus longue. Mesurez donc à la fois la durée et la fréquence.

Pour chaque source périodique, justifiez l'intervalle et vérifiez qu'elle cesse lorsqu'aucune mise à jour n'est nécessaire. Préférez un signal d'événement à une interrogation permanente lorsque l'API fournit un événement adapté.

Ne remplacez pas automatiquement un timeout par une source idle : une source idle peut elle aussi être exécutée très fréquemment si la boucle principale reste disponible.

## 6. Évaluer animations et fluidité

Les animations doivent être testées dans des conditions visuelles représentatives : ouverture de menu, apparition d'un panneau, changement d'espace de travail ou transition propre à l'extension.

Observez :

- la durée totale de l'animation ;
- les saccades et frames manquées ;
- les calculs exécutés à chaque frame ;
- la création et la destruction d'acteurs pendant la transition ;
- les effets de superposition, transparence et ombres ;
- le comportement lorsque plusieurs animations se chevauchent.

Un profil CPU ne suffit pas toujours à expliquer une saccade. Le coût peut être lié au rendu, au compositeur ou au GPU. Comparez les captures de profil et les métriques de frames lorsque les outils de la plateforme les exposent.

Testez également les animations lorsque la fenêtre ou l'espace de travail n'est plus visible, ainsi que leur interruption par une désactivation ou un changement d'état.

## 7. Mesurer la mémoire sans faux positifs

La mémoire du processus Shell est partagée avec les autres composants. Elle varie en fonction des caches, du ramasse-miettes JavaScript, des allocations natives et de l'activité du bureau.

Ne considérez donc pas une hausse ponctuelle du RSS comme une fuite certaine. Une collecte du ramasse-miettes peut aussi modifier brutalement les courbes sans que le comportement fonctionnel ait changé.

Pour un test utile :

1. démarrer depuis un état connu ;
2. exécuter un scénario identique plusieurs fois ;
3. relever la mémoire à des points fixes ;
4. laisser un délai identique après chaque phase ;
5. comparer la tendance après échauffement ;
6. corréler toute hausse durable avec les ressources détenues par l'extension.

Associez ces mesures aux compteurs plus précis du chapitre 62 : acteurs, sources, signaux et références détenues. Une augmentation mémoire accompagnée d'un nombre croissant d'acteurs ou de sources est un signal plus exploitable qu'une courbe RSS seule.

Ne forcez pas le ramasse-miettes dans le chemin normal de production. Si un test spécialisé l'utilise pour isoler une hypothèse, documentez cette particularité et ne comparez pas directement son résultat à une session utilisateur ordinaire.

## 8. Réaliser des tests de charge contrôlés

Le stress test sert à révéler les défauts qui apparaissent sous charge. Il ne remplace pas le scénario normal.

Augmentez un seul facteur à la fois :

- nombre d'éléments affichés ;
- fréquence des mises à jour ;
- nombre d'interactions rapprochées ;
- nombre de changements de paramètres ;
- durée de la session ;
- répétition des ouvertures et fermetures d'interface.

Fixez une limite et une condition d'arrêt. Le but est de tester une charge plausible et une marge raisonnable, pas de rendre volontairement le bureau inutilisable.

Après chaque phase de charge, vérifiez que le Shell reste interactif, que les actions attendues fonctionnent et que les ressources temporaires reviennent à un niveau stable.

Conservez au moins un scénario nominal. Une optimisation qui améliore un stress test artificiel mais dégrade l'usage courant n'est pas nécessairement une amélioration.

## 9. Vérifier la stabilité sur une session prolongée

Certains défauts ne sont visibles qu'après plusieurs minutes ou plusieurs transitions. Préparez un scénario de durée définie qui alterne activité et périodes d'inactivité.

Selon les fonctionnalités de l'extension, incluez :

- changements répétés d'espace de travail ;
- ouverture et fermeture de menus ou panneaux ;
- branchement et débranchement d'un écran dans un environnement de test ;
- changement de résolution ou d'échelle ;
- verrouillage puis déverrouillage de la session ;
- suspension et reprise lorsque la VM et le matériel de test le permettent ;
- modification répétée des paramètres ;
- activation et désactivation pendant les scénarios autorisés.

Ne testez que les événements pertinents pour l'extension. Un test multi-écran n'a pas d'intérêt si l'extension ne dépend d'aucune géométrie d'écran, sauf s'il sert à vérifier une hypothèse générale de compatibilité.

À la fin, vérifiez les journaux, les ressources et la réactivité. Une session qui ne plante pas mais accumule des callbacks ou ralentit progressivement n'est pas stable.

## 10. Utiliser Sysprof et les outils de diagnostic

[Sysprof](https://apps.gnome.org/Sysprof/) est l'outil de profilage intégré à l'écosystème GNOME. Il permet d'observer l'activité d'un système et d'examiner les piles d'appels, les compteurs et les événements disponibles.

Pour analyser une extension :

1. démarrer une capture avant le scénario ;
2. marquer ou noter l'heure des actions effectuées ;
3. exécuter une seule séquence reproductible ;
4. arrêter la capture après le scénario ;
5. repérer les périodes de forte activité ;
6. examiner les piles d'appels du processus Shell ;
7. rapprocher les résultats des callbacks et ressources de l'extension.

Sysprof est un outil d'analyse du système : ses résultats ne sont pas automatiquement une mesure isolée de l'extension. Le profilage par échantillonnage donne une vue statistique et peut ne pas capturer chaque fonction exécutée.

Selon le problème, d'autres outils peuvent compléter l'analyse :

- `perf` pour examiner l'activité CPU et les piles natives ;
- `heaptrack` pour étudier les allocations mémoire natives ;
- `gdb` pour obtenir une pile d'appels lorsque le Shell est bloqué ou plante ;
- `journalctl` et les options de diagnostic GJS pour corréler avertissements et erreurs.

N'imposez pas ces outils comme dépendances à l'utilisateur final ni à chaque job CI. Ils servent aux campagnes de diagnostic ou aux environnements de développement qui les prennent en charge.

## 11. Définir des seuils robustes

Les résultats absolus dépendent du matériel, de la charge système, du pilote graphique et du runner. Un seuil unique en millisecondes peut donc être trompeur.

Pour chaque mesure, conservez plusieurs exécutions et examinez la médiane ainsi que la dispersion. Comparez les résultats à une référence produite sur le même environnement.

Un seuil de régression doit être :

- associé à un scénario précis ;
- assez large pour absorber le bruit normal ;
- justifié par une exigence d'expérience utilisateur ;
- stable sur plusieurs exécutions ;
- accompagné des valeurs brutes pour faciliter le diagnostic.

Privilégiez la détection d'une dérive nette plutôt que le rejet d'une variation minime. Si le runner est partagé ou instable, publiez d'abord les mesures comme artefacts informatifs avant de les transformer en critère bloquant.

Ne comparez jamais directement les chiffres de deux machines différentes sans normalisation et sans documenter les différences d'environnement.

## 12. Organiser les campagnes dans la CI

Conservez une séparation claire entre les tests rapides, les tests de cycle de vie et les mesures de performance.

### CI rapide

- vérification statique et lint ;
- tests unitaires des fonctions indépendantes du Shell ;
- validation du paquet et des métadonnées ;
- contrôle documentaire et des ressources.

### Tests d'intégration et de cycle de vie

- environnement GNOME 51 isolé ;
- activation et désactivation répétées ;
- vérification des signaux, sources, acteurs et styles ;
- scénarios de paramètres et de callbacks différés.

### Campagne de performance

- runner ou VM dédié avec environnement documenté ;
- scénario fixe et nombre de répétitions connu ;
- comparaison avec une référence du même runner ;
- collecte des journaux et mesures brutes ;
- publication des profils Sysprof lorsqu'ils sont utiles et de taille raisonnable.

Ne faites pas dépendre la CI rapide d'une capture Sysprof ou d'un benchmark graphique coûteux. Un job de performance peut être déclenché séparément, périodiquement ou lors de changements ciblant le rendu et les callbacks.

Un runner partagé ne fournit pas une base fiable pour un seuil strict de latence. Dans ce cas, conservez les résultats comme tendance et exigez une reproduction sur un environnement stable avant de bloquer une livraison.

## 13. Diagnostiquer une régression

Lorsqu'une mesure se dégrade, réduisez le scénario jusqu'à isoler l'action responsable.

- CPU élevé au repos : rechercher une source périodique, un callback qui boucle ou un recalcul permanent.
- CPU élevé pendant une interaction : profiler le callback déclenché par cette action.
- saccades sans CPU élevé : examiner le rendu, les allocations, les effets visuels et le compositeur.
- mémoire qui augmente à chaque cycle : comparer avec les compteurs de ressources du chapitre 62 et examiner les allocations.
- activation lente : séparer le travail synchrone des opérations différées et des accès aux ressources.
- ralentissement après une longue session : comparer les premières et dernières répétitions, puis examiner les ressources et les journaux.

Corrigez la cause identifiée, puis relancez le même scénario dans les mêmes conditions. Une optimisation n'est validée que si elle améliore le cas ciblé sans introduire de régression fonctionnelle ou visuelle.

## 14. Checklist de performance et de stabilité

- [ ] Les scénarios et l'environnement de mesure sont documentés.
- [ ] Une référence sans l'extension est disponible.
- [ ] Les durées d'activation, de disponibilité et d'interaction sont distinguées.
- [ ] La fréquence des callbacks et sources est mesurée.
- [ ] Les traitements de la boucle principale restent courts.
- [ ] Les animations sont vérifiées dans des scénarios réalistes.
- [ ] Les mesures mémoire sont interprétées avec les compteurs de ressources.
- [ ] Les tests de charge augmentent un facteur à la fois.
- [ ] Une session prolongée vérifie la réactivité et les journaux.
- [ ] Les profils sont corrélés aux actions et au code de l'extension.
- [ ] Les seuils tiennent compte de la variabilité du runner.
- [ ] Les benchmarks coûteux restent séparés de la CI rapide.
- [ ] Toute optimisation est suivie d'une vérification fonctionnelle et visuelle.

## 15. Références officielles

- [Documentation GNOME : Sysprof](https://developer.gnome.org/documentation/tools/sysprof.html)
- [Sysprof : application GNOME](https://apps.gnome.org/Sysprof/)
- [GJS : débogage des extensions](https://gjs.guide/extensions/development/debugging.html)
- [GNOME Shell : débogage et métriques de performance](https://wiki.gnome.org/Projects/GnomeShell/Debugging)
- [GNOME Shell 51 : guide de portage des extensions](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)

Les mesures doivent rester reproductibles et interprétables. Le meilleur benchmark n'est pas celui qui produit le plus de chiffres, mais celui qui permet de relier une régression à une action et à un coût concret.
