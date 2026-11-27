# GLib 2.91 : boucle principale d’événements

*Traduction française de la page officielle « The Main Event Loop » — GLib 2.91.0, API 2.0.*

Source : [GLib — The Main Event Loop](https://docs.gtk.org/glib/main-loop.html). Documentation générée par gi-docgen à partir du projet GLib. La page source indique la version de bibliothèque 2.91.0. Vérifier les notices et la licence du fichier source dans le dépôt amont avant toute redistribution de cette traduction.

## La boucle principale d’événements

La boucle principale gère l’ensemble des sources d’événements disponibles pour les applications GLib et GTK. Ces événements peuvent provenir de nombreux types de sources : des descripteurs de fichiers (fichiers ordinaires, tubes ou sockets), des temporisations, ou d’autres sources.

De nouveaux types de sources d’événements peuvent être ajoutés à l’aide de `g_source_attach()`.

Pour permettre la gestion de plusieurs ensembles indépendants de sources dans différents threads, chaque source est associée à un `GMainContext`. Un `GMainContext` ne peut s’exécuter que dans un seul thread à la fois, mais des sources peuvent lui être ajoutées ou retirées depuis d’autres threads. Toutes les fonctions qui opèrent sur un `GMainContext` ou sur un `GSource` intégré sont thread-safe.

Chaque source d’événements reçoit une priorité. La priorité par défaut, `G_PRIORITY_DEFAULT`, vaut 0. Les valeurs négatives indiquent une priorité plus élevée ; les valeurs positives, une priorité plus faible. Les événements issus de sources de priorité élevée sont toujours traités avant ceux des sources de priorité inférieure.

Il est également possible d’ajouter des fonctions d’inactivité (*idle functions*) et de leur attribuer une priorité. Elles sont exécutées lorsqu’aucun événement prêt à être traité ne possède une priorité supérieure.

Le type de données `GMainLoop` représente une boucle principale d’événements. Une boucle est créée avec `g_main_loop_new()`. Après l’ajout des sources d’événements initiales, l’application appelle `g_main_loop_run()`. Cette fonction vérifie continuellement les nouvelles occurrences provenant des différentes sources et les distribue aux gestionnaires concernés.

Enfin, le traitement d’un événement provenant de l’une des sources peut entraîner l’appel de `g_main_loop_quit()`, qui met fin à la boucle. L’appel à `g_main_loop_run()` retourne alors.

Il est possible de créer récursivement de nouvelles instances de `GMainLoop`. Cette technique est souvent utilisée dans les applications GTK lors de l’affichage de boîtes de dialogue modales. Il faut noter que les sources d’événements sont associées à un `GMainContext` précis : toutes les boucles principales associées à ce contexte examineront et distribueront ces sources.

Certaines bibliothèques proposent des fonctions enveloppes pour une partie de ces opérations, par exemple `gtk_main()`, `gtk_main_quit()` et `gtk_events_pending()`.

## Création de nouveaux types de sources

L’une des caractéristiques particulières de `GMainLoop` est la possibilité de créer et d’utiliser de nouveaux types de sources d’événements, en complément du type intégré. Un nouveau type de source sert notamment à gérer les événements GDK.

Un nouveau type de source est créé en dérivant de la structure `GSource`. La structure du type dérivé doit placer `GSource` comme premier membre, puis ajouter les autres membres propres à ce nouveau type.

Pour créer une instance de ce type, il faut appeler `g_source_new()`, en lui transmettant la taille de la structure dérivée et une table de fonctions. Ces fonctions, regroupées dans `GSourceFuncs`, déterminent le comportement du nouveau type de source.

Les nouveaux types de sources interagissent principalement avec le contexte principal de deux façons :

- leur fonction `prepare`, dans `GSourceFuncs`, peut définir un délai maximal pendant lequel la boucle principale peut attendre avant de vérifier à nouveau la source ;
- la source peut ajouter des descripteurs de fichiers à l’ensemble surveillé par le contexte principal au moyen de `g_source_add_poll()`.

Ces deux mécanismes peuvent être utilisés séparément ou conjointement.

## Personnalisation d’une itération de la boucle principale

Une seule itération d’un `GMainContext` peut être exécutée avec `g_main_context_iteration()`.

Dans certains cas, il est nécessaire de contrôler plus précisément le fonctionnement de la boucle principale, par exemple pour intégrer un `GMainLoop` à une boucle d’événements externe. Il est alors possible d’appeler directement les fonctions qui composent une itération de `g_main_context_iteration()` :

- `g_main_context_prepare()` ;
- `g_main_context_query()` ;
- `g_main_context_check()` ;
- `g_main_context_dispatch()`.

Ces fonctions permettent de séparer la préparation des sources, l’identification des descripteurs à surveiller, la vérification des événements prêts et leur distribution.

## État d’un contexte principal

Le fonctionnement de ces fonctions peut être représenté par un diagramme d’états. La documentation amont accompagne cette section d’une illustration décrivant les transitions du contexte principal.

Sous Unix, la boucle principale GLib est incompatible avec `fork()`. Tout programme qui utilise cette boucle doit, dans le processus enfant, appeler `exec()` ou `exit()` ; il ne doit pas revenir dans la boucle principale après le `fork()`.

## Gestion mémoire des sources

Il existe deux possibilités pour gérer la mémoire des données utilisateur transmises à un `GSource`, afin qu’elles soient passées à la fonction de rappel lors de son invocation.

Ces données sont fournies notamment aux fonctions `g_timeout_add()`, `g_timeout_add_full()`, `g_idle_add()` et, plus généralement, à `g_source_set_callback()`. Il s’agit souvent d’un objet qui possède la fonction de rappel associée à une temporisation ou à une fonction d’inactivité, par exemple un widget ou une implémentation de protocole réseau.

Dans de nombreux cas, invoquer la fonction de rappel après la destruction de l’objet propriétaire constitue une erreur : cela peut entraîner l’utilisation d’une zone mémoire déjà libérée.

### Première méthode : supprimer explicitement la source

La première méthode, qui est la méthode recommandée, consiste à conserver l’identifiant de source renvoyé par des fonctions telles que `g_timeout_add()` ou `g_source_attach()`.

Lorsque l’objet propriétaire est finalisé, il faut supprimer explicitement cette source du contexte principal avec `g_source_remove()`. Cela garantit que la fonction de rappel ne pourra être invoquée que tant que l’objet est encore vivant.

### Deuxième méthode : conserver une référence forte

La seconde méthode consiste à conserver une référence forte vers l’objet dans la fonction de rappel, puis à libérer cette référence dans la fonction `GDestroyNotify`.

L’objet reste ainsi vivant jusqu’à la finalisation de la source. Cette finalisation intervient nécessairement après sa dernière invocation.

`GDestroyNotify` est une fonction de rappel supplémentaire transmise aux variantes « full » des fonctions manipulant les sources, par exemple `g_timeout_add_full()`. Elle est appelée lorsque la source est finalisée et sert notamment à libérer les références conservées de cette manière.

Cette seconde méthode comporte toutefois une limite importante : si la boucle principale est arrêtée avant que la source soit invoquée, l’objet peut rester vivant indéfiniment. Ce comportement peut être indésirable.

## Tutoriel sur les contextes principaux

`GMainContext` est un concept complexe, qui peut être particulièrement intimidant pour les développeurs qui découvrent GLib. Une mauvaise utilisation de `GMainContext` provoque malheureusement des bogues parfois difficiles à diagnostiquer.

Le tutoriel officiel consacré aux contextes principaux fournit des conseils importants aux développeurs qui utilisent `GMainContext`. Il est vivement recommandé de le lire, en particulier sa section [Utiliser GMainContext dans une bibliothèque](https://developer.gnome.org/documentation/tutorials/main-contexts.html#using-gmaincontext-in-a-library), qui décrit plusieurs pièges que les auteurs de bibliothèques doivent éviter.

## Références API associées

- [`GMainContext`](https://docs.gtk.org/glib/struct.MainContext.html) : contexte auquel sont associées les sources d’événements.
- [`GMainLoop`](https://docs.gtk.org/glib/struct.MainLoop.html) : boucle principale d’événements.
- [`GSource`](https://docs.gtk.org/glib/struct.Source.html) : source d’événements.
- [`GSourceFuncs`](https://docs.gtk.org/glib/struct.SourceFuncs.html) : fonctions qui définissent le comportement d’un type de source.
- [`g_main_context_iteration()`](https://docs.gtk.org/glib/method.MainContext.iteration.html) : exécution d’une itération.
- [Tutoriel officiel sur les contextes principaux](https://developer.gnome.org/documentation/tutorials/main-contexts.html).

---

*Fin de la traduction de la page « The Main Event Loop ». Les signatures et identifiants API sont conservés dans leur forme originale. L’illustration d’état de la page amont est référencée comme telle ; elle n’est pas reproduite dans ce fichier.*
