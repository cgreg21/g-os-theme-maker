# GObject : classe de base, construction et gestion mémoire

Ce chapitre traduit la section « The GObject base class » de la documentation officielle GObject 2.91.0, depuis sa présentation jusqu’aux cycles de références. Les noms d’API, types, champs et callbacks C sont conservés sans traduction.

## La classe de base GObject

Le chapitre précédent présentait en détail le système de types dynamique de GLib. La bibliothèque GObject fournit également une implémentation d’un type fondamental de base nommé `GObject`.

`GObject` est un type fondamental, doté d’une classe et instanciable. Il fournit :

- la gestion mémoire par comptage de références ;
- la construction et la destruction des instances ;
- des propriétés génériques propres à chaque objet, avec des fonctions de lecture et d’écriture ;
- un mécanisme simple d’utilisation des signaux.

Toutes les bibliothèques GNOME qui utilisent le système de types de GLib, notamment GTK et GStreamer, héritent de `GObject`. Il est donc important d’en comprendre le fonctionnement.

### Instanciation d’un objet

La famille de fonctions `g_object_new()` permet d’instancier tout GType qui hérite du type de base `GObject`. Ces fonctions s’assurent que les structures de classe et d’instance ont été correctement initialisées par le système de types de GLib, puis invoquent, à un moment donné, la méthode de classe `constructor`, chargée de :

- allouer et mettre à zéro la mémoire au moyen de `g_type_create_instance()` ;
- initialiser l’instance de l’objet avec ses propriétés de construction.

GObject garantit explicitement que tous les membres de classe et d’instance, à l’exception des champs qui pointent vers les structures parentes, sont initialisés à zéro.

Une fois toutes les opérations de construction terminées et les propriétés de construction définies, la méthode de classe `constructed` est appelée.

Les objets qui héritent de `GObject` peuvent redéfinir cette méthode. L’exemple suivant montre comment `ViewerFile` adapte le processus de construction de sa classe parente :

```c
#define VIEWER_TYPE_FILE viewer_file_get_type ()
G_DECLARE_FINAL_TYPE (ViewerFile, viewer_file, VIEWER, FILE, GObject)

struct _ViewerFile
{
  GObject parent_instance;

  /* Membres de l’instance */
  char *filename;
  guint zoom_level;
};

/* Crée viewer_file_get_type et définit viewer_file_parent_class. */
G_DEFINE_TYPE (ViewerFile, viewer_file, G_TYPE_OBJECT)

static void
viewer_file_constructed (GObject *obj)
{
  /* Mettre à jour l’état de l’objet à partir des propriétés de construction. */

  /* Toujours appeler la méthode constructed de la classe parente
   * pour terminer l’initialisation de l’objet. */
  G_OBJECT_CLASS (viewer_file_parent_class)->constructed (obj);
}

static void
viewer_file_finalize (GObject *obj)
{
  ViewerFile *self = VIEWER_FILE (obj);

  g_free (self->filename);

  /* Toujours appeler finalize dans la classe parente
   * pour terminer la destruction de l’objet. */
  G_OBJECT_CLASS (viewer_file_parent_class)->finalize (obj);
}

static void
viewer_file_class_init (ViewerFileClass *klass)
{
  GObjectClass *object_class = G_OBJECT_CLASS (klass);

  object_class->constructed = viewer_file_constructed;
  object_class->finalize = viewer_file_finalize;
}

static void
viewer_file_init (ViewerFile *self)
{
  /* Initialiser l’objet. */
}
```

L’utilisateur peut instancier un objet `ViewerFile` ainsi :

```c
ViewerFile *file = g_object_new (VIEWER_TYPE_FILE, NULL);
```

Lors de la première instanciation de ce type, la fonction `viewer_file_class_init` est appelée après toute fonction `viewer_file_base_class_init`. Cela garantit que la structure de classe du nouvel objet est correctement initialisée. Dans cet exemple, `viewer_file_class_init` redéfinit la méthode `constructed` en lui affectant `viewer_file_constructed`.

Une fois qu’il dispose d’un pointeur vers une structure de classe initialisée, `g_object_new()` appelle la méthode `constructor` de la classe pour créer une instance, si cette méthode a été redéfinie dans `viewer_file_class_init`. Les constructeurs redéfinis doivent appeler le constructeur de leur classe parente. Le pointeur `viewer_file_parent_class`, fourni par la macro `G_DEFINE_TYPE`, permet de retrouver cette classe parente et d’appeler son constructeur.

