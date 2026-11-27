# GNOME Shell 51 : diagnostic, débogage et performances des extensions

Une extension GNOME Shell s'exécute dans un environnement sensible : une erreur JavaScript peut dégrader l'interface entière, et une fuite de ressources peut ralentir la session après plusieurs heures. Le diagnostic doit donc être reproductible, ciblé et proportionné.

Ce chapitre décrit une méthode simple pour isoler un défaut, collecter des traces utiles, mesurer les performances et vérifier qu'une correction ne crée pas de régression.

## 1. Commencer par identifier le contexte

Avant de modifier le code, consignez les éléments nécessaires à la reproduction :

- version de GNOME Shell ;
- version de GJS ;
- version de l'extension et UUID ;
- session Wayland ou X11, si cela influence le problème ;
- autres extensions actives susceptibles d'interagir ;
- étapes précises pour reproduire le défaut ;
- fréquence et résultat attendu.

Ne concluez pas qu'une extension est responsable uniquement parce que le problème apparaît après son activation. Reproduisez-le avec les autres extensions désactivées, puis réactivez-les progressivement si nécessaire.

Pour les problèmes intermittents, notez l'heure, la séquence d'actions et la fréquence observée. Un rapport qui décrit « parfois l'interface se bloque » est difficile à exploiter sans scénario plus précis.

## 2. Consulter les journaux de GNOME Shell

Sur un système utilisant systemd, les journaux du processus GNOME Shell constituent le premier point de diagnostic :

```bash
journalctl -f -o cat /usr/bin/gnome-shell
```

Pour examiner le démarrage courant sans suivre les nouveaux messages :

```bash
journalctl -b -o short-precise /usr/bin/gnome-shell
```

Filtrez ensuite sur l'UUID, le nom du module ou le message d'erreur. Ne copiez pas aveuglément tout le journal dans un rapport public : il peut contenir des chemins personnels, noms de fenêtres ou autres informations privées.

Utilisez `log()` pour les informations de diagnostic ponctuelles et `logError(error, 'Contexte')` pour les exceptions. Les erreurs doivent inclure un contexte utile sans produire des traces répétitives à chaque frame ou événement.

## 3. Utiliser Looking Glass

Looking Glass est l'inspecteur intégré à GNOME Shell. Ouvrez le lanceur avec `Alt+F2`, saisissez `lg`, puis validez.

Il permet notamment :

- d'inspecter les erreurs connues du Shell ;
- de consulter les extensions chargées ;
- d'examiner les objets de l'interface ;
- d'évaluer du JavaScript dans le processus courant ;
- d'utiliser le sélecteur pour identifier un élément visuel.

L'évaluateur exécute du code arbitraire dans le processus GNOME Shell. Il faut donc le traiter comme une console de développement puissante, pas comme un outil anodin à utiliser sur une session de production.

Ne laissez pas de commandes destructrices, d'accès à des données privées ou de modifications d'état dans une procédure de diagnostic destinée aux utilisateurs.

## 4. Activer les traces JavaScript ciblées

Pour obtenir davantage de contexte lors d'un avertissement ou d'une erreur fatale, GJS et GNOME Shell proposent des options de diagnostic. Selon l'environnement de lancement, la variable `SHELL_DEBUG` peut notamment activer les traces de pile :

```bash
SHELL_DEBUG=backtrace-warnings
SHELL_DEBUG=backtrace-segfaults
SHELL_DEBUG=all
```

Ces variables doivent être définies dans l'environnement du processus Shell, avant son démarrage. Les définir dans un terminal après le lancement du bureau ne modifie pas l'environnement du processus déjà actif.

Activez-les temporairement, reproduisez le problème, puis revenez au fonctionnement normal. Les traces détaillées peuvent être volumineuses et révéler des informations de contexte.

## 5. Isoler les erreurs de cycle de vie

Les fonctions `enable()` et `disable()` constituent une frontière essentielle pour le diagnostic.

À chaque activation, identifiez les ressources créées :

- signaux connectés ;
- sources de temporisation ou de boucle principale ;
- raccourcis clavier ;
- acteurs ajoutés à l'interface ;
- gestionnaires d'événements ;
- objets ou références conservés ;
- connexions D-Bus ou opérations asynchrones.

