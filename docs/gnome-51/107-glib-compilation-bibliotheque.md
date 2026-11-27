# Compiler GLib

> Traduction intégrale de la page officielle « Building GLib ».
> Espace API : GLib 2.0. Version de bibliothèque affichée sur cette page : **2.91.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice du fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/building.html

Les commandes, options Meson, noms de bibliothèques et identifiants techniques sont conservés à l’identique. Les prérequis mentionnés ci-dessous reflètent le contenu de la page officielle consultée ; vérifiez également les exigences de la version de GLib que vous compilez.

## Procédure de compilation

GLib utilise le système de compilation Meson. La séquence habituelle pour compiler et installer la bibliothèque GLib est donc la suivante :

```sh
meson setup _build
meson compile -C _build
meson install -C _build
```

Sous FreeBSD, la configuration nécessite une procédure un peu plus complexe :

```sh
env CPPFLAGS="-I/usr/local/include" LDFLAGS="-L/usr/local/lib -Wl,--disable-new-dtags" \
  meson setup \
  -Dxattr=false \
  -Dinstalled_tests=true \
  _build
meson compile -C _build
```

Les options standard fournies par Meson peuvent être transmises à la commande `meson`. Consultez la documentation Meson ou exécutez la commande suivante :

```sh
meson configure --help
```

pour obtenir des informations sur les options standard.

GLib est compilée avec l’optimisation d’alias strict désactivée. Il est fortement recommandé de ne pas la réactiver en surchargeant les options du compilateur : GLib n’a pas été testée avec l’alias strict et son bon fonctionnement ne peut pas être garanti dans cette configuration.

## Dépendances

Avant de compiler la bibliothèque GLib, vous devez installer plusieurs outils et bibliothèques sur votre système. Que vous compiliez depuis une archive de publication ou depuis un clone du dépôt Git de GLib, vous aurez besoin d’une chaîne d’outils C conforme, de Meson et de pkg-config.

- **`pkg-config`** est un outil qui suit les options de compilation nécessaires aux bibliothèques utilisées par GLib. Pour chaque bibliothèque, un petit fichier texte `.pc` est installé dans un emplacement standard. Il contient les options de compilation requises ainsi que des informations sur le numéro de version.

Une compilation UNIX de GLib nécessite un système implémentant au minimum la version initiale de POSIX, publiée en 1990. En plus de cette exigence, GLib dépend d’autres bibliothèques.

### Conversion des jeux de caractères

- **GNU libiconv** est nécessaire pour compiler GLib si le système ne fournit pas la fonction `iconv()`, qui permet de convertir les encodages de caractères. La plupart des systèmes modernes disposent de `iconv()`, mais de nombreux systèmes plus anciens n’ont aucune implémentation. Sur ces systèmes, vous devez installer la bibliothèque libiconv, disponible à l’adresse http://www.gnu.org/software/libiconv.

Si votre système possède une implémentation de `iconv()`, mais que vous souhaitez utiliser libiconv à la place, installez cette dernière dans le chemin de recherche par défaut des en-têtes et bibliothèques du compilateur, par exemple dans `/usr/local/`. Le fichier `iconv.h` installé par libiconv masque l’implémentation système d’iconv. Meson détecte alors cette situation, considère que l’iconv système n’est pas utilisable et que la bibliothèque externe est obligatoire ; il force automatiquement son utilisation.

Si vous utilisez l’implémentation native d’iconv sur Solaris plutôt que libiconv, vous devez installer les convertisseurs entre les encodages des locales et UTF-8. Le paquet `SUNWuiu8` est indispensable au minimum. Il est également recommandé d’installer les paquets `SUNWciu8`, `SUNWhiu8`, `SUNWjiu8` et `SUNWkiu8`.

L’implémentation native d’iconv sur Compaq Tru64 ne prend pas en charge UTF-8. Vous devez donc utiliser GNU libiconv. Lorsque vous utilisez GNU libiconv avec GLib, vous devez également utiliser GNU libiconv avec GNU gettext. Cela peut aussi s’appliquer à des systèmes d’exploitation apparentés.

### Python

Python 3.5 ou une version ultérieure est requis. Le Python système doit respecter la PEP 394. Sous FreeBSD, cela signifie que le port `lang/python3` doit être installé.

### Traduction des messages

La bibliothèque **libintl**, fournie par le paquet GNU gettext, est nécessaire si le système ne possède pas la fonctionnalité `gettext()` permettant de gérer les bases de données de traduction des messages.

### Threads

Une implémentation des threads est nécessaire. La prise en charge des threads dans GLib peut reposer sur les threads POSIX ou sur les threads Win32.

### Expressions régulières

GRegex utilise la bibliothèque PCRE pour la recherche par expressions régulières. La version système de PCRE est utilisée lorsqu’elle est disponible. Si elle ne l’est pas — ce qui est notamment le cas sous Android — un sous-projet de remplacement est utilisé.

### Attributs étendus

La prise en charge facultative des attributs étendus dans GIO nécessite la famille de fonctions `getxattr()`. Ces fonctions peuvent être fournies par la bibliothèque C ou par la bibliothèque autonome libattr.

Pour compiler GLib sans prise en charge des attributs étendus, utilisez l’option :

```sh
-Dxattr=false
```

### SELinux

La prise en charge facultative de SELinux dans GIO nécessite libselinux. Pour compiler GLib sans cette prise en charge, utilisez :

