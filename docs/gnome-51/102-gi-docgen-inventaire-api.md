# GI-DocGen : construire un inventaire exhaustif des API

## Objectif

GI-DocGen est le générateur utilisé pour produire les références API des bibliothèques GNOME fondées sur GObject. Il exploite les données d'introspection et les fichiers GIR pour construire les pages de référence. Son index de recherche, `index.json`, fournit une liste structurée des symboles adressables d'un namespace.

Cette méthode permet de remplacer les listes approximatives par un inventaire traçable. Elle ne constitue pas, à elle seule, une traduction des pages.

## Deux sources complémentaires

Chaque bibliothèque possède deux ensembles documentaires à inventorier :

- **Contenu éditorial** : guides, tutoriels, concepts, migration, construction, exemples et pages thématiques. GI-DocGen les reçoit notamment depuis des fichiers Markdown configurés dans `content_files`.
- **Référence API** : types et symboles issus des données GIR, avec descriptions, déclarations, paramètres, valeurs de retour, propriétés, signaux et références croisées.

Les deux ensembles doivent être suivis séparément. Une page de tutoriel ne remplace pas la référence d'un symbole, et l'existence d'une entrée dans l'index de recherche ne prouve pas que sa page a été traduite.

## Produire et lire l'index

La commande documentée par GI-DocGen est :

```sh
gi-docgen gen-index -C glib.toml --output-dir build/index GLib-2.0.gir
```

Le fichier produit est `build/index/index.json`. Il contient :

- `meta.ns` : nom du namespace ;
- `meta.version` : version de l'API ;
- `meta.generator` et `meta.generator-version` : générateur et version ;
- `symbols` : tableau des symboles adressables ;
- `terms` : dictionnaire de termes associé aux positions des symboles.

Chaque entrée de `symbols` comporte au minimum un type et un nom. Selon le type, elle peut également fournir un identifiant C, un nom de type associé ou le type C de base.

Les types de symboles documentés comprennent notamment :

- alias, bitfield, callback et domaine d'erreur ;
- classe, interface, structure et union ;
- énumération ;
- fonction, méthode, constructeur et fonction de classe ;
- fonction de type, propriété, signal et fonction virtuelle ;
- macro de fonction.

La documentation de GI-DocGen mentionne également les constantes parmi les identifiants C possibles. Il faut donc contrôler les constantes dans les sorties de génération et les données GIR, sans supposer que la seule liste de types ci-dessus couvre tous les cas.

## Générer la référence API

La référence est générée depuis le fichier GIR :

```sh
gi-docgen generate -C glib.toml --section all --output-dir build/api GLib-2.0.gir
```

Les sections de génération comprennent les alias, bitfields, callbacks, classes, constantes, domaines, énumérations, fonctions, macros de fonctions, interfaces, structures et unions.

Le fichier GIR doit correspondre exactement à la version retenue pour la bibliothèque. Il faut également fournir les chemins d'inclusion des GIR de dépendances lorsque la génération en a besoin.

## Automatiser le manifeste des symboles

Le script `scripts/gi_docgen_inventory.py` convertit les index GI-DocGen déjà générés en un manifeste JSON par namespace et version. Il conserve les champs du générateur, trie les symboles de façon stable et ajoute des états explicites pour les pages dont l'URL publiée n'a pas encore été vérifiée.

Après avoir produit les index avec `gi-docgen gen-index`, lancer :

```sh
python scripts/gi_docgen_inventory.py --output-dir docs/gnome-51/inventaires/api \
  GLib-2.0/index.json GObject-2.0/index.json Gio-2.0/index.json GModule-2.0/index.json
```

Le script ne fabrique pas d'URL à partir du nom des symboles : `source_page_url` reste à `null` et `page_status` à « à résoudre » jusqu'à vérification du fichier publié. Le statut de traduction reste « à traduire ». Les doublons de namespace/version et les index incomplets sont rejetés.

