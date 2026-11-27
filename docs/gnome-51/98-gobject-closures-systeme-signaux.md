# GObject 2.91 : closures et système de signaux

Ce chapitre traduit et explique la partie « The GObject messaging system » de la documentation officielle *GObject — Type System Concepts* (sections « Closures » et « Signals »). Il couvre les lignes consacrées aux closures, aux marshallers, à l'enregistrement des signaux, à leurs connexions, à leur émission et à l'argument de détail. Les noms d'API et les types C sont conservés sans traduction.

Les signaux GObject sont des appels synchrones. Ils constituent un mécanisme de notification et de distribution de callbacks, et non une file d'événements asynchrones.

## 1. Closures : représenter un callback

Une closure est une représentation générique d'un callback. Elle encapsule les informations nécessaires pour invoquer une fonction sans obliger le code appelant à connaître les détails de son environnement d'exécution.

Une closure contient conceptuellement :

- un pointeur vers la fonction callback ;
- un pointeur `user_data`, transmis au callback lors de son invocation ;
- les mécanismes de gestion de durée de vie et de destruction associés à la closure.

La structure `GClosure` fournit les fonctionnalités communes aux différentes implémentations. Chaque environnement d'exécution peut disposer de sa propre implémentation afin d'appeler des fonctions écrites dans son langage. GLib fournit notamment `GCClosure`, adaptée aux callbacks C et C++.

Une closure permet :

- d'invoquer un callback avec `g_closure_invoke()`, sans exposer au code appelant les détails de l'appel ;
- de recevoir des notifications lors de son invalidation ou de sa finalisation ;
- de gérer proprement les références pendant les appels, y compris lorsqu'un callback est déconnecté pendant sa propre exécution.

Les notifications de finalisation et d'invalidation peuvent être enregistrées avec `g_closure_add_finalize_notifier()` et `g_closure_add_invalidate_notifier()`. Les gardes de marshalling permettent d'observer les invocations. Les notifications de finalisation et d'invalidation peuvent être retirées avec `g_closure_remove_finalize_notifier()` et `g_closure_remove_invalidate_notifier()`.

Le comptage de références de `GClosure` évite de libérer ses données tant qu'une invocation est encore en cours. L'invalidation permet également de neutraliser une closure lorsque les objets auxquels elle fait référence ne sont plus utilisables.

## 2. Closures C

Pour connecter un callback C ou C++, il est possible de créer explicitement une `GCClosure`. Dans le code applicatif courant, les fonctions `g_signal_connect()` et ses variantes sont généralement plus simples.

`g_cclosure_new()` crée une closure qui appelle la fonction fournie avec `user_data` comme dernier argument :

```c
GClosure *closure;

closure = g_cclosure_new (G_CALLBACK (on_file_changed),
                          user_data,
                          destroy_user_data);
```

La fonction de destruction, lorsqu'elle est fournie, est appelée lorsque la closure est finalisée et que ses données doivent être libérées.

`g_cclosure_new_swap()` crée une closure similaire, mais place `user_data` en premier argument du callback plutôt qu'en dernier. Cette variante est utile lorsque la fonction existante possède déjà une signature adaptée à cet ordre.

Il faut distinguer la destruction des données utilisateur de la destruction de l'objet qui émet le signal. La fonction de destruction passée à la closure doit libérer uniquement les ressources dont elle a effectivement la responsabilité.

## 3. Marshallers : adapter les valeurs aux signatures C

Les closures masquent les détails de l'invocation. Pour un callback C, il faut transformer les arguments représentés par des `GValue` en arguments natifs correspondant à la signature de la fonction.

Un marshaller réalise cette conversion :

1. il reçoit les valeurs des paramètres sous forme de `GValue` ;
2. il extrait et convertit chaque argument vers le type C attendu ;
3. il appelle le callback ;
4. il convertit éventuellement la valeur de retour vers un `GValue`.

Le marshaller générique `g_cclosure_marshal_generic()` prend en charge les signatures C au moyen de libffi. Il évite généralement d'écrire ou de générer un marshaller spécifique pour chaque combinaison de paramètres.

Exemple de signature de marshaller :

```c
void
g_cclosure_marshal_VOID__INT (GClosure     *closure,
                              GValue       *return_value,
                              guint         n_param_values,
                              const GValue *param_values,
                              gpointer      invocation_hint,
                              gpointer      marshal_data);
```

