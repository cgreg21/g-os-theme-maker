# GObject 2.91 : API avancée des signaux et diagnostic

Ce chapitre complète le fonctionnement général des closures et des signaux présenté au chapitre 98. Il rassemble les outils de découverte, d'introspection et de gestion des handlers, ainsi que les mécanismes d'héritage des handlers de classe.

Les exemples utilisent l'API C de GObject 2.91. Les identifiants de signaux et de handlers sont des valeurs d'exécution : ne les codez pas en dur et ne les confondez pas.

## 1. Distinguer les identifiants

GObject manipule plusieurs identifiants indépendants :

- le `signal_id`, de type `guint`, identifie la définition d'un signal dans le système de types ;
- le `handler_id`, de type `gulong`, identifie une connexion particulière sur une instance ;
- le `detail`, de type `GQuark`, distingue une variante détaillée d'un signal ;
- le `GType` identifie le type qui introduit le signal ou qui en hérite.

Un même signal peut être connecté plusieurs fois sur une instance. Chaque connexion possède son propre `handler_id`, alors que toutes ces connexions partagent le même `signal_id`.

Ne réutilisez jamais un identifiant de handler après sa déconnexion. Les identifiants libérés peuvent être réattribués par le système.

## 2. Rechercher un signal par son nom

`g_signal_lookup()` recherche le signal portant un nom donné sur un type. La recherche remonte également la hiérarchie des types parents.

```c
GType type;
guint signal_id;

type = viewer_file_get_type ();

/* La classe doit avoir été initialisée. */
GTypeClass *klass = g_type_class_ref (type);

signal_id = g_signal_lookup ("changed", type);
g_type_class_unref (klass);
if (signal_id == 0) {
  g_warning ("Le signal changed n'existe pas");
}
```

La classe du type doit avoir été initialisée, car les signaux sont enregistrés pendant l'initialisation de classe. En pratique, les applications qui utilisent déjà une instance du type ont généralement provoqué cette initialisation.

`g_signal_lookup()` renvoie zéro si aucun signal correspondant n'est trouvé. Ne transmettez pas cet identifiant nul aux fonctions d'émission.

Pour récupérer le nom à partir d'un identifiant, utilisez `g_signal_name()`. Deux types différents peuvent introduire des signaux de même nom : le nom seul n'est donc pas un identifiant global suffisant.

## 3. Interroger la définition d'un signal

`g_signal_query()` remplit une structure `GSignalQuery` avec les informations de définition du signal :

```c
GSignalQuery query = { 0 };
guint signal_id;

signal_id = g_signal_lookup ("changed", VIEWER_TYPE_FILE);

if (signal_id != 0) {
  g_signal_query (signal_id, &query);

  if (query.signal_id != 0) {
    g_print ("Signal : %s\n", query.signal_name);
    g_print ("Type : %s\n", g_type_name (query.itype));
    g_print ("Paramètres : %u\n", query.n_params);
    g_print ("Retour : %s\n", g_type_name (query.return_type));
  }
}
```

La structure contient notamment :

- `signal_id` : identifiant du signal ;
- `signal_name` : nom du signal ;
- `itype` : type qui introduit le signal ;
- `signal_flags` : indicateurs d'enregistrement ;
- `return_type` : type de retour ;
- `n_params` : nombre de paramètres ;
- `param_types` : types des paramètres.

Les données retournées sont constantes et appartiennent au système de signaux. Ne modifiez pas les champs de la structure ni les types qu'elle référence.

Cette API est utile pour les outils d'inspection, les bindings, les générateurs de documentation et les diagnostics génériques. Le code applicatif ordinaire devrait connaître à l'avance les signaux qu'il utilise plutôt que de découvrir toute son architecture à l'exécution.

## 4. Comprendre les noms détaillés

Un nom détaillé prend la forme `signal-name::detail-name`. Le nom de signal désigne la définition enregistrée ; le détail est converti en `GQuark`.

`g_signal_parse_name()` permet de séparer ces deux éléments :

```c
guint signal_id = 0;
GQuark detail = 0;

if (g_signal_parse_name ("notify::title",
                         G_TYPE_OBJECT,
                         &signal_id,
                         &detail,
                         FALSE)) {
  g_print ("Signal id : %u\n", signal_id);
}
```

Cette fonction est principalement un outil de bas niveau. Les fonctions de connexion et d'émission de plus haut niveau savent déjà interpréter les noms détaillés.

Pour construire un détail à partir d'une chaîne, `g_quark_from_string()` ou `g_quark_from_static_string()` fournit un identifiant `GQuark`. Les quarks sont des identifiants internés : ils facilitent les comparaisons, mais ne doivent pas être confondus avec des chaînes à libérer.

