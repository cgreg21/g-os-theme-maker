# Exécuter et déboguer des applications GLib

> Traduction intégrale de la page officielle « Running GLib Applications ».
> Espace API : GLib 2.0. Version de bibliothèque affichée sur cette page : **2.91.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice du fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/running.html

Ce chapitre traduit le contenu de la page source. Les noms des variables d’environnement, les commandes, les fonctions et les identifiants techniques restent inchangés.

## Variables d’environnement

Le comportement à l’exécution des applications GLib peut être influencé par plusieurs variables d’environnement.

### Variables standard

GLib lit les variables d’environnement standard telles que `LANG`, `PATH`, `HOME`, `TMPDIR`, `TZ` et `LOGNAME`.

### Répertoires XDG

GLib consulte les variables d’environnement `XDG_DATA_HOME`, `XDG_DATA_DIRS`, `XDG_CONFIG_HOME`, `XDG_CONFIG_DIRS`, `XDG_CACHE_HOME` et `XDG_RUNTIME_DIR` pour déterminer les différents répertoires XDG. Pour plus d’informations, consultez la [spécification XDG basedir](https://specifications.freedesktop.org/basedir-spec/latest/).

### `G_FILENAME_ENCODING`

Cette variable d’environnement peut être définie avec une liste de noms de jeux de caractères séparés par des virgules. GLib suppose que les noms de fichiers sont encodés dans le premier jeu de caractères de cette liste plutôt qu’en UTF-8. Le jeton spécial `locale` peut être utilisé pour désigner le jeu de caractères de la locale courante.

### `G_BROKEN_FILENAMES`

Si cette variable d’environnement est définie, GLib suppose que les noms de fichiers utilisent l’encodage de la locale plutôt que l’UTF-8. `G_FILENAME_ENCODING` est prioritaire sur `G_BROKEN_FILENAMES`.

### `G_MESSAGES_PREFIXED`

Cette variable contient une liste de niveaux de journalisation pour lesquels les messages doivent être préfixés par le nom du programme et le PID de l’application. Par défaut, tous les messages sont préfixés à l’exception de `G_LOG_LEVEL_MESSAGE` et `G_LOG_LEVEL_INFO`.

Les valeurs possibles sont `error`, `warning`, `critical`, `message`, `info` et `debug`. Les valeurs spéciales `all` et `help` sont également acceptées.

Cette variable d’environnement n’affecte que le gestionnaire de journalisation par défaut, `g_log_default_handler()`.

### `G_MESSAGES_DEBUG`

Cette variable contient une liste de domaines de journalisation, séparés par des espaces, pour lesquels les messages d’information et de débogage doivent être affichés. Par défaut, ces messages ne sont pas affichés. La valeur spéciale `all` peut également être utilisée.

Cette variable d’environnement n’affecte que le gestionnaire de journalisation par défaut, `g_log_default_handler()`.

### `G_DEBUG`

Cette variable d’environnement peut recevoir une liste d’options de débogage qui amènent GLib à afficher différents types d’informations de diagnostic.

- `fatal-warnings` : provoque l’arrêt du programme au premier appel à `g_warning()` ou `g_critical()`. L’utilisation de cette option n’est pas recommandée en dehors du débogage.
- `fatal-criticals` : provoque l’arrêt du programme au premier appel à `g_critical()`. Cette option peut être utile pour le débogage et les tests.
- `gc-friendly` : les zones mémoire nouvellement allouées qui ne sont pas directement initialisées, ainsi que celles qui sont libérées, sont remises à zéro. Cela permet aux vérificateurs mémoire et aux outils similaires fondés sur des algorithmes comparables à Boehm GC de produire des résultats plus précis.
- `resident-modules` : tous les modules chargés par GModule restent résidents. Cette option peut aider à détecter les fuites mémoire dans les modules qui sont ensuite déchargés ; elle peut toutefois masquer les bogues dans lesquels du code est utilisé après le déchargement normal du module.
- `bind-now-modules` : tous les modules chargés par GModule lient leurs symboles au moment du chargement, même lorsque le code utilise `G_MODULE_BIND_LAZY`.

La valeur spéciale `all` active toutes les options de débogage. La valeur `help` affiche toutes les options disponibles.

### `G_SLICE`

Cette variable d’environnement permettait de reconfigurer l’allocateur mémoire GSlice. Depuis GLib 2.76, GSlice utilise en interne l’implémentation système de `malloc()` ; cette variable est donc ignorée.

### `G_RANDOM_VERSION`

Si cette variable d’environnement vaut `2.0`, GLib utilise les anciens algorithmes d’initialisation et de génération de nombres pseudo-aléatoires de GLib 2.0, à la place des algorithmes plus récents et de meilleure qualité.

Ne définissez cette variable que si vous devez reproduire exactement des séquences de nombres générées avec GLib 2.0.

### `LIBCHARSET_ALIAS_DIR`

Cette variable permet de spécifier un emplacement non standard pour le fichier `charset.aliases`, utilisé par les routines de conversion de jeux de caractères. Par défaut, le fichier se trouve dans le répertoire `libdir` défini lors de la compilation.

### `TZDIR`

Cette variable permet de spécifier un emplacement non standard pour les données de fuseaux horaires utilisées par l’API `GDateTime`. Par défaut, ces données se trouvent sous `/usr/share/zoneinfo`.

Pour plus d’informations, consultez également la page de manuel `tzset`.

### `G_ENABLE_DIAGNOSTIC`

Si cette variable reçoit une valeur différente de zéro, elle active les messages de diagnostic, par exemple les avertissements de dépréciation concernant les propriétés et les signaux GObject.

### `G_DEBUGGER`

Sous Windows, si cette variable contient une chaîne non vide, GLib tente d’interpréter son contenu comme une ligne de commande de débogueur et de lancer celui-ci en cas de plantage du processus.

La ligne de commande du débogueur doit contenir les jetons de substitution `%p` et `%e`. GLib les remplace respectivement par l’identifiant du processus et par un handle d’événement que le débogueur doit signaler pour indiquer à GLib qu’il s’est correctement attaché au processus.

Si `%e` est absent, ou si le débogueur ne peut pas signaler les événements, GLib reprend l’exécution après 60 secondes. Si `%p` est absent, le débogueur ne peut pas savoir à quel processus s’attacher et GLib reprend également l’exécution après 60 secondes.

Même lorsque `G_DEBUGGER` n’est pas définie, GLib tente d’afficher dans `stderr` des informations élémentaires sur l’exception, notamment son code et son adresse. Par défaut, une nouvelle console est allouée au débogueur.

Définissez la variable `G_DEBUGGER_OLD_CONSOLE` avec une chaîne non vide pour que le débogueur hérite de la console du processus qui a planté. Ce réglage est normalement utilisé uniquement par la suite de tests de GLib.

Le gestionnaire d’exceptions est conçu pour rester aussi simple que possible afin de réduire le risque d’appeler des fonctions défectueuses ou d’exécuter du code bogué, ce qui pourrait provoquer des exceptions récursives. Il ne dispose donc pas de la plupart des fonctionnalités que l’on attendrait d’un débogueur GLib.

En particulier, il ne prend pas en charge Unicode. Il est donc fortement recommandé de n’utiliser que des caractères ASCII dans `G_DEBUGGER`. Consultez également `G_VEH_CATCH`.

### `G_VEH_CATCH`

La capture de certaines exceptions peut casser le programme : sous Windows, les exceptions sont parfois utilisées pour contrôler le flux d’exécution ou à d’autres fins qui ne signalent pas un plantage.

La variable d’environnement `G_VEH_CATCH` étend le mécanisme Vectored Exception Handling sous Windows (voir `G_DEBUGGER`) afin de permettre à GLib de capturer davantage d’exceptions.

Définissez cette variable avec une liste, séparée par des virgules, de codes d’exception hexadécimaux qui doivent également être capturés.

Par défaut, GLib ne capture que les exceptions Access Violation, Stack Overflow et Illegal Instruction.

## Locale

Plusieurs interfaces de GLib dépendent de la locale courante dans laquelle s’exécute l’application. Par conséquent, la plupart des applications qui utilisent GLib devraient appeler `setlocale (LC_ALL, "")` afin de configurer la locale courante.

Sous Windows, dans un programme C, plusieurs notions de locale coexistent et ne sont pas nécessairement synchronisées.

D’une part, il existe la page de codes ANSI par défaut du système. Elle détermine l’encodage utilisé pour les noms de fichiers manipulés par les fonctions de la bibliothèque C et par l’API Win32. Il s’agit ici des fonctions dites « étroites », qui acceptent des pointeurs de caractères, et non des fonctions « larges ».

D’autre part, il existe la locale courante de la bibliothèque C. Le jeu de caractères (page de codes) qu’elle utilise n’est pas nécessairement identique à la page de codes ANSI par défaut du système. Les chaînes utilisant ce jeu de caractères sont renvoyées par des fonctions telles que `strftime()`.

## Débogage avec GDB

GLib fournit un ensemble de macros Python pour le débogueur GDB. Ces macros facilitent le débogage des applications écrites avec GLib.

Pour les utiliser, GLib doit être installé dans le même préfixe que GDB, afin que les fichiers Python chargés automatiquement par GDB soient installés à l’emplacement où GDB peut les trouver.

Vous pouvez vérifier que GDB a correctement détecté les scripts GLib en exécutant la commande suivante dans une session GDB :

```text
(gdb) info auto-load python-scripts
Loaded  Script
Yes     /usr/share/gdb/auto-load/usr/lib/x86_64-linux-gnu/libglib-2.0.so.0.7800.0-gdb.py
Yes     /usr/share/gdb/auto-load/usr/lib/x86_64-linux-gnu/libgobject-2.0.so.0.7800.0-gdb.py
```

Les numéros de version et les chemins peuvent varier selon la distribution du système d’exploitation. Si les entrées correspondant à libglib et libgobject apparaissent, les scripts GDB devraient fonctionner.

Les macros Python de GLib apportent les fonctionnalités suivantes lors du débogage d’applications GLib :

1. Affichage lisible des types GLib.
2. Parcours des listes à l’aide de la commande `gforeach`.
3. Enrichissement des traces de pile.

### 1. Affichage lisible des types GLib

L’affichage lisible des types GLib fonctionne généralement sans configuration particulière.

Par exemple, l’affichage d’une table de hachage dont les clés sont des chaînes produit un résultat de la forme suivante :

```text
(gdb) print my_string_hash_variable
$1 = 0x5555556d9660 = {
  [0x7ffff76f6592 "GdkWaylandPopup"] = 0x555555768a50,
  [0x7ffff76e67e8 "GtkStyleProvider"] = 0x5555557a19c0,
  [0x7ffff7db7151 "GHttpProxy"] = 0x5555556f5bc0
}
```

L’affichage d’une table de hachage dont les clés sont des pointeurs produit un résultat de la forme suivante :

```text
(gdb) print my_pointer_hash_variable
$2 = 0x5555556dcb50 = {
  [0x555555b59ec0] = 0x555555b59770,
  [0x555555c79f80] = 0x555555c86f40
}
```

L’affichage d’une liste produit un résultat de la forme suivante :

```text
(gdb) p my_appname_list
$3 = 0x55c4582deef0 = {0x7f16ab85dc90, 0x7f16abb02700, 0x7f16a80066e0}
```

Il n’est pas possible de décoder et d’afficher les entrées sous forme de chaînes, même si la liste contient des chaînes, car GLib stocke en interne les éléments de la liste sous forme de `gpointer`. La commande `gforeach` permet toutefois d’obtenir ce résultat.

### 2. Parcourir les listes avec la commande `gforeach`

La commande `gforeach` permet d’appliquer une commande à chaque élément d’une liste (`GList` ou `GSList`). Il est également possible de convertir les `gpointer` vers le type souhaité.

Par exemple, pour afficher toutes les chaînes d’une liste de chaînes nommée `my_appname_list`, exécutez :

```text
(gdb) gforeach appname in my_appname_list: print (gchar*) $appname
$4 = (gchar *) 0x7f16ab85dc90 "Boxes"
$5 = (gchar *) 0x7f16abb02700 "GNOME Application Platform version 45"
$6 = (gchar *) 0x7f16a80066e0 "Firefox ESR"
```

Vous pouvez également appeler des fonctions sur chaque entrée de la liste, comme dans l’exemple suivant :

```text
(gdb) gforeach appname in my_appname_list: call (int) strlen($appname)
$7 = 5
$8 = 37
$9 = 11
```

### 3. Enrichissement des traces de pile

Les traces de pile sont enrichies avec les noms des types GLib et des signaux.

Par exemple, dans la trace suivante, on peut déduire que la fonction de rappel `gs_updates_page_button_refresh_cb ()` a été appelée lorsqu’un bouton a été cliqué : la décoration de type `GtkButton` identifie le bouton et la décoration du signal `clicked` indique le clic.

```text
#0  gs_updates_page_button_refresh_cb (widget=0x5602f986b670 [GtkButton], self=0x5602f93aeb80 [GsUpdatesPage]) at ../src/gs-updates-page.c:826
#1  0x00007f09da7651de in <emit signal 'clicked' on instance 0x5602f986b670 [GtkButton]> (instance=0x5602f986b670, signal_id=158, detail=0) at ../gobject/gsignal.c:3675
#2  0x00007f09da747bad in g_cclosure_marshal_VOID__VOIDv (closure=0x5602f986c6a0, return_value=0x0, instance=0x5602f986b670, ...)
    at ../gobject/gmarshal.c:165
…
#20 0x00007f09da52c250 in g_application_run (application=0x5602f9068ae0 [GsApplication], argc=1, argv=0x7ffcfb3bb468) at ../gio/gapplication.c:2577
#21 0x00005602f8b53ccd in main (argc=1, argv=0x7ffcfb3bb468) at ../src/gs-main.c:49
```

Voici la même trace sans les décorations GLib, qui est beaucoup moins utile :

```text
#0  gs_updates_page_button_refresh_cb (widget=0x5602f986b670, self=0x5602f93aeb80) at ../src/gs-updates-page.c:826
#1  0x00007f09da747bad in g_cclosure_marshal_VOID__VOIDv (closure=0x5602f986c6a0, return_value=0x0, instance=0x5602f986b670, ...)
    at ../gobject/gmarshal.c:165
…
#20 0x00007f09da52c250 in g_application_run (application=0x5602f9068ae0, argc=1, argv=0x7ffcfb3bb468) at ../gio/gapplication.c:2577
#21 0x00005602f8b53ccd in main (argc=1, argv=0x7ffcfb3bb468) at ../src/gs-main.c:49
```

## SystemTap

SystemTap est un outil d’analyse dynamique de l’ensemble du système. GLib fournit un fichier `libglib-2.0.so.*.stp` qui définit un ensemble de points de sondage auxquels vous pouvez vous connecter avec vos propres scripts SystemTap.

Consultez également les fichiers `libglib-2.0.so.*.stp`, `libgobject-2.0.so.*.stp` et `libgio-2.0.so.*.stp`, qui se trouvent dans le répertoire partagé des scripts SystemTap.

## Statistiques mémoire

La fonction `g_mem_profile()` affiche un récapitulatif de l’utilisation mémoire de `g_malloc()`, à condition que le profilage mémoire ait été activé au démarrage en appelant :

```c
g_mem_set_vtable (glib_mem_profiler_table);
```

Si GLib a été configuré avec la prise en charge complète du débogage, la fonction `g_slice_debug_tree_statistics()` peut être appelée depuis un débogueur pour afficher des détails sur l’utilisation mémoire de l’allocateur de tranches.

## Notes de traduction

- Les noms des variables d’environnement, des niveaux de journalisation, des fonctions et des commandes sont conservés à l’identique.
- « Pretty printing » est rendu par « affichage lisible » ; il s’agit de la présentation structurée des objets dans GDB, et non de la simple mise en forme du code.
- La page source consultée affiche GLib 2.91.0 ; cette version est relevée au niveau de la page et ne doit pas être déduite des autres pages du namespace.
