# GNOME Shell 51 : tests de compatibilité des extensions et de leurs styles

Ce chapitre complète le chapitre 60 consacré au moteur CSS St. Il traite du cycle de vie des extensions, de leurs métadonnées et des feuilles de style qu'elles chargent.

Un test de CSS St isolé ne valide pas une extension. Inversement, une extension qui s'active sans erreur peut encore appliquer un style incorrect ou laisser des ressources actives après sa désactivation.

## 1. Définir précisément la compatibilité

Une extension GNOME Shell dépend de plusieurs éléments :

- la version de GNOME Shell ;
- les API Shell et GJS utilisées ;
- les bibliothèques St, Clutter et Mutter ;
- les acteurs et classes CSS présents dans la version ciblée ;
- les autres extensions activées ;
- les feuilles de style et ressources qu'elle charge.

Les interfaces internes de GNOME Shell ne constituent pas une API stable à long terme. Une extension doit donc être vérifiée pour chaque version majeure qu'elle annonce prendre en charge. La documentation de portage GNOME Shell 51 rappelle explicitement cette contrainte et demande de tester avant publication.

Ajouter simplement `"51"` à `shell-version` n'est pas une preuve de compatibilité. Ce changement n'est acceptable qu'après vérification du code et des comportements sur Shell 51.

## 2. Contrôler metadata.json

Le fichier `metadata.json` doit être valide et cohérent avec le paquet :

- `uuid` correspond au nom du répertoire d'installation ;
- `name` et `description` identifient clairement l'extension ;
- `shell-version` ne contient que les versions réellement testées et prises en charge ;
- les champs optionnels utilisés par le projet sont correctement formés ;
- aucune version n'est ajoutée uniquement pour contourner le contrôle de compatibilité.

Exemple minimal de structure :

    {
      "uuid": "example@domain.invalid",
      "name": "Example",
      "description": "Extension de test",
      "shell-version": ["51"]
    }

Cet exemple illustre la structure JSON, pas une extension publiable. Utilisez un UUID propre au projet et les métadonnées réelles.

Un contrôle déterministe peut vérifier la syntaxe JSON, la présence des champs requis et la cohérence du répertoire :

    python3 -m json.tool extension/metadata.json >/dev/null

Complétez ce contrôle par un petit script qui compare le champ `uuid` au nom du dossier et vérifie que les versions déclarées appartiennent à la liste de versions testées dans la CI.

Ne faites pas de mise à jour automatique de `shell-version` à chaque nouvelle version du Shell. La liste est une déclaration de prise en charge, pas une plage de compatibilité théorique.

## 3. Préparer une fixture d'extension minimale

Utilisez une extension de test dédiée, séparée du code distribué :

    tests/
      extensions/
        fixture@tests.invalid/
          metadata.json
          extension.js
          stylesheet.css
      scripts/
        check-extension-package.sh
        run-extension-tests.sh

La fixture doit rester petite. Elle doit uniquement créer un acteur identifiable, lui appliquer une classe de style propre au test, charger sa feuille de style et nettoyer ces éléments lors de la désactivation.

Évitez de réutiliser une extension réelle comme fixture : ses dépendances et ses effets de bord rendent les résultats plus difficiles à interpréter.

## 4. Tester le cycle de vie

Le test principal porte sur les transitions suivantes :

1. extension installée mais désactivée ;
2. extension activée ;
3. extension désactivée ;
4. extension réactivée ;
5. extension désinstallée ou retirée de l'environnement temporaire.

À chaque étape, vérifiez l'état attendu et les journaux du Shell.

Pendant `enable()`, l'extension peut créer ses acteurs, connecter ses signaux, démarrer ses sources de boucle principale et charger les ressources nécessaires. Pendant `disable()`, elle doit annuler ces effets : détruire les acteurs, déconnecter les signaux, supprimer les sources et libérer les ressources qu'elle a créées.

GNOME Shell 51 impose également que `disable()` reste synchrone. Une implémentation asynchrone déclenche désormais une erreur.