À la désactivation, chaque ressource doit être libérée ou déconnectée. Les identifiants retournés par les fonctions d'enregistrement doivent être conservés afin de permettre leur suppression.

Une extension qui fonctionne après une première activation peut présenter une fuite après plusieurs cycles activation/désactivation. Testez plusieurs cycles consécutifs, et pas uniquement un démarrage unique.

## 6. Détecter les erreurs asynchrones

Les opérations asynchrones compliquent le diagnostic : une réponse peut arriver après la désactivation de l'extension ou après la destruction de l'objet qui devait la recevoir.

Pour chaque opération asynchrone :

- gérez explicitement les erreurs ;
- évitez de modifier l'interface après la désactivation ;
- annulez les opérations lorsque l'API fournit un mécanisme d'annulation ;
- vérifiez que les callbacks ne retiennent pas inutilement des objets ;
- évitez les promesses rejetées sans gestionnaire.

Ne masquez pas une exception avec un bloc `catch` vide. Si une erreur est récupérable, consignez-la avec un contexte utile ; si elle ne l'est pas, laissez le mécanisme de diagnostic la rendre visible.

## 7. Diagnostiquer les ralentissements

Commencez par mesurer le scénario qui pose problème. Distinguez :

- temps d'activation ;
- latence d'une interaction ;
- durée d'une animation ;
- consommation mémoire ;
- fréquence des mises à jour ;
- ralentissement après une longue durée de session.

Évitez les optimisations fondées sur une impression visuelle. Répétez le même scénario avant et après le changement et comparez des mesures comparables.

Les causes courantes sont les boucles fréquentes, les recalculs inutiles, les créations répétées d'acteurs, les signaux jamais déconnectés et les opérations synchrones coûteuses dans le thread principal.

## 8. Réduire le travail effectué sur le thread principal

Le code JavaScript d'une extension partage le processus et le thread principal de GNOME Shell. Une opération longue peut donc bloquer l'interface.

Bonnes pratiques :

- ne faites pas de lecture ou écriture lourde dans un gestionnaire d'événement ;
- évitez les appels synchrones coûteux ;
- regroupez les mises à jour d'interface nécessaires ;
- ne recalculez pas une valeur inchangée ;
- limitez les temporisateurs périodiques ;
- interrompez le travail devenu inutile ;
- évitez les animations et effets continus sans besoin fonctionnel.

Un temporisateur ne doit pas servir à surveiller en permanence une propriété qui dispose déjà d'un signal de changement adapté.

## 9. Mesurer la mémoire et rechercher les fuites

Une augmentation mémoire isolée ne prouve pas une fuite. Le Shell peut conserver des caches et des objets réutilisables.

Reproduisez un scénario stable, relevez la mémoire, répétez les mêmes actions, désactivez l'extension et observez si les ressources qui lui appartiennent sont libérées.

Vérifiez en particulier :

- les signaux connectés à des objets à longue durée de vie ;
- les callbacks qui conservent une référence à l'extension ;
- les sources GLib non supprimées ;
- les acteurs retirés visuellement mais encore référencés ;
- les opérations asynchrones encore actives ;
- les collections qui grossissent sans limite.

Pour une investigation approfondie du processus Shell, des outils comme Sysprof, heaptrack ou Valgrind peuvent être utiles. Ils sont plus lourds et ne sont pas nécessaires pour chaque bug. Choisissez l'outil selon le symptôme et les possibilités de la session.

## 10. Utiliser les outils système avec prudence

Les outils natifs peuvent compléter les traces JavaScript :

- Sysprof pour analyser les temps d'exécution et les échantillons de pile ;
- GDB pour obtenir une trace native lors d'un crash ;
- heaptrack pour examiner les allocations mémoire ;
- Valgrind pour certaines investigations mémoire, avec un coût d'exécution important.

Ces outils peuvent figer ou ralentir fortement la session. N'attachez pas un débogueur à un Shell de travail sans avoir prévu une méthode de récupération, par exemple une autre session ou un terminal virtuel.