Un signal doit avoir été enregistré avec `G_SIGNAL_DETAILED` pour permettre le filtrage par détail. Un handler connecté sans détail agit comme un joker et reçoit toutes les émissions détaillées du signal. Un handler connecté avec un détail ne reçoit que les émissions correspondantes.

## 5. Bloquer et réactiver un handler

Bloquer un handler le désactive temporairement sans supprimer la connexion. Il reste enregistré et peut être réactivé :

```c
g_signal_handler_block (file, handler_id);

/* Les émissions ne déclenchent pas ce handler. */

g_signal_handler_unblock (file, handler_id);
```

Le blocage est comptabilisé. Si un handler est bloqué plusieurs fois, il faut effectuer autant de déblocages pour le réactiver. Un déblocage supplémentaire est une erreur de programmation.

Pour vérifier l'état de la connexion, utilisez `g_signal_handler_is_connected()`. Cette fonction indique si l'identifiant correspond toujours à un handler connecté sur l'instance.

Le blocage est utile lorsqu'une opération interne modifie plusieurs propriétés et que l'application ne souhaite pas réagir à chaque notification intermédiaire. Il faut toutefois veiller à rétablir l'état du handler même si l'opération échoue. En C, un chemin de sortie unique simplifie cette garantie.

## 6. Déconnecter un handler

`g_signal_handler_disconnect()` retire une connexion identifiée précisément :

```c
if (g_signal_handler_is_connected (file, handler_id)) {
  g_signal_handler_disconnect (file, handler_id);
}
```

Pour un identifiant conservé dans une structure, `g_clear_signal_handler()` déconnecte le handler puis remet l'identifiant à zéro :

```c
g_clear_signal_handler (&self->changed_handler, self->file);
```

Cette fonction est disponible depuis GLib 2.62. Elle évite de conserver un identifiant devenu invalide et rend les opérations de nettoyage répétables lorsque le pointeur d'instance est nul et que l'identifiant vaut zéro.

Pour déconnecter plusieurs handlers, plusieurs fonctions existent :

- `g_signal_handlers_disconnect_by_func()` cible une fonction et des données utilisateur ;
- `g_signal_handlers_disconnect_by_data()` cible les données utilisateur ;
- `g_signal_handlers_disconnect_matched()` applique un masque de critères combinant signal, détail, closure, fonction ou données.

Ces fonctions de groupe sont utiles pour nettoyer un ensemble de connexions partageant une même responsabilité. Évitez de les employer comme substitut à une gestion claire des identifiants lorsque chaque connexion a un rôle différent.

La déconnexion d'un handler l'empêche d'être appelé lors des émissions futures et des émissions en cours qui n'ont pas encore atteint ce handler. Elle ne doit pas servir à libérer des données encore utilisées par un callback déjà en exécution.

## 7. Retrouver un handler

`g_signal_handler_find()` recherche une connexion sur une instance à partir de critères décrits par `GSignalMatchType`. Les critères possibles comprennent l'identifiant du signal, le détail, la closure, la fonction C et les données utilisateur.

Les variantes `g_signal_handlers_block_matched()`, `g_signal_handlers_unblock_matched()` et `g_signal_handlers_disconnect_matched()` appliquent respectivement un blocage, un déblocage ou une déconnexion à toutes les connexions qui correspondent au masque.

N'utilisez pas ces fonctions pour contourner une propriété d'encapsulation. Un composant devrait normalement conserver les identifiants des handlers qu'il crée et être responsable de leur nettoyage.

## 8. Arrêter une émission

Un handler peut interrompre l'émission en cours avec `g_signal_stop_emission()` ou `g_signal_stop_emission_by_name()`.

```c
static gboolean
on_file_changing (ViewerFile *self,
                  gpointer    user_data)
{
  if (!viewer_file_is_editable (self)) {
    g_signal_stop_emission_by_name (self, "changing");
    return TRUE;
  }

  return FALSE;
}
```

L'arrêt ne supprime pas le signal et ne déconnecte aucun handler. Il termine uniquement l'émission en cours, en passant par la phase de nettoyage prévue par le système.

`g_signal_stop_emission()` utilise le `signal_id` et le `detail`. La variante par nom est plus lisible lorsque le code connaît le nom du signal.

Il est possible de demander si une émission donnée est actuellement active avec `g_signal_get_invocation_hint()`. Cette fonction renvoie les informations de l'émission la plus interne sur l'instance, ou `NULL` lorsqu'aucune émission n'est en cours.

## 9. Lire le contexte d'une émission

`GSignalInvocationHint` décrit l'émission en cours :

- `signal_id` identifie le signal ;
- `detail` contient le détail de cette émission ;
- `run_type` indique la phase d'exécution courante.