Un marshaller spécialisé extrait ici un entier depuis les valeurs reçues et appelle un callback qui ne renvoie rien. Les marshallers génériques sont plus simples à maintenir ; un marshaller dédié ne se justifie que si un besoin de performance mesuré le nécessite.

Les bindings de langages utilisent leurs propres marshallers. Ceux-ci convertissent les `GValue` en objets ou tuples compréhensibles par le runtime du langage, puis convertissent le résultat du callback vers le type attendu par GObject.

## 4. Le système de signaux

Les signaux GObject n'ont aucun rapport avec les signaux UNIX. Ils représentent des événements propres à une application ou à une bibliothèque et permettent de leur associer un nombre quelconque de callbacks.

Dans GTK, par exemple, les événements reçus du système de fenêtrage peuvent provoquer l'émission de signaux sur les objets widgets. Les applications peuvent connecter leurs callbacks à ces signaux, émettre elles-mêmes certains signaux et, dans des cas précis, interrompre leur émission.

Un signal est enregistré dans le système de types pour un type donné. Il est également disponible sur les types dérivés de ce type. Lorsqu'un signal est émis sur une instance, les closures connectées à ce signal et à cette instance sont appelées selon les règles d'émission.

La signature conceptuelle d'un callback de signal comprend l'instance en premier argument, les paramètres définis par le signal, puis les données utilisateur :

```c
return_type
callback (gpointer instance,
          ...,
          gpointer user_data);
```

Le type et le nombre des paramètres ainsi que le type de retour doivent correspondre à la définition du signal. `GCallback` est un type générique utilisé par l'API ; il ne dispense pas de respecter la signature réelle.

## 5. Enregistrer un signal

Un signal est généralement enregistré dans la fonction `class_init` du type qui le fournit. Les principales fonctions d'enregistrement sont `g_signal_new()`, `g_signal_newv()` et `g_signal_new_valist()`.

La forme vectorielle expose les paramètres explicitement :

```c
guint
g_signal_newv (const gchar        *signal_name,
               GType               itype,
               GSignalFlags        signal_flags,
               GClosure           *class_closure,
               GSignalAccumulator  accumulator,
               gpointer            accu_data,
               GSignalCMarshaller  c_marshaller,
               GType               return_type,
               guint               n_params,
               GType              *param_types);
```

Les arguments principaux ont les rôles suivants :

- `signal_name` : nom qui identifie le signal ;
- `itype` : type d'instance sur lequel le signal peut être émis ;
- `signal_flags` : indicateurs qui définissent notamment le moment d'appel du handler de classe ;
- `class_closure` : closure par défaut du signal, appelée à chaque émission si elle existe ;
- `accumulator` : fonction qui agrège les valeurs de retour des closures et peut interrompre l'émission ;
- `accu_data` : données transmises à l'accumulateur ;
- `c_marshaller` : marshaller C par défaut ;
- `return_type` : type de retour du signal, ou `G_TYPE_NONE` si le signal ne renvoie rien ;
- `n_params` et `param_types` : nombre et types des paramètres du signal.

La forme variadique `g_signal_new()` reçoit directement les types des paramètres après `n_params`. Les noms de signaux suivent les mêmes conventions générales que les noms de propriétés : segments alphanumériques séparés par un tiret ou un souligné, sans mélanger les deux séparateurs. Le tiret est la forme recommandée.

Le signal peut être enregistré avec un handler de classe et des indicateurs tels que `G_SIGNAL_RUN_FIRST` ou `G_SIGNAL_RUN_LAST`. Si aucun marshaller n'est fourni, GObject utilise le marshaller générique ou un marshaller optimisé adapté au cas rencontré.

## 6. Exemple : déclarer et émettre un signal

L'exemple suivant déclare un signal `changed` sans paramètre et sans valeur de retour :

```c
enum {
  CHANGED,
  N_SIGNALS
};

static guint file_signals[N_SIGNALS];

static void
viewer_file_class_init (ViewerFileClass *klass)
{
  file_signals[CHANGED] =
    g_signal_new ("changed",
                  G_TYPE_FROM_CLASS (klass),
                  G_SIGNAL_RUN_LAST,
                  0,
                  NULL,
                  NULL,
                  NULL,
                  G_TYPE_NONE,
                  0);
}
```

Le signal est ensuite émis après la modification effective de l'état de l'objet :

