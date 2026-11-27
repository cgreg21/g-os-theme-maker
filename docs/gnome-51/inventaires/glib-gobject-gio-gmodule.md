# Inventaire initial — GLib, GObject, GIO et GModule

> État : inventaire de départ, non exhaustif au niveau de chaque symbole API.  
> Versions observées sur les pages d'accueil : GLib 2.91.0, GObject 2.91.0, GIO 2.91.0 et GModule 2.90.0. Les pages individuelles peuvent afficher une autre version ; relever la version de chaque page, sans l'hériter de la page d'accueil.  
> Licence affichée par les espaces GLib : LGPL-2.1-or-later. Vérifier les notices et exceptions propres à chaque fichier avant toute redistribution.

## Méthode de comptage

La version de bibliothèque n'est pas uniforme sur l'ensemble d'un espace documentaire : plusieurs pages GLib sont générées en 2.90.0 tandis que d'autres affichent 2.91.0. La page d'accueil GModule affiche 2.90.0, alors que certaines pages API GModule affichent 2.91.0. Le numéro de namespace API (`2.0`) et la version de bibliothèque (`2.90.0`, `2.91.0`, etc.) sont deux métadonnées distinctes. La version doit donc être enregistrée page par page.

Les pages d'index ci-dessous regroupent des centaines de pages de types et de symboles. Elles sont des portes d'entrée, pas des pages traduites. Les entrées « API » restent à décomposer en une ligne par page concrète (classe, structure, fonction, méthode, propriété, signal, énumération, macro, constante, etc.).

Aucun total de pages ni pourcentage de traduction n'est publié à ce stade : il faut d'abord extraire et figer les listes de pages des quatre espaces de documentation.

États utilisés :

- **Inventoriée** : source et version identifiées.
- **À décomposer** : index de namespace repéré, pages individuelles à extraire.
- **À traduire** : page source identifiée, traduction absente.
- **En cours** : traduction partielle.
- **À relire** : traduction complète en attente de vérification.
- **Traduit** : traduction intégrale comparée à la page source.
- **Bloqué** : source ou licence à clarifier.

## GLib — 2.91.0 (page d’accueil)

Les pages individuelles peuvent afficher une version différente. La page « Writing GLib Applications » consultée pour le chapitre 104 affiche 2.90.0.