Le champ `run_type` peut contenir `G_SIGNAL_RUN_FIRST`, `G_SIGNAL_RUN_LAST`, `G_SIGNAL_RUN_CLEANUP` et, pour le premier appel de l'accumulateur, `G_SIGNAL_ACCUMULATOR_FIRST_RUN`.

Ce contexte est notamment transmis aux accumulateurs et aux hooks. Il permet d'écrire des outils génériques qui observent les émissions sans dépendre d'un type d'événement particulier.

Ne conservez pas un pointeur vers ce contexte après le callback : il décrit une émission en cours et n'est pas une structure détenue par l'application.

## 10. Remplacer un handler de classe

Un signal peut posséder un handler de classe, aussi appelé handler par défaut. Il est associé au signal lors de sa création. Un type dérivé peut remplacer ce handler pour ses propres instances.

`g_signal_override_class_handler()` associe directement une fonction C au handler de classe du signal pour le type dérivé :

```c
static void
viewer_special_file_class_init (ViewerSpecialFileClass *klass)
{
  g_signal_override_class_handler ("changed",
                                   VIEWER_TYPE_SPECIAL_FILE,
                                   G_CALLBACK (viewer_special_file_changed));
}
```

Le type transmis doit dériver du type qui a introduit le signal. Le remplacement ne modifie pas le comportement des instances du type parent ni des autres branches de la hiérarchie.

`g_signal_override_class_closure()` permet le même type d'opération avec une closure explicite. Cette forme est particulièrement utile aux bindings de langages.

Le remplacement d'un handler de classe n'est pas équivalent à connecter un callback avec `g_signal_connect()`. Le handler de classe occupe la phase définie par les indicateurs du signal, tandis qu'un handler utilisateur participe aux phases de connexion ordinaires ou « after ».

## 11. Chaîner vers le handler parent

Un handler de classe remplacé peut avoir besoin de conserver le comportement de la classe parente. GObject fournit deux fonctions :

- `g_signal_chain_from_overridden()` chaîne vers la closure de classe remplacée ;
- `g_signal_chain_from_overridden_handler()` chaîne vers le handler de classe remplacé en utilisant un callback explicite.

Exemple conceptuel :

```c
static void
viewer_special_file_changed (ViewerSpecialFile *self)
{
  /* Comportement spécifique au type dérivé. */

  g_signal_chain_from_overridden_handler (self);
}
```

Ces fonctions ne sont valides que depuis un handler de classe qui a effectivement remplacé une implémentation existante. Elles ne sont pas des mécanismes génériques pour appeler une fonction parente depuis n'importe quel callback.

Le chaînage doit respecter la signature exacte du signal, y compris les paramètres et la valeur de retour. Pour les signaux qui renvoient une valeur, la valeur calculée par le handler parent doit être propagée conformément au contrat du signal.

## 12. Créer un signal avec un handler de classe explicite

`g_signal_new_class_handler()` est une variante de `g_signal_new()` qui reçoit directement un callback pour le handler de classe. Elle évite d'exposer un offset de champ dans la structure de classe.

```c
static gboolean
viewer_file_can_close (ViewerFile *self)
{
  return viewer_file_is_idle (self);
}

static void
viewer_file_class_init (ViewerFileClass *klass)
{
  g_signal_new_class_handler ("can-close",
                              G_TYPE_FROM_CLASS (klass),
                              G_SIGNAL_RUN_LAST,
                              G_CALLBACK (viewer_file_can_close),
                              g_signal_accumulator_true_handled,
                              NULL,
                              NULL,
                              G_TYPE_BOOLEAN,
                              0);
}
```

L'accumulateur prédéfini `g_signal_accumulator_true_handled()` convient aux signaux booléens dont le premier résultat `TRUE` signifie que l'événement a été traité. Il arrête alors l'émission ; un résultat `FALSE` permet aux handlers suivants de s'exécuter.

Un autre accumulateur prédéfini, `g_signal_accumulator_first_wins()`, conserve le premier résultat et convient lorsque le premier handler qui fournit une réponse doit l'emporter.

Choisissez un accumulateur adapté à la sémantique du signal. Un accumulateur ne doit pas être ajouté uniquement pour rendre une valeur de retour disponible : il définit le contrat de combinaison des réponses de tous les handlers.

## 13. Indicateurs avancés des signaux

Les indicateurs `GSignalFlags` précisent le comportement du signal à sa création.

- `G_SIGNAL_RUN_FIRST`, `G_SIGNAL_RUN_LAST` et `G_SIGNAL_RUN_CLEANUP` choisissent la phase du handler de classe.
- `G_SIGNAL_DETAILED` autorise les détails dans les connexions et les émissions.
- `G_SIGNAL_ACTION` désigne un signal qui peut être émis directement par du code applicatif comme une méthode d'objet générique.
- `G_SIGNAL_NO_HOOKS` interdit les emission hooks pour ce signal.
- `G_SIGNAL_MUST_COLLECT` force la collecte des arguments des émissions variadiques, même si aucun handler n'est connecté.
- `G_SIGNAL_DEPRECATED` marque le signal comme obsolète et permet l'émission d'un avertissement avec les diagnostics activés.