Évitez de lancer `gnome-shell --replace` à l'aveugle depuis la session que vous utilisez : selon le gestionnaire de session et le système, cette opération peut perturber le suivi du processus par systemd. Préférez un environnement de développement isolé.

## 11. Construire un scénario de reproduction minimal

Pour chaque défaut, réduisez le scénario jusqu'à obtenir le plus petit ensemble d'étapes qui le déclenche.

1. partir d'une configuration connue ;
2. désactiver les extensions non nécessaires ;
3. reproduire le problème ;
4. retirer une fonctionnalité à la fois ;
5. identifier l'action ou l'état déclencheur ;
6. conserver le scénario dans les notes du correctif.

Un petit scénario reproductible vaut mieux qu'une longue description de toutes les manipulations tentées.

Lorsque le problème dépend d'une configuration utilisateur, fournissez une configuration de test minimale et anonymisée. Ne publiez pas de dump complet de dconf ou de répertoire personnel.

## 12. Vérifier la correction et prévenir les régressions

Une correction doit être testée dans les conditions qui reproduisaient le défaut. Ajoutez ensuite des vérifications voisines :

- activation puis désactivation ;
- réactivation répétée ;
- fermeture de la fenêtre ou du composant concerné ;
- changement de réglage pendant l'exécution ;
- absence de l'objet ou du service attendu ;
- opération asynchrone interrompue ;
- redémarrage de la session ou du Shell de test.

Si le défaut est déterministe et indépendant de l'interface Shell, extrayez la logique pure et ajoutez un test automatisé. Ne construisez pas un système de test complexe pour un cas qui se vérifie simplement avec un test ciblé.

Les tests d'interface doivent être exécutés dans une session GNOME adaptée. Un test unitaire JavaScript ordinaire ne prouve pas que l'intégration avec St, Mutter ou GNOME Shell fonctionne.

## 13. Préparer un rapport de diagnostic utile

Un rapport exploitable contient :

- UUID et version de l'extension ;
- commit ou archive testée ;
- versions de GNOME Shell et GJS ;
- environnement de session pertinent ;
- étapes de reproduction ;
- résultat attendu et résultat observé ;
- extrait de journal limité à l'erreur utile ;
- fréquence du défaut ;
- extensions tierces nécessaires à la reproduction.

Supprimez les données personnelles des traces. Ne joignez pas de fichiers de session complets lorsqu'un extrait suffit.

Pour un crash du Shell, précisez si toute la session s'est fermée, si le Shell a redémarré ou si seule l'extension a été désactivée. Ces symptômes ne désignent pas la même couche responsable.

## 14. Checklist de diagnostic

- [ ] Les versions exactes de GNOME Shell et GJS sont relevées.
- [ ] Le défaut est décrit par des étapes reproductibles.
- [ ] Les journaux sont consultés avant toute modification.
- [ ] Looking Glass est utilisé pour inspecter les erreurs et objets pertinents.
- [ ] Les traces détaillées sont activées temporairement.
- [ ] Les ressources du cycle de vie sont vérifiées.
- [ ] Les opérations asynchrones gèrent les erreurs et l'annulation.
- [ ] Les performances sont mesurées sur un scénario stable.
- [ ] Les outils natifs sont utilisés uniquement si le symptôme le justifie.
- [ ] La correction est vérifiée dans le scénario initial et les cas voisins.
- [ ] Les rapports partagés sont expurgés des données privées.

## 15. Références officielles

- [Débogage des extensions GNOME JavaScript](https://gjs.guide/extensions/development/debugging.html)
- [Mises à jour et ruptures de compatibilité](https://gjs.guide/extensions/overview/updates-and-breakage.html)
- [Règles de revue des extensions GNOME](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [Débogage de GNOME Shell : GDB, heaptrack et Sysprof](https://wiki.gnome.org/Projects/GnomeShell/Debugging)
- [Documentation GNOME JavaScript](https://gjs.guide/extensions/)

Les procédures de débogage natif dépendent de la distribution, du type de session et des options de compilation. Consultez la documentation de l'environnement utilisé avant d'attacher un débogueur ou de remplacer le processus Shell.
