# GLib : contextes principaux, threads et tâches asynchrones

*Guide technique en français consacré à l’utilisation de `GMainContext`, `GMainLoop` et `GTask`.*

Ce chapitre présente les concepts et les pratiques nécessaires pour exécuter du travail dans plusieurs threads sans bloquer une interface GTK. Il s’agit d’un guide de mise en œuvre rédigé pour ce manuel, fondé sur les concepts documentés par GNOME ; ce n’est pas une reproduction littérale du tutoriel amont.

Référence principale : [GNOME Developer Documentation — Main Contexts](https://developer.gnome.org/documentation/tutorials/main-contexts.html). Référence API : [GLib — The Main Event Loop](https://docs.gtk.org/glib/main-loop.html).

## 1. Choisir le bon mécanisme

Trois règles structurent une application GLib multithread :

- Utiliser `g_main_context_invoke_full()` pour demander l’exécution d’une fonction dans un contexte précis.
- Utiliser `GTask` lorsqu’un travail peut être exécuté par un thread quelconque du pool GLib et que son résultat doit revenir au contexte d’origine.
- Vérifier explicitement le contexte dans lequel chaque fonction, callback ou émission de signal doit s’exécuter.

Il faut également se méfier de `g_idle_add()`, `g_timeout_add()` et des fonctions similaires : elles attachent implicitement leurs sources au contexte principal global. Dans du code multithread, cette destination implicite est souvent incorrecte.

## 2. Comprendre GMainContext

Un `GMainContext` représente un contexte d’événements. Il regroupe des sources (`GSource`) qui attendent chacune un événement et possèdent un callback. Une source peut surveiller un descripteur de fichier, un socket, une temporisation ou un événement défini par l’application.

Une itération du contexte suit quatre phases :

1. Préparer les sources et déterminer si certaines sont déjà prêtes.
2. Attendre les événements nécessaires, généralement au moyen de `poll()`.
3. Identifier les sources qui ont reçu un événement.
4. Distribuer les callbacks des sources prêtes.

Le contexte gère les descripteurs surveillés et leur évolution. Il ajoute surtout une coordination sûre entre threads : un contexte est acquis par un thread pendant une itération, et deux threads ne peuvent pas distribuer simultanément les sources du même contexte.

Une source ne peut être attachée qu’à un seul contexte à la fois. En revanche, elle peut être créée dans un thread puis attachée à un contexte exécuté dans un autre thread. Le contexte peut changer de thread entre deux itérations, mais ce transfert est coûteux et ne doit pas devenir une stratégie de conception habituelle.

## 3. Distinguer contexte et boucle

`GMainContext` effectue le travail : préparation des sources, attente des événements et distribution des callbacks.

`GMainLoop` fournit une manière pratique de répéter les itérations d’un contexte jusqu’à ce qu’une condition d’arrêt soit demandée. Son fonctionnement conceptuel est proche de :

```c
while (running)
  g_main_context_iteration (context, TRUE);
```

L’appel à `g_main_loop_quit()` demande l’arrêt de la boucle. L’itération déjà en cours se termine avant que `g_main_loop_run()` ne rende la main.

Ne pas confondre ces deux objets : plusieurs boucles peuvent être créées autour de contextes distincts, tandis que le contexte reste responsable de la distribution des sources.

## 4. Contextes par défaut

GLib distingue deux notions :

- Le contexte principal global, obtenu avec `g_main_context_default()`.
- Le contexte principal par défaut du thread, obtenu avec `g_main_context_get_thread_default()`.

Dans une application GTK classique, le contexte global est exécuté par la boucle de l’application, notamment pendant `g_application_run()`. Les fonctions de commodité comme `g_idle_add()` et `g_timeout_add()` y attachent leurs sources.

Le contexte par défaut du thread permet à une opération asynchrone de savoir où distribuer ses callbacks. Pour le définir temporairement, utiliser `g_main_context_push_thread_default()`, puis toujours rétablir l’état avec `g_main_context_pop_thread_default()`.

`GTask` exploite ce mécanisme : lors de sa création, il conserve une référence au contexte par défaut du thread courant. Son callback de fin est distribué dans ce contexte, même si le travail a été exécuté dans un thread du pool.

## 5. Éviter les sources attachées implicitement au contexte global

Dans du code multithread, préférer la création explicite d’une source et son attachement au contexte voulu.

- Remplacer `g_timeout_add()` par `g_timeout_source_new()` ou `g_timeout_source_new_seconds()`.
- Remplacer `g_idle_add()` par `g_idle_source_new()`.
- Remplacer `g_child_watch_add()` par `g_child_watch_source_new()`.

Exemple : programmer un travail dans le contexte par défaut du thread appelant.

```c
static gboolean
perform_computation (gpointer user_data)
{
  /* Effectuer le travail prévu dans le thread propriétaire du contexte. */
  return G_SOURCE_REMOVE;
}

static guint
schedule_computation (guint delay_seconds)
{
  GMainContext *context;
  GSource *source;
  guint source_id;

  context = g_main_context_get_thread_default ();
  source = g_timeout_source_new_seconds (delay_seconds);
  g_source_set_callback (source, perform_computation, NULL, NULL);

  source_id = g_source_attach (source, context);
  g_source_unref (source);

  return source_id;
}
```

L’identifiant renvoyé par `g_source_attach()` peut servir à retrouver et supprimer la source dans le même contexte. La source doit être gérée avec son contexte de destination ; ne pas supposer que son identifiant est universel.

## 6. Règles à respecter dans une bibliothèque

Une bibliothèque ne doit pas perturber la boucle d’événements de l’application qui l’utilise.

Ne jamais itérer un contexte créé à l’extérieur de la bibliothèque, qu’il soit global ou associé au thread. Cela pourrait distribuer des sources appartenant à l’application à un moment inattendu et provoquer une réentrance difficile à diagnostiquer.

Avant de libérer la dernière référence détenue par la bibliothèque, retirer les sources qu’elle a attachées au contexte. Cette précaution est particulièrement importante si le contexte a été exposé à l’application : celle-ci peut en conserver une référence et continuer à l’itérer.

Documenter précisément le contexte de chaque callback et de chaque signal asynchrone. Par exemple, indiquer qu’un callback est toujours distribué dans le contexte par défaut du thread au moment de la construction de l’objet.

Une bibliothèque devrait conserver et utiliser explicitement le `GMainContext` qui lui est destiné. Éviter de dépendre de `g_main_context_default()` ou de passer systématiquement `NULL` à un paramètre de type `GMainContext`. Un contexte explicite facilite une évolution ultérieure vers plusieurs threads.

À l’intérieur de l’API, privilégier les opérations asynchrones, notamment avec `GTask`. Les enveloppes synchrones peuvent être conservées au niveau supérieur de l’API si elles sont réellement nécessaires. Les implémenter autour d’un contexte précis évite de rendre tout le fonctionnement interne dépendant d’un thread particulier.

Enfin, chaque appel à `g_main_context_push_thread_default()` doit avoir son appel correspondant à `g_main_context_pop_thread_default()`, sur le même thread et dans le bon ordre.

## 7. Définir le contexte d’exécution attendu

Le « bon contexte » est généralement le contexte par défaut du thread qui doit exécuter la fonction.

Un contexte peut être considéré comme une file de messages : un thread y ajoute du travail, et le thread qui exécute ce contexte le traite lors d’une itération ultérieure. Cette approche permet de limiter le partage direct de données et donc de réduire le besoin de verrous.

Une opération intensive en calcul ne doit pas bloquer le thread de l’interface. Elle peut être exécutée en arrière-plan, puis demander au contexte de l’interface d’appliquer le résultat. Si chaque ensemble de données est possédé par un seul thread, les échanges de messages sont souvent plus simples à sécuriser que des accès concurrents protégés par de nombreux mutex.

Même lorsqu’une fonction est asynchrone et ne bloque pas son appelant, il faut documenter le contexte de ses callbacks et signaux. Ces callbacks peuvent accéder à des objets GTK ou à des données qui appartiennent à un thread particulier.

## 8. Transférer un appel avec GSource

Le mécanisme de base consiste à créer une source, à lui associer un callback et à l’attacher au contexte cible. Une source d’inactivité est souvent adaptée ; une source temporisée peut être choisie si l’appel doit être différé.

Le callback reçoit un unique pointeur `user_data`. Pour transférer plusieurs valeurs, les regrouper dans une structure allouée. Cette structure doit définir clairement qui possède les chaînes, objets et autres ressources qu’elle contient.

Exemple simplifié d’un contexte exécuté dans un thread dédié :

```c
typedef struct
{
  gchar *message;
  guint value;
  GObject *object;
} InvocationData;

static void
invocation_data_free (InvocationData *data)
{
  g_free (data->message);
  g_clear_object (&data->object);
  g_free (data);
}

static gboolean
run_in_target_thread (gpointer user_data)
{
  InvocationData *data = user_data;

  /* Le traitement s’exécute dans le thread du contexte cible. */
  process_data (data->message, data->value, data->object);

  return G_SOURCE_REMOVE;
}

static void
invoke_in_context (GMainContext *target_context,
                   const gchar  *message,
                   guint         value,
                   GObject      *object)
{
  GSource *source;
  InvocationData *data;

  data = g_new0 (InvocationData, 1);
  data->message = g_strdup (message);
  data->value = value;
  data->object = g_object_ref (object);

  source = g_idle_source_new ();
  g_source_set_callback (source, run_in_target_thread, data,
                         (GDestroyNotify) invocation_data_free);
  g_source_set_priority (source, G_PRIORITY_DEFAULT);
  g_source_attach (source, target_context);
  g_source_unref (source);
}
```

La copie de la chaîne et de la valeur évite de dépendre de la durée de vie des variables de l’appelant. La référence à l’objet garantit que celui-ci reste vivant pendant le traitement. Cela ne rend pas automatiquement toutes les opérations sur cet objet thread-safe : ses propres règles de synchronisation restent applicables.

Ce transfert est unidirectionnel. Pour renvoyer un résultat, il faut prévoir un second transfert vers le contexte qui doit recevoir ce résultat, ou utiliser `GTask`.

## 9. Préférer g_main_context_invoke_full()

`g_main_context_invoke_full()` fournit une interface plus simple pour demander l’exécution d’un callback dans un contexte donné. Elle accepte une priorité, les données utilisateur et une fonction de destruction appelée lorsque ces données ne sont plus nécessaires.

```c
static void
invoke_in_context (GMainContext *target_context,
                   const gchar  *message,
                   guint         value,
                   GObject      *object)
{
  InvocationData *data;

  data = g_new0 (InvocationData, 1);
  data->message = g_strdup (message);
  data->value = value;
  data->object = g_object_ref (object);

  g_main_context_invoke_full (target_context,
                              G_PRIORITY_DEFAULT,
                              run_in_target_thread,
                              data,
                              (GDestroyNotify) invocation_data_free);
}
```

La fonction garantit que le contexte cible est possédé pendant l’appel du callback. Si le thread appelant possède déjà ce contexte, ou peut l’acquérir immédiatement, le callback peut être exécuté directement au lieu d’être ajouté comme source pour une itération ultérieure.

Cette différence est importante : il ne faut pas supposer que `g_main_context_invoke_full()` est toujours un mécanisme de mise en file différée. Le callback peut s’exécuter avant le retour de la fonction appelante. Il doit donc être court, ne pas provoquer de réentrance dangereuse et ne pas attendre un événement qui dépend du thread bloqué.

Utiliser `g_main_context_invoke()` lorsque la fonction de destruction des données n’est pas nécessaire. Choisir la variante `_full` lorsque la propriété et la libération des données doivent être explicites.

## 10. Vérifier les threads avec des assertions

Les assertions rendent les hypothèses de contexte vérifiables dès le développement :

```c
g_assert (g_main_context_is_owner (expected_context));
```

Placer cette vérification au début d’une fonction qui doit impérativement s’exécuter dans un contexte donné. Une assertion déclenchée révèle rapidement un appel depuis le mauvais thread, avant qu’une condition de concurrence plus difficile à reproduire ne survienne.

Cette règle s’applique également aux fonctions qui émettent des signaux ou invoquent des callbacks. Attention : `g_signal_emit()` est synchrone. Il exécute immédiatement les handlers dans le thread appelant et ne bascule pas automatiquement vers un autre contexte.

Une émission de signal peut donc être protégée par une fonction dédiée :

```c
static guint
emit_status_changed (GObject     *object,
                     guint        status,
                     const gchar *message)
{
  guint result = 0;

  g_assert (g_main_context_is_owner (expected_context));
  g_signal_emit_by_name (object, "status-changed",
                         status, message, &result);

  return result;
}
```

## 11. Utiliser GTask pour le travail en arrière-plan

`GTask` convient lorsqu’une opération doit être exécutée en arrière-plan sans imposer un thread précis. GLib choisit un thread dans son pool, exécute la fonction de travail et fournit les mécanismes nécessaires pour transmettre le résultat ou l’erreur.

La tâche conserve le contexte par défaut du thread au moment de sa création. Son callback de fin est donc distribué dans ce contexte, même si la fonction de travail a tourné dans un autre thread.

Le modèle habituel comprend :

1. Créer la tâche avec `g_task_new()`.
2. Stocker les données nécessaires avec `g_task_set_task_data()`.
3. Lancer le travail avec `g_task_run_in_thread()`.
4. Retourner le résultat avec une fonction `g_task_return_*`.
5. Récupérer le résultat dans le callback de fin avec la fonction `g_task_propagate_*` correspondante.

Exemple de structure générale :

```c
static void
worker_thread (GTask        *task,
               gpointer      source_object,
               gpointer      task_data,
               GCancellable *cancellable)
{
  WorkData *data = task_data;
  GError *error = NULL;
  gboolean success;

  success = perform_work (data, cancellable, &error);

  if (error != NULL)
    g_task_return_error (task, error);
  else
    g_task_return_boolean (task, success);
}

static void
start_work (GObject             *source_object,
            GCancellable        *cancellable,
            GAsyncReadyCallback  callback,
            gpointer             user_data)
{
  GTask *task;
  WorkData *data;

  data = work_data_new ();
  task = g_task_new (source_object, cancellable, callback, user_data);
  g_task_set_task_data (task, data, (GDestroyNotify) work_data_free);
  g_task_run_in_thread (task, worker_thread);
  g_object_unref (task);
}
```

Le callback de fin doit appeler la fonction de propagation correspondant au type de résultat attendu, par exemple `g_task_propagate_boolean()`. Cette étape récupère le résultat et propage l’erreur éventuelle. Il faut également respecter les conventions d’annulation de l’API et ne pas ignorer silencieusement les erreurs.

## 12. Combiner un contexte dédié et GTask

Il est parfois nécessaire d’exécuter une fonction dans un thread/context précis, puis de renvoyer le résultat au contexte de l’appelant. Dans ce cas, on peut combiner un transfert avec `g_main_context_invoke_full()` et une tâche `GTask`.

La tâche sert alors de conteneur de résultat et conserve le contexte qui doit recevoir le callback final. Le callback exécuté dans le contexte cible effectue le travail, puis appelle `g_task_return_boolean()`, `g_task_return_pointer()` ou une autre fonction de retour adaptée.

Le callback final de la tâche est ensuite distribué dans le contexte associé à sa création. Il faut veiller à conserver une référence à la tâche pendant le transfert, puis à libérer cette référence avec une fonction de destruction adaptée.

Ce modèle est plus complexe que `g_task_run_in_thread()`. Ne l’utiliser que si l’exigence d’exécuter le traitement dans un contexte déterminé est réelle. Pour un calcul indépendant du thread, le pool géré par `GTask` est généralement préférable.

## 13. Checklist de conception

Avant de valider une implémentation multithread GLib, vérifier les points suivants :

- Chaque fonction indique le contexte ou le thread attendu.
- Chaque callback asynchrone documente le contexte dans lequel il sera appelé.
- Les sources sont attachées explicitement au contexte voulu.
- Les fonctions qui utilisent implicitement le contexte global ne sont pas utilisées par inadvertance depuis un thread de travail.
- Chaque couple `push_thread_default()` / `pop_thread_default()` est équilibré.
- Les données transférées entre threads ont une durée de vie définie.
- Les objets partagés respectent leurs règles de thread-safety.
- Les fonctions de destruction libèrent les données utilisateur exactement une fois.
- Les callbacks transférés avec `invoke_full()` ne supposent pas une exécution toujours différée.
- Les erreurs et annulations des `GTask` sont propagées et traitées.
- Les assertions de contexte sont présentes aux frontières sensibles.

## 14. Références API et documentation

- [GLib — Main Event Loop](https://docs.gtk.org/glib/main-loop.html)
- [GLib — GMainContext](https://docs.gtk.org/glib/struct.MainContext.html)
- [GLib — GMainLoop](https://docs.gtk.org/glib/struct.MainLoop.html)
- [GLib — GSource](https://docs.gtk.org/glib/struct.Source.html)
- [GIO — GTask](https://docs.gtk.org/gio/class.Task.html)
- [GNOME Developer Documentation — Main Contexts](https://developer.gnome.org/documentation/tutorials/main-contexts.html)

Les noms des types, fonctions, signaux, paramètres et constantes API sont conservés à l’identique afin que les exemples restent directement recherchables dans la documentation de référence.