Les manifestes sont des données de suivi, pas des traductions. Le comptage des symboles est exact pour les index fournis, mais il ne représente pas le nombre total de pages éditoriales et ne doit pas être présenté comme un pourcentage global de traduction.

## Limite importante : un symbole n'est pas une URL

`index.json` fournit les noms et catégories nécessaires à l'inventaire des symboles, mais ne doit pas être traité comme une table universelle de chemins HTML. Le nom d'un symbole ne suffit pas toujours à reconstruire sans ambiguïté le nom du fichier publié.

Pour chaque namespace, le manifeste final doit donc rapprocher :

1. les entrées de `index.json` ;
2. les fichiers réellement produits par `gi-docgen generate` ou publiés sur le site officiel ;
3. les pages éditoriales déclarées dans la configuration du projet ;
4. les pages de compatibilité, dépréciées ou spécifiques à une plateforme.

L'URL canonique est enregistrée après vérification de la page publiée. Les pages Unix et Windows sont distinguées lorsqu'elles existent. Les symboles dépréciés restent dans le corpus de leur version.

## Manifeste de traduction

Chaque page reçoit un identifiant stable et une fiche de suivi contenant :

- bibliothèque et namespace GIR ;
- version de l'API et version de la bibliothèque ;
- type de page : guide, tutoriel, concept, API ou migration ;
- nom du symbole, si applicable ;
- URL source canonique ;
- fichier français associé ;
- licence et notice de copyright vérifiées ;
- état de traduction et date de comparaison.

Les états autorisés sont ceux de la roadmap : inventoriée, à traduire, en cours, à relire, traduit, bloqué ou obsolète. Une entrée n'est marquée « traduit » qu'après comparaison de l'ensemble de la page source, y compris les exemples, paramètres, notes et références.

## Versions et licences

Ne pas appliquer une version globale à toutes les pages d'un site. Les métadonnées visibles dans les pages générées doivent être enregistrées page par page : les pages d'un même ensemble publié peuvent exposer des versions différentes.

De même, la licence affichée sur la page d'accueil d'une bibliothèque est un point de départ, pas une autorisation automatique de redistribuer tous les contenus. Vérifier les notices et les fichiers concernés avant de reproduire une documentation complète. GI-DocGen prévoit des métadonnées SPDX pour les fichiers Markdown complémentaires ; conserver cette traçabilité dans le manifeste.

## Application au corpus GLib

Pour GLib, GObject, GIO et GModule :

1. identifier les fichiers GIR et leur version exacte ;
2. inventorier les pages éditoriales déclarées par chaque configuration ;
3. extraire les symboles de chaque index JSON ;
4. associer les symboles aux fichiers HTML réellement publiés ;
5. séparer les API communes des API Unix et Windows ;
6. comparer le manifeste au contenu français déjà présent ;
7. traduire les pages manquantes par lots cohérents.

Les chapitres pédagogiques existants restent utiles, mais ils ne sont pas automatiquement comptés comme traductions intégrales de pages sources.

## Sources officielles

- [Présentation de GI-DocGen](https://gnome.pages.gitlab.gnome.org/gi-docgen/)
- [Guide d'utilisation et configuration](https://gnome.pages.gitlab.gnome.org/gi-docgen/tutorial.html)
- [Commande gi-docgen gen-index et format index.json](https://gnome.pages.gitlab.gnome.org/gi-docgen/tools/gen-index.html)
- [Commande gi-docgen generate et sections API](https://gnome.pages.gitlab.gnome.org/gi-docgen/tools/generate.html)
- [Documentation GLib officielle](https://gnome.pages.gitlab.gnome.org/gtk/glib/)
- [Documentation GObject officielle](https://gnome.pages.gitlab.gnome.org/gtk/gobject/)
- [Documentation GIO officielle](https://gnome.pages.gitlab.gnome.org/gtk/gio/)
- [Dépôt officiel GLib](https://gitlab.gnome.org/GNOME/glib/)