- Namespace API : [GLib – 2.0](https://docs.gtk.org/glib/) — **À décomposer**.
- Dépôt source : [GNOME/glib](https://gitlab.gnome.org/GNOME/glib/) — **Inventorié**.
- Licence indiquée par l'index : LGPL-2.1-or-later — **À vérifier au niveau des fichiers**.

### Guides et pages thématiques repérés

- Building GLib — traduction intégrale au chapitre 107, à relire (page source : 2.91.0)
- Compiling GLib Applications — traduction française au chapitre 103, à relire
- Cross-compiling the GLib package — traduction intégrale au chapitre 105, à relire (page source : 2.91.0)
- Running GLib Applications — traduction intégrale au chapitre 106, à relire (page source : 2.91.0)
- Writing GLib Applications — traduction intégrale au chapitre 104, à relire (page source : 2.90.0)
- Support and Bug Reports — traduction intégrale au chapitre 108, à relire (page source : 2.91.0)
- GVariant Format Strings — traduction française au chapitre 109, à relire (page source : 2.91.0)
- GVariant Text Format — traduction française au chapitre 110, à relire (page source : 2.91.0)
- Character Set Conversions — traduction française au chapitre 111, à relire (page source : 2.90.0)
- Internationalization — traduction française au chapitre 112, à relire (page source : 2.91.0)
- String Utilities — À traduire
- Basic Types — À traduire
- Macros — À traduire
- Conversion Macros — À traduire
- Automatic Cleanup — À traduire
- Memory Allocation — À traduire
- Memory Slices — À traduire
- Error Reporting — À traduire
- Message Logging — À traduire
- Warnings and Assertions — À traduire
- File Utilities — À traduire
- Hostname Utilities — À traduire
- Miscellaneous Utilities — À traduire
- The Main Event Loop — Partiellement couvert par les chapitres existants ; comparaison intégrale à faire
- Reference Counting — À traduire
- Testing Framework — À traduire
- Atomic Operations — À traduire
- Bounds-checking Integer Arithmetic — À traduire
- Threads — À traduire
- Spawning Processes — À traduire
- Random Numbers — À traduire
- Numerical Definitions — À traduire
- Simple XML Subset Parser — À traduire
- Base64 Encoding — À traduire
- Commandline Option Parser — À traduire
- Data Structures — Partiellement couvert par le chapitre 101 ; comparaison intégrale à faire
- Keyed Data Lists and Datasets — À traduire
- Shell Utilities — À traduire
- GUuid — À traduire
- Unicode — À traduire
- Version Information — À traduire
- Deprecated Thread API — À traduire

Les états « partiellement couvert » ne sont pas comptés comme traductions terminées.

## GObject — 2.91.0

- Namespace API : [GObject – 2.0](https://docs.gtk.org/gobject/) — **À décomposer**.
- Dépôt source : [GNOME/glib](https://gitlab.gnome.org/GNOME/glib/) — **Inventorié**.
- Licence indiquée par l'index : LGPL-2.1-or-later — **À vérifier au niveau des fichiers**.

### Guides et pages thématiques repérés

- Type System Concepts — Partiellement couvert par les chapitres 94 à 96 ; comparaison intégrale à faire
- GObject Tutorial — À traduire
- Types — À traduire
- Signals — Partiellement couvert par les chapitres 98 et 99 ; comparaison intégrale à faire
- Floating References — À traduire
- Boxed Types — À traduire
- Enumeration Types — À traduire
- Generic Value Container — À traduire
- Value Collection — À traduire

Les chapitres 97 à 100 couvrent aussi des sujets ciblés, mais ne permettent pas de marquer ces pages sources entières comme traduites.

## GIO — 2.91.0

- Namespace API : [GIO – 2.0](https://docs.gtk.org/gio/) — **À décomposer**.
- Présentation : [Overview](https://docs.gtk.org/gio/overview.html) — **Traduction existante à comparer à la source complète**.
- Dépôt source : [GNOME/glib](https://gitlab.gnome.org/GNOME/glib/) — **Inventorié**.
- Licence indiquée par l'index : LGPL-2.1-or-later — **À vérifier au niveau des fichiers**.

### Pages thématiques repérées

- Overview — À relire
- File Attributes — À traduire
- TLS Overview — À traduire
- GIOError — À traduire
- Pollable Utility Functions — À traduire
- D-Bus Error Handling — À traduire
- D-Bus Introspection Data — À traduire
- D-Bus Name Owning — À traduire
- D-Bus Name Watching — À traduire
- D-Bus Utilities — À traduire
- GMenuModel Exporter — À traduire
- gnetworking.h — À traduire
- Migrating to GDBus — À traduire
- Migrating from GConf to GSettings — À traduire
- Migrating from GnomeVFS to GIO — À traduire
- Migrating from POSIX to GIO — À traduire
- GIOScheduler — À traduire
- Content Types — À traduire
- Classes Hierarchy — À traduire

La liste des classes, structures, énumérations, fonctions, macros et constantes de GIO doit être extraite intégralement depuis l'index API.

## GModule — 2.90.0 (page d'accueil)

- Namespace API : [GModule – 2.0](https://docs.gtk.org/gmodule/) — **À décomposer**.
- Guide : [Dynamic Loading of Modules](https://docs.gtk.org/gmodule/modules.html) — **À traduire**.
- Dépôt source : [GNOME/glib](https://gitlab.gnome.org/GNOME/glib/) — **Inventorié**.
- Licence indiquée par l'index : LGPL-2.1-or-later — **À vérifier au niveau des fichiers**.

Le chapitre 100 est un guide technique existant. Il ne remplace pas la traduction de la page « Dynamic Loading of Modules » ni celle de toutes les pages API.

## Manifeste API automatisé

Le script `scripts/gi_docgen_inventory.py` produit un fichier JSON par namespace et version à partir des index `index.json` générés par GI-DocGen. Les URL des pages sont volontairement laissées non résolues jusqu'à vérification sur le site publié.

Commande après génération des quatre index :

```sh
python scripts/gi_docgen_inventory.py --output-dir docs/gnome-51/inventaires/api \
  GLib-2.0/index.json GObject-2.0/index.json Gio-2.0/index.json GModule-2.0/index.json
```

Les symboles sont triés de manière stable et chaque entrée porte un état de résolution de page et de traduction. Les index fournis déterminent le nombre de symboles ; aucune URL ni page manquante n'est inventée.

## Pages API à extraire pour chaque namespace

L'extraction doit produire une entrée distincte pour chaque page réellement publiée par gi-docgen :

- classes et interfaces ;
- structures, unions et alias ;
- énumérations et bitfields ;
- domaines d'erreur ;
- callbacks ;
- fonctions et méthodes ;
- propriétés et signaux ;
- macros et constantes ;
- pages de hiérarchie et pages conceptuelles liées.

Les symboles dépréciés restent inventoriés : ils font partie de la documentation de la version cible et sont nécessaires à la compatibilité.

## Prochaine opération

Automatiser l'extraction des pages depuis les index gi-docgen 2.91.0 de GLib, GObject, GIO et GModule, enregistrer leurs URL canoniques et produire un manifeste structuré. Ensuite seulement, affecter un état individuel à chaque page et commencer les traductions intégrales par petits lots contrôlables.