Un cycle activation/désactivation répété est particulièrement utile : il révèle les acteurs dupliqués, les connexions conservées, les sources qui continuent de tourner et les feuilles de style qui restent chargées.

## 5. Vérifier les feuilles de style d'extension

Pour chaque extension qui fournit un `stylesheet.css` ou une autre feuille St, vérifiez séparément :

- que le fichier est présent dans le paquet ;
- que son chemin est résolu depuis l'extension installée ;
- que le chargement est effectué au bon moment du cycle de vie ;
- que les sélecteurs correspondent aux acteurs réellement créés ;
- que les propriétés utilisées sont comprises par St 51 ;
- que le déchargement est effectué lors de la désactivation, selon l'API de gestion des styles employée par l'extension.

Ne supposez pas que supprimer le fichier du disque retire une feuille déjà chargée en mémoire. Le test doit observer le comportement après désactivation, puis après réactivation.

Évitez de charger plusieurs fois la même feuille à chaque activation. Le test doit notamment détecter les doublons visuels, les changements de cascade et les erreurs de chargement répétées.

## 6. Détecter les conflits CSS

Les extensions peuvent ajouter des classes à des acteurs existants, créer leurs propres widgets ou charger des feuilles qui modifient des composants partagés.

Construisez deux scénarios distincts :

- **session propre** : thème Shell standard et seule fixture activée ;
- **session combinée** : thème cible et ensemble limité d'extensions explicitement prises en charge.

Dans chaque scénario, observez les composants concernés avant activation, après activation et après désactivation.

Contrôlez notamment :

- les classes ajoutées et retirées ;
- les acteurs créés et détruits ;
- les styles qui persistent après désactivation ;
- les sélecteurs trop génériques ;
- les conflits de priorité entre feuilles ;
- les effets sur les composants Shell voisins.

Privilégiez des classes préfixées par l'UUID ou un nom propre à l'extension. Évitez les sélecteurs globaux qui ciblent tous les boutons, labels ou widgets du Shell lorsqu'un sélecteur limité suffit.

Ne promettez pas une compatibilité universelle avec toutes les extensions : leurs feuilles et leurs modifications à l'exécution peuvent changer la cascade et le comportement de l'interface.

## 7. Tester GNOME Shell 51 et les versions annoncées

La matrice de test doit suivre les valeurs de `shell-version` réellement déclarées.

Pour chaque version prise en charge :

- installer les paquets cohérents de GNOME Shell, Mutter et GJS ;
- valider les métadonnées ;
- charger et activer la fixture ;
- inspecter les journaux ;
- vérifier les styles St ;
- désactiver puis réactiver l'extension ;
- vérifier que l'état initial est restauré.

Pour GNOME Shell 51, lisez le guide de portage de cette version. Il documente notamment le caractère synchrone de `disable()`, la suppression de `St.Widget.vertical`, les changements de `St.ButtonMask`, ainsi que plusieurs changements d'API internes et de modules Shell.

Ne testez pas une extension avec un Shell 51 et des bibliothèques Mutter ou GJS provenant d'une autre génération. Un environnement incohérent peut produire des erreurs qui ne correspondent pas à un défaut de l'extension.

## 8. Vérifier le paquet distribué

Le répertoire de travail n'est pas le paquet final. Testez l'archive qui sera réellement publiée.

Contrôlez :

- la présence de `metadata.json` et `extension.js` ;
- la présence des feuilles CSS et ressources référencées ;
- l'absence de fichiers de test et de fichiers temporaires ;
- l'absence de chemins absolus propres à la machine de développement ;
- la cohérence entre le nom du dossier, l'UUID et le contenu de l'archive ;
- la possibilité d'extraire l'archive dans un dossier temporaire.

Exemple de contrôles génériques :

    set -euo pipefail

    archive="build/example@domain.invalid.zip"
    test -s "$archive"
    unzip -t "$archive"
    unzip -l "$archive"

Après extraction, exécutez les contrôles de métadonnées et de présence des ressources sur le contenu extrait, et non uniquement sur le répertoire source.

## 9. Automatiser sans contaminer la session utilisateur

