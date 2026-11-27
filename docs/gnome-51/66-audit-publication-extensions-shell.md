# GNOME Shell 51 : audit final et publication des extensions

Ce chapitre rassemble les contrôles à effectuer avant de distribuer une extension GNOME Shell 51. Il complète les tests fonctionnels, de cycle de vie, de performance, d'accessibilité et de sécurité des chapitres précédents.

L'objectif n'est pas d'ajouter une nouvelle architecture de publication. Il s'agit de produire un paquet reproductible, de vérifier son contenu réel et de conserver les éléments qui permettent de diagnostiquer une régression.

## 1. Distinguer validation et publication

La validation répond à la question : le code et le paquet respectent-ils les exigences du projet ?

La publication répond à une autre question : cette version précise, identifiée et vérifiée, est-elle celle qui sera distribuée ?

Ne publiez jamais un paquet différent de celui qui a été testé. Toute modification après validation doit déclencher au minimum la reconstruction et les contrôles concernés.

Conservez une séparation simple :

- contrôles rapides à chaque modification ;
- tests d'intégration sur les changements fonctionnels ;
- construction du paquet sur un commit identifié ;
- audit du contenu de l'archive ;
- publication uniquement après réussite des contrôles requis.

## 2. Vérifier la version cible

Avant la construction, vérifiez les métadonnées et la cible GNOME Shell.

Le fichier `metadata.json` doit être valide et déclarer uniquement les versions stables réellement prises en charge. Ne déclarez pas une version future simplement pour anticiper une compatibilité.

Contrôlez également :

- l'UUID et le nom ;
- la description et l'URL du projet ;
- les modes de session nécessaires ;
- les schémas GSettings ;
- les licences et attributions ;
- la cohérence entre les métadonnées et les fonctions réellement disponibles.

La compatibilité annoncée doit être justifiée par des tests exécutés sur les versions concernées.

## 3. Construire depuis un état propre

La construction doit partir d'un commit connu et d'un environnement documenté.

En CI, utilisez un checkout propre et évitez de réutiliser des fichiers générés provenant d'une exécution précédente. Les dépendances de développement doivent être explicites et leurs versions contrôlées lorsque leur évolution peut modifier le résultat.

Enregistrez au minimum :

- le SHA du commit ;
- la version de GNOME Shell utilisée pour les tests ;
- la version de GJS ;
- la version des outils de construction ;
- le résultat des contrôles ;
- l'identifiant et l'empreinte du paquet produit.

N'incluez pas ces informations sous forme de secrets dans l'archive. Un artefact CI ou un manifeste de livraison séparé suffit.

## 4. Auditer le contenu de l'archive

Inspectez l'archive finale, pas seulement le répertoire source.

Elle doit contenir les fichiers nécessaires à l'exécution et à la configuration de l'extension. Vérifiez notamment la présence de `metadata.json`, des modules JavaScript utilisés, des ressources nécessaires et du schéma GSettings lorsqu'il existe.

Écartez les fichiers inutiles :

- caches et fichiers temporaires ;
- répertoires de tests ;
- dépendances de développement non requises ;
- journaux et fichiers locaux ;
- secrets et configurations de machine ;
- binaires ou bibliothèques embarqués ;
- anciennes versions de ressources.

Une liste d'exclusion doit rester courte et explicite. Évitez les règles trop larges qui pourraient retirer un fichier réellement utilisé à l'exécution.

Vérifiez que chaque fichier référencé par le code existe dans le paquet et que chaque ressource distribuée est nécessaire.

## 5. Contrôler les schémas GSettings

Si l'extension fournit un schéma, vérifiez sa compilation et sa présence dans l'archive.

Le contrôle doit confirmer :

- l'identifiant basé sur `org.gnome.shell.extensions` ;
- le chemin basé sur `/org/gnome/shell/extensions` ;
- le nom de fichier conforme à l'identifiant ;
- la validité XML ;
- l'absence de clés dupliquées ;
- la cohérence entre les clés du schéma et celles utilisées dans le code ;
- la prise en charge des valeurs par défaut et des migrations éventuelles.

Testez l'installation du schéma dans un environnement temporaire. Ne modifiez pas les réglages globaux de la machine qui exécute la CI.

## 6. Vérifier l'installation et la désinstallation

Installez le paquet produit dans un environnement GNOME de test, puis vérifiez que l'extension apparaît avec le bon UUID et les bonnes métadonnées.

Testez les opérations suivantes :