À un moment donné, le dernier constructeur de la chaîne appelle `g_object_constructor`. Cette fonction alloue le tampon mémoire de l’instance au moyen de `g_type_create_instance()`. La fonction `instance_init`, si elle a été enregistrée, est donc appelée à ce moment. Lorsque `instance_init` retourne, l’objet est entièrement initialisé et ses méthodes peuvent être appelées par l’utilisateur.

Lorsque `g_type_create_instance()` retourne, `g_object_constructor` définit les propriétés de construction — celles qui ont été transmises à `g_object_new()` — puis retourne au constructeur appelant.

L’ordre des appels effectués par `g_object_new()` peut être résumé ainsi :

1. **Première création d’une instance du type :** les fonctions `base_init` de la hiérarchie sont appelées, de la classe fondamentale à la classe la plus dérivée. Elles sont rarement nécessaires en pratique.
2. **Initialisation de la classe :** `class_init` initialise ou redéfinit les méthodes de classe, puis crée les signaux et propriétés propres à l’objet.
3. **Initialisation des interfaces :** les fonctions `base_init` et `interface_init` des interfaces concernées sont exécutées.
4. **À chaque appel à `g_object_new()` :** la méthode `GObjectClass->constructor` est appelée sur l’instance. Si un traitement particulier des propriétés de construction ou un singleton est nécessaire, cette méthode peut être redéfinie, mais elle doit appeler le constructeur de la classe parente. En cas de doute, ne redéfinissez pas `constructor`.
5. **Initialisation de l’instance :** `instance_init` est appelée pour chaque niveau de la hiérarchie, de la classe fondamentale à la classe la plus dérivée. C’est l’endroit privilégié pour initialiser une instance GObject avant que ses propriétés de construction soient définies.
6. **Fin de la construction :** la méthode `GObjectClass->constructed` est appelée après la définition de toutes les propriétés de construction. Elle permet d’effectuer les initialisations qui en dépendent. Cette étape n’a lieu que si le constructeur a retourné une nouvelle instance, et non, par exemple, une instance singleton existante.

Un détail mérite attention : techniquement, la méthode de classe `constructor` est appelée avant `instance_init`, puisque `g_object_constructor` appelle `g_type_create_instance()`. Toutefois, le code d’un constructeur redéfini par l’application s’exécute après `instance_init`, car ce constructeur doit d’abord appeler celui de sa classe parente avant d’effectuer son propre travail.

### Gestion mémoire des objets

L’API de gestion mémoire des GObjects peut sembler complexe, mais son principe est simple : fournir un modèle flexible fondé sur le comptage de références, intégrable dans des applications qui utilisent ou exigent d’autres modèles de gestion mémoire, comme le ramasse-miettes.

#### Comptage de références

Les fonctions `g_object_ref()` et `g_object_unref()` augmentent et diminuent respectivement le compteur de références. Ces fonctions sont sûres pour une utilisation depuis plusieurs threads.

`g_clear_object()` est une fonction utilitaire qui appelle `g_object_unref()` et remet également à `NULL` le pointeur transmis.

Le compteur de références est initialisé à un par `g_object_new()` : l’appelant est donc le propriétaire de l’unique référence créée. Si l’objet dérive de `GInitiallyUnowned`, cette référence est dite *flottante* et doit être « absorbée » (*sunk*) pour devenir une référence normale.

Lorsque le compteur atteint zéro, c’est-à-dire lorsque le dernier propriétaire appelle `g_object_unref()`, les méthodes de classe `dispose()` et `finalize()` sont invoquées.

Après l’appel à `finalize()`, `g_type_free_instance()` libère l’instance. Selon la politique d’allocation choisie lors de l’enregistrement du type avec l’une des fonctions `g_type_register_*()`, la mémoire de l’instance est libérée ou remise dans le pool d’instances du type.

Si l’instance libérée était la dernière de son type, la classe du type est ensuite détruite, comme décrit dans les sections consacrées aux types instanciables avec classe et aux interfaces.

Le cycle de destruction d’un GObject suit ces étapes :

- **Dernier appel à `g_object_unref()` pour une instance :** la méthode `dispose` de la classe concrète est appelée. À son retour, l’objet ne doit plus conserver de référence vers les objets membres. Il doit néanmoins rester suffisamment cohérent pour que les méthodes clientes puissent encore être appelées jusqu’à l’exécution de `finalize`, éventuellement avec un code d’erreur mais sans provoquer de violation mémoire. `dispose` peut être appelée plusieurs fois et doit appeler l’implémentation parente juste avant de retourner.
- **Finalisation de l’instance :** la méthode `finalize` de la classe concrète termine la destruction commencée par `dispose`. Elle n’est appelée qu’une seule fois et doit appeler l’implémentation parente juste avant de retourner.
- **Destruction des interfaces et de la classe :** les callbacks `interface_finalize`, `base_finalize` et `class_finalize`, puis les fonctions `base_finalize` de la hiérarchie, sont exécutés lorsque la dernière instance du type est détruite. Ces callbacks sont rarement utilisés en pratique.