Les indicateurs doivent être choisis au moment de l'enregistrement. Ils font partie du contrat du signal et ne doivent pas être modifiés à partir d'un handler utilisateur.

## 14. Emission hooks : observer toutes les instances

Un emission hook est associé à la définition d'un signal, et non à une instance particulière. Il est appelé lors de chaque émission du signal, quelle que soit l'instance émettrice.

```c
static gboolean
trace_file_signal (GSignalInvocationHint *hint,
                   guint                  n_values,
                   const GValue          *values,
                   gpointer               user_data)
{
  /* Observer le signal et ses paramètres. */
  return TRUE;
}
```

L'installation se fait avec `g_signal_add_emission_hook()`. La fonction renvoie un identifiant de hook qui doit être conservé pour le retirer avec `g_signal_remove_emission_hook()`.

Les hooks sont des outils d'observation globaux. Ils ne remplacent pas les handlers applicatifs et doivent rester légers : ils peuvent être exécutés très fréquemment et affecter toutes les instances du type.

Un signal marqué `G_SIGNAL_NO_HOOKS` n'accepte pas de hook. Le callback doit respecter la signature `GSignalEmissionHook` et ne doit pas conserver les pointeurs vers les valeurs de l'émission au-delà de sa durée de vie.

## 15. Émission et collecte des valeurs

Les fonctions d'émission existent en plusieurs variantes :

- `g_signal_emit()` utilise des arguments C variadiques ;
- `g_signal_emit_by_name()` identifie le signal par un nom détaillé ;
- `g_signal_emitv()` reçoit un tableau de `GValue` ;
- `g_signal_emit_valist()` reçoit une liste d'arguments variadiques déjà construite.

Les variantes qui utilisent `GValue` sont adaptées aux outils génériques et aux bindings. Elles demandent de respecter strictement les types, l'ordre et le nombre des valeurs.

La documentation distingue aussi le comportement des fonctions variadiques lorsque aucun handler n'est connecté : `g_signal_emit()` et `g_signal_emit_by_name()` réinitialisent la valeur de retour à sa valeur par défaut, contrairement à `g_signal_emitv()`. Si ce détail est important, choisissez la variante en connaissance de cause et testez le comportement attendu.

## 16. Règles de diagnostic et de conception

- Conserver les `handler_id` retournés par les fonctions de connexion.
- Associer chaque connexion à une responsabilité et à un point de nettoyage explicite.
- Utiliser `g_clear_signal_handler()` lorsque la version minimale de GLib le permet.
- Vérifier les retours de `g_signal_lookup()` avant toute émission.
- Employer `g_signal_query()` pour l'introspection, pas pour remplacer une conception typée.
- Ne bloquer et débloquer un handler que par paires équilibrées.
- Ne pas confondre un handler utilisateur avec le handler de classe.
- Ne chaîner vers le parent que depuis un handler de classe remplacé.
- Garder les emission hooks courts et retirer les hooks temporaires.
- Préférer les connexions locales et explicites aux recherches globales de handlers.

## Références officielles

- [GObject — Signals](https://docs.gtk.org/gobject/signals.html)
- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject.SignalQuery](https://docs.gtk.org/gobject/struct.SignalQuery.html)
- [GObject.SignalInvocationHint](https://docs.gtk.org/gobject/struct.SignalInvocationHint.html)
- [GObject.signal_query](https://docs.gtk.org/gobject/func.signal_query.html)
- [GObject.signal_lookup](https://docs.gtk.org/gobject/func.signal_lookup.html)
- [GObject.signal_parse_name](https://docs.gtk.org/gobject/func.signal_parse_name.html)
- [GObject.signal_handler_block](https://docs.gtk.org/gobject/func.signal_handler_block.html)
- [GObject.signal_handler_disconnect](https://docs.gtk.org/gobject/func.signal_handler_disconnect.html)
- [GObject.signal_override_class_handler](https://docs.gtk.org/gobject/func.signal_override_class_handler.html)
- [GObject.signal_chain_from_overridden_handler](https://docs.gtk.org/gobject/func.signal_chain_from_overridden_handler.html)
- [GObject.signal_add_emission_hook](https://docs.gtk.org/gobject/func.signal_add_emission_hook.html)
- [GObject.signal_accumulator_true_handled](https://docs.gtk.org/gobject/func.signal_accumulator_true_handled.html)