```sh
-Dselinux=disabled
```

### DTrace

La prise en charge facultative de DTrace nécessite l’en-tête `sys/sdt.h`, fourni par SystemTap sous Linux.

Pour compiler GLib sans prise en charge de DTrace, utilisez :

```sh
-Ddtrace=false
```

### SystemTap

La prise en charge facultative de SystemTap peut être désactivée avec l’option :

```sh
-Dsystemtap=false
```

Vous pouvez également contrôler l’emplacement dans lequel GLib installe les sondes SystemTap à l’aide de l’option :

```sh
-Dtapset_install_dir=DIR
```

### GObject Introspection et documentation

**gobject-introspection** est nécessaire pour générer les données d’introspection consommées par d’autres projets et pour générer la documentation GLib avec **gi-docgen**.

Il existe un cycle de dépendance entre GLib et gobject-introspection. Pour le résoudre, procédez en deux phases :

1. Compilez d’abord GLib avec l’introspection désactivée, à l’aide de `-Dintrospection=disabled`.
2. Compilez gobject-introspection en utilisant cette copie de GLib.
3. Recompilez GLib en utilisant la nouvelle installation de gobject-introspection, avec `-Dintrospection=enabled`.

La documentation de l’API GLib peut être construite pendant cette seconde compilation si l’option `-Ddocumentation=true` est également définie.

## Options de configuration supplémentaires

En plus des options standard, les options suivantes sont prises en charge lors de la configuration de la bibliothèque GLib.

### `--buildtype`

Il s’agit d’une option standard de Meson qui définit le niveau de débogage et d’optimisation à activer.

Si le type de compilation est `debug`, la macro `G_ENABLE_DEBUG` est définie et GLib est compilée avec du code de débogage supplémentaire. Vous pouvez remplacer ce comportement à l’aide de l’option `-Dglib_debug`.

### `-Dforce_posix_threads=true`

Normalement, Meson détermine automatiquement l’implémentation des threads à utiliser. Cette option force l’utilisation des threads POSIX, même si la plateforme fournit une autre API de threads, comme c’est le cas sous Windows.

### `-Dbsymbolic_functions=false` et `-Dbsymbolic_functions=true`

Par défaut, GLib utilise l’option de l’éditeur de liens `-Bsymbolic-functions` afin d’éviter les sauts PLT à l’intérieur de la bibliothèque.

Cette option a toutefois un effet secondaire : il n’est alors plus possible de remplacer les utilisations internes des fonctions GLib avec `LD_PRELOAD`. Dans certaines situations, il peut donc être pertinent de désactiver cette fonctionnalité. L’option `-Dbsymbolic_functions=false` permet de le faire.

### `-Ddocumentation=false` et `-Ddocumentation=true`

Par défaut, GLib ne construit pas la documentation de la bibliothèque et de ses outils. Cette option permet d’activer sa génération.

### `-Dman-pages=disabled` et `-Dman-pages=enabled`

Par défaut, GLib détecte si `rst2man` et les feuilles de style DocBook nécessaires sont installés. Si c’est le cas, ces outils sont utilisés pour générer les pages de manuel incluses à partir des sources reStructuredText.

Ces options permettent de contrôler explicitement la génération et l’utilisation des pages de manuel.

### `-Dxattr=false` et `-Dxattr=true`

Par défaut, GLib détecte si la famille de fonctions `getxattr()` est disponible. Si c’est le cas, la prise en charge des attributs étendus est intégrée à GIO.

Ces options permettent de contrôler explicitement si cette prise en charge doit être incluse. `getxattr()` et les fonctions associées peuvent être fournies par glibc ou par la bibliothèque autonome libattr.

### `-Dselinux=auto`, `-Dselinux=enabled` et `-Dselinux=disabled`

Par défaut, GLib détecte si libselinux est disponible et, si c’est le cas, inclut la prise en charge de SELinux dans GIO.

Ces options permettent de contrôler explicitement l’activation de cette prise en charge.

### `-Ddtrace=false` et `-Ddtrace=true`

Par défaut, GLib détecte si la prise en charge de DTrace est disponible et l’utilise lorsqu’elle l’est.

Ces options permettent de contrôler explicitement l’intégration de DTrace dans la compilation.

### `-Dsystemtap=false` et `-Dsystemtap=true`

Cette option nécessite la prise en charge de DTrace. Si celle-ci est disponible, GLib vérifie également la présence de SystemTap.

### `-Db_coverage=true` et `-Db_coverage=false`

Cette option active ou désactive la génération de rapports de couverture des tests GLib.

Elle nécessite l’interface lcov de gcov, issue du Linux Test Project. Pour générer un rapport de couverture, exécutez :

```sh
ninja coverage-html
```

Le rapport est placé dans le répertoire `meson-logs`.

## Notes de traduction et de version

- Les options Meson, noms de paquets, fonctions, macros, variables d’environnement et commandes restent inchangés.
- La page officielle consultée affiche GLib 2.91.0 et gi-docgen 2026.1.
- Les prérequis historiques explicitement énoncés par la source, notamment Python 3.5 ou ultérieur, sont traduits fidèlement. Ils ne constituent pas une recommandation de choisir une version ancienne de Python pour un nouveau système.
- Les options de configuration décrites sont celles de la page source. Pour une compilation reproductible, vérifiez les options réellement exposées par la version de GLib visée et par Meson installé.