Les commandes `gnome-extensions` permettent de gérer les extensions, mais elles ne créent pas à elles seules une session graphique isolée et ne valident pas le rendu.

N'activez pas une fixture de test dans le profil GNOME quotidien du développeur ou du runner. Utilisez une machine virtuelle, une image GNOME dédiée ou une session imbriquée lorsque la version et le backend le permettent.

La CI peut être répartie en trois niveaux :

### Contrôles rapides

- validation JSON ;
- cohérence UUID/répertoire ;
- lint JavaScript ;
- contrôle des fichiers CSS et ressources ;
- création et inspection de l'archive.

### Tests d'intégration Shell

- installation temporaire ;
- activation et désactivation ;
- lecture des journaux ;
- chargement et retrait des feuilles ;
- vérification des acteurs et classes ;
- répétition du cycle de vie.

### Tests visuels dédiés

- session GNOME Shell 51 réelle ou imbriquée ;
- thème et extensions contrôlés ;
- résolution et facteur d'échelle fixés ;
- captures avant, pendant et après activation ;
- comparaison avec des références relues manuellement.

Un runner sans serveur graphique peut valider les métadonnées et le paquet. Il ne doit pas annoncer que l'interface a été testée visuellement.

## 10. Distinguer les tests St et les tests d'extension

Les responsabilités doivent rester séparées :

- le chapitre 60 valide le moteur CSS St, ses sélecteurs, ses valeurs calculées et ses acteurs de test ;
- ce chapitre valide l'installation, les métadonnées, le cycle de vie, les feuilles de style chargées par une extension et les interactions avec le Shell.

Une fixture d'extension peut réutiliser des vérifications St, mais les deux suites ne doivent pas être fusionnées en un seul test opaque. En cas d'échec, la CI doit permettre de savoir si le problème vient du CSS, du chargement de l'extension ou de son nettoyage.

## 11. Diagnostic des échecs

Pour chaque échec, conservez :

- version de GNOME Shell, Mutter et GJS ;
- UUID et version de l'extension ;
- étape du cycle de vie ;
- message d'erreur complet ;
- feuille de style et chemin chargés ;
- acteur et classes concernés ;
- état avant et après désactivation ;
- capture, si le test graphique a réellement été exécuté.

Classez les erreurs en catégories distinctes : métadonnées invalides, module introuvable, API supprimée, échec d'activation, erreur CSS, conflit de cascade, nettoyage incomplet ou échec de rendu.

Un message « extension activée » ne suffit pas à valider le fonctionnement. Vérifiez aussi l'interface et l'état après désactivation.

## 12. Checklist de compatibilité

- [ ] Le JSON des métadonnées est valide.
- [ ] L'UUID correspond au répertoire et au paquet.
- [ ] Chaque version annoncée a été testée.
- [ ] Le code suit le guide de portage GNOME Shell 51.
- [ ] `disable()` est synchrone et annule les effets de `enable()`.
- [ ] Les acteurs, signaux et sources sont nettoyés.
- [ ] Les feuilles de style sont chargées et déchargées correctement.
- [ ] Les classes CSS sont suffisamment spécifiques.
- [ ] Les conflits avec les extensions prises en charge sont testés.
- [ ] L'archive finale contient toutes les ressources nécessaires.
- [ ] Les tests sont exécutés dans un environnement isolé.
- [ ] Les tests St et les tests du cycle de vie restent identifiables séparément.
- [ ] Aucun test sans affichage ne prétend valider le rendu visuel.

## 13. Références

- [Porter une extension vers GNOME Shell 51 — GJS Guide](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Règles de revue des extensions — GJS Guide](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [Mises à jour et ruptures de compatibilité — GJS Guide](https://gjs.guide/extensions/overview/updates-and-breakage.html)
- [Mise à jour des extensions GNOME Shell 51 — sources Debian](https://sources.debian.org/src/gnome-shell/51.0-4/debian/updating-extensions.md)

La liste `shell-version` doit refléter des tests réels. Consultez le guide de portage correspondant à chaque version majeure et ne déduisez jamais la compatibilité d'une simple modification des métadonnées.