1. installation d'une première version ;
2. activation et désactivation ;
3. ouverture des préférences ;
4. mise à jour depuis une version précédente si le projet la prend en charge ;
5. désinstallation ;
6. réinstallation propre.

Vérifiez qu'aucun fichier étranger au périmètre prévu ne reste après désinstallation. Ne supprimez pas les données utilisateur sans règle explicite et documentée.

Les tests graphiques doivent être exécutés dans une session dédiée. Ils ne doivent pas dépendre de l'état du bureau personnel de la personne qui lance la CI.

## 7. Produire un manifeste de livraison

Un manifeste court facilite la traçabilité et le diagnostic. Il peut être généré à partir des informations déjà disponibles dans le pipeline.

Il doit contenir :

- le nom et l'UUID de l'extension ;
- la version de publication ;
- le SHA du commit ;
- les versions GNOME Shell testées ;
- la date de construction ;
- l'empreinte SHA-256 de l'archive ;
- le résultat des contrôles obligatoires.

Le manifeste ne doit pas contenir de données personnelles, de jetons d'accès ou de variables d'environnement secrètes.

Ne faites pas de la signature une dépendance artificielle si le canal de distribution ne la prend pas en charge. En revanche, conservez toujours une empreinte cryptographique de l'artefact publié.

## 8. Organiser la CI de publication

Le pipeline de publication doit réutiliser les contrôles déjà définis. Il ne faut pas maintenir une seconde implémentation de la validation.

### À chaque commit

- analyse syntaxique JavaScript ;
- lint et vérification des métadonnées ;
- validation des schémas ;
- tests unitaires ;
- contrôles des ressources et des chemins ;
- détection des secrets ;
- compilation et empaquetage de test.

### Avant publication

- tests d'intégration sur GNOME Shell 51 ;
- tests du cycle de vie et de désactivation ;
- tests d'accessibilité ;
- contrôles de performance pertinents ;
- audit de l'archive finale ;
- installation, activation et désinstallation ;
- génération du manifeste et de l'empreinte.

### Après publication

- vérifier que l'artefact accessible correspond à l'empreinte attendue ;
- conserver le lien vers le commit source ;
- conserver les journaux de validation ;
- documenter les changements et les limites connues.

Une étape de publication ne doit jamais être déclenchée par un simple succès de compilation si les tests requis n'ont pas été exécutés.

## 9. Gérer les échecs et les retours arrière

Définissez à l'avance les conditions qui bloquent une publication : test obligatoire en échec, métadonnées invalides, paquet incomplet, secret détecté ou empreinte manquante.

En cas d'échec :

- conservez les journaux utiles ;
- identifiez le commit et l'étape concernés ;
- corrigez la cause ;
- relancez le pipeline sur le nouveau commit ;
- ne remplacez pas silencieusement l'artefact d'une version déjà publiée.

Si une régression est découverte après publication, fournissez une version corrective identifiée. Le retour à une version précédente doit être possible sans effacer les préférences utilisateur ni les données persistantes.

## 10. Checklist avant distribution

- [ ] Le commit source est identifié.
- [ ] Les versions GNOME Shell annoncées ont été testées.
- [ ] Les métadonnées sont valides et exactes.
- [ ] Le schéma GSettings est valide et inclus.
- [ ] Les tests unitaires et d'intégration requis réussissent.
- [ ] Les contrôles de sécurité et d'accessibilité sont effectués.
- [ ] L'archive a été inspectée après construction.
- [ ] Aucun secret, cache ou binaire inutile n'est inclus.
- [ ] L'installation, l'activation et la désinstallation ont été vérifiées.
- [ ] Le manifeste et l'empreinte SHA-256 sont conservés.
- [ ] L'artefact publié correspond à celui qui a été testé.
- [ ] Les notes de version décrivent les changements et limites connus.

## 11. Références officielles

- [GNOME Shell Extensions : règles de revue](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [GNOME Shell Extensions : bonnes pratiques](https://gjs.guide/extensions/review-guidelines/best-practices.html)
- [GNOME Shell Extensions : anatomie d'une extension](https://gjs.guide/extensions/overview/anatomy.html)
- [GNOME Shell Extensions : mises à jour et régressions](https://gjs.guide/extensions/overview/updates-and-breakage.html)

La revue de GNOME Extensions ne remplace pas les tests du développeur. La responsabilité de vérifier le fonctionnement réel, la qualité du paquet et la maintenance de la version publiée reste celle du projet.
