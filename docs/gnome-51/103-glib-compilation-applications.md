# Compiler des applications GLib

> **Source :** [Compiling GLib Applications](https://docs.gtk.org/glib/compiling.html)  
> **Namespace API :** GLib 2.0  
> **Version de bibliothèque affichée sur la page source :** 2.91.0  
> **Générateur :** gi-docgen 2026.1  
> **État :** traduction intégrale de la page source, à relire techniquement  
> **Licence indiquée par l’espace documentaire GLib :** LGPL-2.1-or-later ; vérifier la notice applicable au fichier source avant redistribution.

## Trouver les en-têtes et les bibliothèques

Pour compiler une application qui utilise GLib, il faut indiquer au compilateur où trouver les fichiers d'en-tête GLib et les bibliothèques. L'utilitaire `pkg-config` permet d'obtenir ces options.

La session de terminal interactive suivante montre comment utiliser `pkg-config`. Les résultats affichés sur votre système peuvent être différents :

```sh
$ pkg-config --cflags glib-2.0
-I/usr/include/glib-2.0 -I/usr/lib/glib-2.0/include
$ pkg-config --libs glib-2.0
-L/usr/lib -lm -lglib-2.0
```

Consultez le site de [pkg-config](https://www.freedesktop.org/wiki/Software/pkg-config/) pour plus d'informations sur cet utilitaire.

Si votre application utilise des fonctionnalités de GObject, elle doit être compilée et liée avec les options renvoyées par cette commande :

```sh
$ pkg-config --cflags --libs gobject-2.0
```

Si votre application utilise des modules, elle doit être compilée et liée avec les options renvoyées par l'une des commandes `pkg-config` suivantes :

```sh
$ pkg-config --cflags --libs gmodule-no-export-2.0
$ pkg-config --cflags --libs gmodule-2.0
```

La différence entre les deux est que `gmodule-2.0` ajoute `--export-dynamic` aux options de l'éditeur de liens, ce qui n'est souvent pas nécessaire.

## Compiler simplement avec le shell

La méthode la plus simple pour compiler un programme consiste à utiliser la substitution de commande du shell avec des accents graves. Lorsqu'une commande est entourée d'accents graves (et non de guillemets simples), sa sortie est substituée dans la ligne de commande avant l'exécution.

Pour compiler un programme GLib « Hello, World », exécutez :

```sh
cc `pkg-config --cflags glib-2.0` hello.c -o hello `pkg-config --libs glib-2.0`
```

## Avertissements relatifs aux fonctions obsolètes

Les fonctions GLib obsolètes sont annotées afin que le compilateur émette un avertissement lorsqu'elles sont utilisées. Avec GCC, par exemple, l'option `-Wdeprecated-declarations` permet d'activer ces avertissements.

Si ces avertissements posent problème, ils peuvent être désactivés en définissant le symbole du préprocesseur `GLIB_DISABLE_DEPRECATION_WARNINGS`, par exemple avec l'option de ligne de commande :

```sh
-DGLIB_DISABLE_DEPRECATION_WARNINGS
```

Les annotations de dépréciation de GLib sont versionnées. En définissant les macros `GLIB_VERSION_MIN_REQUIRED` et `GLIB_VERSION_MAX_ALLOWED`, vous pouvez préciser l'intervalle des versions de GLib dont vous souhaitez utiliser l'API. Les API dépréciées avant cet intervalle ou introduites après celui-ci déclencheront des avertissements du compilateur.

Depuis GLib 2.62, l'ancien mécanisme de dépréciation qui masquait entièrement les interfaces obsolètes au compilateur au moyen du symbole du préprocesseur `G_DISABLE_DEPRECATED` a été supprimé. Toutes les dépréciations sont désormais gérées par le mécanisme de version décrit ci-dessus.

## Inclure les en-têtes

La méthode recommandée pour utiliser GLib a toujours été de n'inclure que les en-têtes de premier niveau :

- `glib.h`
- `glib-object.h`
- `gio.h`

Depuis GLib 2.32, cette règle est appliquée : l'inclusion directe d'en-têtes individuels provoque une erreur.

Il existe toutefois quelques exceptions. Les en-têtes suivants doivent être inclus séparément :

- `gmodule.h`
- `glib-unix.h`
- `glib/gi18n-lib.h` ou `glib/gi18n.h` — voir la section consacrée à l'[internationalisation](https://docs.gtk.org/glib/i18n.html).
- `glib/gprintf.h` et `glib/gstdio.h` — ces en-têtes évitent d'inclure l'ensemble de `stdio`.

## Notes de traduction

Les noms de commandes, options, macros, bibliothèques, fichiers d'en-tête et symboles API sont conservés sans traduction. Les chemins d'inclusion et les commandes sont reproduits tels que dans la source.

Cette page correspond à la page « Compiling GLib Applications » et ne remplace pas les pages voisines consacrées à la construction de GLib, à la compilation croisée, à l'exécution ou à l'écriture d'applications GLib.