#### Références faibles

Les références faibles permettent de surveiller la destruction d’un objet. `g_object_weak_ref()` ajoute un callback de surveillance sans conserver de référence forte vers l’objet. Ce callback est invoqué lorsque l’objet exécute sa méthode `dispose`.

Les références faibles enregistrées sur l’objet sont automatiquement supprimées lorsque l’instance est détruite. Il n’est donc pas nécessaire d’appeler `g_object_weak_unref()` depuis le callback `GWeakNotify`.

L’instance de l’objet n’est pas transmise au callback `GWeakNotify`, puisque l’objet a déjà été détruit. Le callback reçoit à la place un pointeur vers l’emplacement mémoire où se trouvait précédemment l’objet.

Les références faibles servent également à implémenter `g_object_add_weak_pointer()` et `g_object_remove_weak_pointer()`. Ces fonctions associent une référence faible à l’objet et garantissent que le pointeur fourni par l’utilisateur est remis à `NULL` lorsque l’objet est finalisé.

Enfin, `GWeakRef` permet d’utiliser des références faibles lorsque la sûreté vis-à-vis des threads est nécessaire.

#### Comptage de références et cycles

Le modèle de gestion mémoire de GObject a été conçu pour pouvoir s’intégrer facilement à du code utilisant un ramasse-miettes. C’est pourquoi la destruction se déroule en deux phases :

- la première phase, exécutée dans le gestionnaire `dispose()`, doit libérer toutes les références vers les objets membres ;
- la seconde phase, exécutée dans le gestionnaire `finalize()`, termine la destruction de l’objet.

Entre ces deux phases, les méthodes de l’objet doivent pouvoir être exécutées sans provoquer d’erreur du programme.

Cette destruction en deux étapes est particulièrement utile pour casser les cycles de références. La détection des cycles relève du code externe. Une fois un cycle détecté, ce code peut appeler `g_object_run_dispose()`. Cette fonction exécute le gestionnaire `dispose` de l’objet, qui libère ses références vers les autres objets et permet ainsi de casser les cycles existants.

Cela explique pourquoi le gestionnaire `dispose()` peut être appelé plusieurs fois. Considérons un cycle dans lequel l’objet A référence B et où B référence à son tour A. Si le cycle est détecté et que l’on souhaite détruire les deux objets, une solution consiste à appeler `g_object_run_dispose()` sur l’un d’eux.

Si A libère toutes ses références vers les autres objets, il libère notamment sa référence vers B. Si aucun autre objet ne possède B, cette opération supprime sa dernière référence et déclenche le gestionnaire `dispose` de B. Celui-ci libère à son tour sa référence vers A. Si cette référence était la dernière de A, le gestionnaire `dispose` de A est alors exécuté une seconde fois, avant que son gestionnaire `finalize` ne soit appelé.

Cet exemple peut sembler artificiel, mais il peut réellement se produire lorsque des GObjects sont manipulés par des bindings de langages. Il est donc essentiel de respecter les règles de destruction des objets.

## Règles pratiques

- Utiliser `instance_init` pour initialiser l’état de base de l’instance.
- Utiliser `constructed` lorsque l’initialisation dépend des propriétés de construction.
- Réserver `dispose` à la libération des références vers d’autres objets ; rendre son exécution répétée sans danger.
- Utiliser `finalize` pour libérer les ressources propres à l’instance, comme les chaînes allouées avec `g_strdup()`.
- Appeler systématiquement l’implémentation de la classe parente dans les méthodes virtuelles redéfinies.
- Utiliser `GWeakRef` lorsqu’une référence faible doit être manipulée de manière sûre entre plusieurs threads.
- Prévoir explicitement la rupture des cycles de références ; le comptage de références ne détecte pas les cycles à lui seul.

## Références

- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject.Object — classe de base](https://docs.gtk.org/gobject/class.Object.html)
- [GObject — tutoriel](https://docs.gtk.org/gobject/tutorial.html)
- [GObject.Object.weak_ref](https://docs.gtk.org/gobject/method.Object.weak_ref.html)