```c
void
viewer_file_write (ViewerFile   *self,
                   const guint8 *buffer,
                   gsize         size)
{
  g_return_if_fail (VIEWER_IS_FILE (self));
  g_return_if_fail (buffer != NULL || size == 0);

  /* Écrire les données. */

  g_signal_emit (self, file_signals[CHANGED], 0);
}
```

Le troisième argument de `g_signal_emit()` est le détail. La valeur zéro convient lorsqu'aucun filtrage par détail n'est nécessaire.

## 7. Connecter un callback

Il existe plusieurs niveaux de connexion :

- une closure de classe peut être associée au signal lors de son enregistrement ; elle s'applique à toutes les instances du type ;
- `g_signal_override_class_closure()` permet de remplacer la closure de classe pour un type dérivé, notamment pour les besoins des bindings ;
- les fonctions `g_signal_connect()` connectent un callback à une instance précise.

Exemple :

```c
g_signal_connect (file,
                  "changed",
                  G_CALLBACK (on_file_changed),
                  user_data);
```

Le callback est appelé de manière synchrone pendant l'émission du signal. L'appel à `g_signal_emit()` ne rend la main qu'après l'exécution des handlers, sauf si l'émission est interrompue.

`g_signal_connect_after()` connecte un handler qui sera appelé dans la phase « après » le handler de classe `RUN_LAST`. `g_signal_connect_swapped()` inverse la position des arguments instance et données utilisateur, ce qui peut faciliter la réutilisation d'une fonction existante.

Les fonctions `g_signal_connect_closure()` et `g_signal_connect_data()` permettent un contrôle plus explicite de la closure et de la durée de vie des données. Les emission hooks, enregistrés avec `g_signal_add_emission_hook()`, sont différents des connexions ordinaires : ils sont exécutés pour chaque émission du signal, quelle que soit l'instance. Ils sont retirés avec `g_signal_remove_emission_hook()`.

## 8. Ordre d'émission

Une émission complète peut traverser six phases :

1. **RUN_FIRST** : le handler de classe est appelé en premier si le signal possède l'indicateur correspondant.
2. **EMISSION_HOOK** : les hooks d'émission sont exécutés dans leur ordre d'enregistrement.
3. **HANDLER_RUN_FIRST** : les handlers ordinaires connectés avec `g_signal_connect()` sont appelés dans leur ordre de connexion.
4. **RUN_LAST** : le handler de classe est appelé à cette étape si le signal utilise `G_SIGNAL_RUN_LAST`.
5. **HANDLER_RUN_LAST** : les handlers connectés avec `g_signal_connect_after()` sont exécutés dans leur ordre de connexion.
6. **RUN_CLEANUP** : le handler de classe est exécuté à cette étape si le signal utilise `G_SIGNAL_RUN_CLEANUP`, puis l'émission se termine.

Les handlers bloqués ne sont pas appelés. Les fonctions `g_signal_handler_block()` et `g_signal_handler_unblock()` contrôlent cet état ; chaque blocage doit être compensé par un déblocage correspondant.

L'émission peut être interrompue par `g_signal_stop_emission()` ou `g_signal_stop_emission_by_name()`. En dehors des phases de nettoyage et des hooks, l'arrêt fait passer le traitement à la phase de nettoyage.

Si un handler ou un hook réémet le même signal sur la même instance, une nouvelle émission recommence à la phase `RUN_FIRST`. Il faut donc éviter les réémissions récursives involontaires.

## 9. Accumulateurs et valeurs de retour

Un accumulateur est appelé après l'exécution de chaque closure concernée. Il reçoit la valeur de retour du handler et met à jour la valeur de retour globale du signal.

Il peut notamment :

- conserver la dernière valeur retournée ;
- ignorer certaines valeurs, par exemple les retours `NULL` ;
- agréger plusieurs résultats ;
- interrompre l'émission en renvoyant `FALSE`.

Si l'accumulateur renvoie `FALSE`, l'émission passe à la phase de nettoyage. S'il renvoie `TRUE`, le traitement continue.

Sans accumulateur, la valeur de retour du dernier handler exécuté est celle qui est renvoyée par `g_signal_emit()`. Avec un accumulateur, la valeur finale dépend de la fonction d'accumulation. Même lorsqu'aucun handler n'est appelé, les API vectorielles initialisent la valeur de retour selon les règles documentées.

## 10. L'argument de détail

Les fonctions de connexion et d'émission acceptent un argument appelé « détail ». Il sert à filtrer les handlers intéressés par une catégorie précise d'émission d'un signal détaillé.

Le détail peut être fourni explicitement sous forme de `GQuark`, notamment avec `g_signal_connect_closure_by_id()`. Les variantes plus courantes le codent dans le nom du signal sous la forme :

```c
"signal-name::detail-name"
```

Par exemple :

```c
g_signal_connect (file,
                  "notify::cursor-position",
                  G_CALLBACK (on_cursor_position_changed),
                  user_data);
```

Cette connexion cible le signal `notify` avec le détail `cursor-position`. Le détail est converti en interne en `GQuark`.

Pour l'émission, `g_signal_emit_by_name()` intègre le détail dans le nom du signal. Les fonctions `g_signal_emit()`, `g_signal_emitv()` et `g_signal_emit_valist()` acceptent un détail explicite.

Un handler connecté sans détail correspond à toutes les émissions de ce signal. Un handler connecté avec un détail n'est appelé que lorsque le détail de l'émission correspond. Ce filtrage évite d'exécuter le marshaller et le callback pour les événements qui ne les intéressent pas.

Le signal `notify` de GObject utilise précisément ce mécanisme : le nom de la propriété modifiée est transmis comme détail. Un client peut donc écouter `notify::nom-de-propriete` sans recevoir les notifications des autres propriétés.

En règle générale, utilisez le détail zéro lorsqu'aucun filtrage n'est nécessaire.

## 11. Durée de vie des handlers et données utilisateur

La connexion d'un handler crée une relation de durée de vie entre l'objet émetteur, la closure et les données utilisateur. Il ne faut pas supposer que la destruction de `user_data` déconnecte automatiquement le handler.

Si `user_data` est un objet GObject, un handler qui conserve un pointeur vers cet objet peut tenter de l'utiliser après sa finalisation. Il faut donc organiser explicitement la déconnexion ou la conservation d'une référence.

Deux stratégies principales existent :

- déconnecter le handler lorsque l'objet utilisé comme `user_data` est détruit, avec `g_signal_handler_disconnect()` ou une variante de déconnexion par fonction ;
- conserver une référence forte sur les données utilisateur jusqu'à la déconnexion, notamment au moyen de `g_signal_connect_data()` et de sa fonction de destruction.

Pour les programmes non multithreadés, `g_signal_connect_object()` peut automatiser une partie de cette gestion en associant la connexion à la durée de vie de l'objet de données. La documentation précise toutefois que cette approche n'est pas sûre dans les programmes multithreadés.

La première stratégie, qui consiste à déconnecter explicitement le handler, est généralement préférable. La seconde peut conserver inutilement les données si le handler n'est jamais déconnecté.

## 12. Bonnes pratiques

- Utiliser les fonctions `g_signal_connect()` de haut niveau plutôt que de construire manuellement une closure sans besoin particulier.
- Déclarer les signaux dans l'initialisation de classe et conserver leurs identifiants dans un tableau indexé.
- Choisir une signature stable : nombre, types des paramètres et type de retour.
- Préférer le marshaller générique sauf si une mesure démontre qu'un marshaller spécialisé est nécessaire.
- Choisir explicitement le moment du handler de classe avec les indicateurs `G_SIGNAL_RUN_FIRST` ou `G_SIGNAL_RUN_LAST`.
- Garder à l'esprit que l'émission est synchrone et que tous les handlers peuvent contribuer à son coût.
- Éviter les réémissions récursives involontaires et les arrêts d'émission difficiles à diagnostiquer.
- Déconnecter les handlers lorsque les données utilisateur ne sont plus valides.
- Utiliser les détails pour filtrer les signaux qui représentent plusieurs catégories d'événements.

## Références officielles

- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject — Signals](https://docs.gtk.org/gobject/signals.html)
- [GObject.Closure](https://docs.gtk.org/gobject/struct.Closure.html)
- [GObject.signal_new](https://docs.gtk.org/gobject/func.signal_new.html)
- [GObject.signal_emit](https://docs.gtk.org/gobject/func.signal_emit.html)
- [GObject.signal_connect](https://docs.gtk.org/gobject/func.signal_connect.html)
- [GObject.SignalFlags](https://docs.gtk.org/gobject/flags.SignalFlags.html)
- [Tutoriel GObject](https://docs.gtk.org/gobject/tutorial.html)
