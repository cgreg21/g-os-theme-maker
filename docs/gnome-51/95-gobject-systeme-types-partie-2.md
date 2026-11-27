# GObject : notions du système de types — deuxième partie

> Traduction française de la suite de la page officielle « Type System Concepts » de GObject 2.91.0. Cette partie couvre les types non instanciables, les types instanciables avec classe, la disposition des structures, l’initialisation et la destruction des classes, ainsi que la déclaration et l’initialisation des interfaces. Elle poursuit le chapitre 94 et ne constitue pas encore la traduction complète de la page source.

**Source originale :** [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)  
**Référence :** API 2.0, bibliothèque 2.91.0  
**Licence de la documentation de référence :** LGPL-2.1-or-later.

## Types fondamentaux non instanciables et sans classe

De nombreux types ne peuvent pas être instanciés par le système de types et ne possèdent pas de classe. La plupart sont des types fondamentaux simples, tels que `gchar`, et sont déjà enregistrés par GLib.

Dans le cas rare où il serait nécessaire d’enregistrer soi-même un type de cette catégorie, la structure `GTypeInfo` doit être initialisée avec des zéros. Ces types sont généralement fondamentaux :

```c
GTypeInfo info = {
  .class_size = 0,

  .base_init = NULL,
  .base_finalize = NULL,

  .class_init = NULL,
  .class_finalize = NULL,
  .class_data = NULL,

  .instance_size = 0,
  .n_preallocs = 0,
  .instance_init = NULL,

  .value_table = NULL,
};

static const GTypeValueTable value_table = {
  .value_init = value_init_long0,
  .value_free = NULL,
  .value_copy = value_copy_long0,
  .value_peek_pointer = NULL,

  .collect_format = "i",
  .collect_value = value_collect_int,
  .lcopy_format = "p",
  .lcopy_value = value_lcopy_char,
};

info.value_table = &value_table;

type = g_type_register_fundamental (G_TYPE_CHAR,
                                    "gchar",
                                    &info,
                                    &finfo,
                                    0);
```

L’existence de types non instanciables peut sembler inutile : à quoi sert un type dont on ne peut créer aucune instance ? La plupart de ces types sont utilisés avec des `GValue`. Un `GValue` est initialisé avec un entier, une chaîne ou une autre valeur, puis transmis en s’appuyant sur la `value_table` enregistrée pour le type.

Les `GValue` — et donc ces types fondamentaux simples — sont particulièrement utiles avec les propriétés d’objets et les signaux.

## Types instanciables avec classe : les objets

Les types enregistrés avec une classe et déclarés instanciables sont ceux qui ressemblent le plus à des objets. Les `GObject` sont les types instanciables avec classe les plus connus, mais d’autres types comparables, servant de base à des hiérarchies d’héritage, ont également été développés. Ils reposent tous sur les mécanismes fondamentaux décrits ici.

L’exemple suivant montre comment enregistrer un tel type fondamental d’objet dans le système de types, sans utiliser les fonctions de commodité de GObject :

```c
typedef struct {
  GObject parent_instance;

  /* Membres de l’instance */
  char *filename;
} ViewerFile;

typedef struct {
  GObjectClass parent_class;

  /* Membres de la classe */

  /* Première méthode : publique, pure et virtuelle */
  void (*open)  (ViewerFile  *self,
                 GError     **error);

  /* Deuxième méthode : publique et virtuelle */
  void (*close) (ViewerFile  *self,
                 GError     **error);
} ViewerFileClass;

#define VIEWER_TYPE_FILE (viewer_file_get_type ())

GType
viewer_file_get_type (void)
{
  static GType type = 0;

  if (type == 0) {
    const GTypeInfo info = {
      .class_size = sizeof (ViewerFileClass),
      .base_init = NULL,
      .base_finalize = NULL,
      .class_init = (GClassInitFunc) viewer_file_class_init,
      .class_finalize = NULL,
      .class_data = NULL,
      .instance_size = sizeof (ViewerFile),
      .n_preallocs = 0,
      .instance_init = (GInstanceInitFunc) viewer_file_init,
    };

    type = g_type_register_static (G_TYPE_OBJECT,
                                   "ViewerFile",
                                   &info, 0);
  }

  return type;
}
```

Au premier appel à `viewer_file_get_type()`, le type nommé `ViewerFile` est enregistré dans le système de types comme dérivant de `G_TYPE_OBJECT`.

Chaque objet doit définir deux structures : sa structure de classe et sa structure d’instance. Toutes les structures de classe doivent contenir une structure `GTypeClass` comme premier membre. Toutes les structures d’instance doivent contenir une structure `GTypeInstance` comme premier membre. Ces types C, déclarés dans `gtype.h`, sont définis ainsi :

```c
struct _GTypeClass
{
  GType g_type;
};

struct _GTypeInstance
{
  GTypeClass *g_class;
};
```

Ces contraintes permettent au système de types de garantir que chaque instance d’objet — représentée par un pointeur vers sa structure d’instance — contient dès ses premiers octets un pointeur vers la structure de classe correspondante.

### Disposition mémoire et héritage

Considérons un objet B qui hérite d’un objet A :

```c
/* Définitions de A */
typedef struct {
  GTypeInstance parent;
  int field_a;
  int field_b;
} A;

typedef struct {
  GTypeClass parent_class;
  void (*method_a) (void);
  void (*method_b) (void);
} AClass;

/* Définitions de B */
typedef struct {
  A parent;
  int field_c;
  int field_d;
} B;

typedef struct {
  AClass parent_class;
  void (*method_c) (void);
  void (*method_d) (void);
} BClass;
```

La norme C impose que le premier champ d’une structure commence au premier octet du tampon mémoire utilisé pour stocker ses membres. Le premier champ d’une instance de B est donc le premier champ de A, qui est lui-même le premier champ de `GTypeInstance` : `g_class`, un pointeur vers la structure de classe de B.

Grâce à ces règles, il est possible de retrouver le type de chaque instance :

```c
B *b;
b->parent.parent.g_class->g_type
```

Ou, de manière plus compacte :

```c
B *b;
((GTypeInstance *) b)->g_class->g_type
```

## Initialisation et destruction des objets GType

L’instanciation de ces types peut être réalisée avec `g_type_create_instance()`. Cette fonction recherche les informations associées au type demandé. La taille d’instance et la politique d’instanciation déclarées par le développeur sont ensuite utilisées pour obtenir un tampon destiné à contenir la structure de l’instance.

Si c’est la première instance de ce type qui est créée, le système de types doit également créer une structure de classe. Il alloue un tampon pour cette structure puis l’initialise. La première partie de la structure — celle qui contient la structure de classe parente — est initialisée en copiant le contenu de la structure de classe du parent. Le reste est initialisé à zéro. En l’absence de parent, toute la structure de classe est initialisée à zéro.

Le système de types appelle ensuite les fonctions `base_init` (`GBaseInitFunc`) en partant du type fondamental le plus haut dans la hiérarchie et en descendant jusqu’au type dérivé le plus spécifique. La fonction `class_init` (`GClassInitFunc`) de l’objet est appelée ensuite pour terminer l’initialisation de la structure de classe. Enfin, les interfaces de l’objet sont initialisées.

Lorsque le système de types dispose d’un pointeur vers une structure de classe initialisée, il affecte ce pointeur au champ de classe de l’instance, puis appelle les fonctions `instance_init` (`GInstanceInitFunc`) de la hiérarchie, du type fondamental le plus haut jusqu’au type dérivé le plus spécifique.

La destruction d’une instance par `g_type_free_instance()` est simple : la structure d’instance est rendue au pool d’instances lorsqu’il en existe un. Si c’était la dernière instance vivante du type, la classe est détruite.

La destruction d’une classe — parfois appelée finalisation dans le vocabulaire de GType — suit le processus inverse de son initialisation. Les interfaces sont détruites en premier. La fonction `class_finalize` (`GClassFinalizeFunc`) du type le plus dérivé est ensuite appelée. Enfin, les fonctions `base_finalize` (`GBaseFinalizeFunc`) sont appelées du type le plus dérivé vers le type fondamental le plus haut, puis la structure de classe est libérée.

Le processus d’initialisation et de finalisation de base ressemble à celui des constructeurs et destructeurs C++. Il ne faut toutefois pas confondre les deux mécanismes. GType ne fournit pas de mécanisme de destruction des instances. Il appartient au développeur de mettre en place une sémantique de destruction correcte au-dessus des mécanismes existants. C’est précisément ce que fait GObject.

### Ordre des opérations

Lors de la première création d’une instance d’un type donné :

1. GType crée et initialise la structure de classe.
2. Les fonctions `base_init` sont appelées dans l’ordre de l’héritage, du type fondamental vers le type cible.
3. La fonction `class_init` du type cible initialise sa structure de classe.
4. Les implémentations d’interfaces sont initialisées.
5. Pour chaque instance créée, les fonctions `instance_init` sont appelées du type fondamental vers le type le plus dérivé.

Lors de la libération de la dernière instance du type :

1. Les implémentations des interfaces sont détruites.
2. La fonction `class_finalize` du type cible est appelée.
3. Les fonctions `base_finalize` sont appelées dans l’ordre inverse de l’initialisation, du type le plus dérivé vers le type fondamental.
4. La structure de classe est libérée.

Ces fonctions concernent la durée de vie des structures de classe et d’interface. Elles ne remplacent pas la destruction des ressources propres à chaque instance.

## Types avec classe non instanciables : les interfaces

Les interfaces GType ressemblent beaucoup aux interfaces de Java. Elles permettent de décrire une API commune à laquelle plusieurs classes doivent se conformer. On peut comparer cela aux boutons lecture, pause et arrêt d’un équipement audio : une fois leur rôle connu, les mêmes commandes peuvent être utilisées sur un lecteur CD, un lecteur MP3 ou tout autre appareil qui les prend en charge.

Pour déclarer une interface, il faut enregistrer un type avec classe non instanciable qui dérive de `GTypeInterface`. Exemple :

```c
#define VIEWER_TYPE_EDITABLE viewer_editable_get_type ()

G_DECLARE_INTERFACE (ViewerEditable,
                     viewer_editable,
                     VIEWER,
                     EDITABLE,
                     GObject)

struct _ViewerEditableInterface {
  GTypeInterface parent;

  void (*save) (ViewerEditable  *self,
                GError         **error);
};

void viewer_editable_save (ViewerEditable  *self,
                           GError         **error);
```

La fonction publique `viewer_editable_save()` peut être implémentée en récupérant la table de méthodes de l’interface et en appelant la méthode correspondante. Le principe est le suivant :

```c
void
viewer_editable_save (ViewerEditable  *self,
                      GError         **error)
{
  ViewerEditableInterface *iface;

  g_return_if_fail (VIEWER_IS_EDITABLE (self));
  g_return_if_fail (error == NULL || *error == NULL);

  iface = VIEWER_EDITABLE_GET_IFACE (self);
  g_return_if_fail (iface->save != NULL);

  iface->save (self, error);
}
```

La fonction `viewer_editable_get_type()` enregistre un type nommé `ViewerEditable`, qui dérive de `G_TYPE_INTERFACE`. Toutes les interfaces doivent être des descendantes de `G_TYPE_INTERFACE` dans la hiérarchie des types.

Une interface est définie par une seule structure, dont le premier membre doit être une structure `GTypeInterface`. Cette structure contient les pointeurs vers les fonctions qui constituent les méthodes de l’interface. Il est recommandé de définir une fonction auxiliaire pour chaque méthode : elle appelle simplement la méthode correspondante de l’interface. `viewer_editable_save()` en est un exemple.

### Implémenter une interface

Lorsqu’aucune exigence particulière ne l’impose, la macro `G_IMPLEMENT_INTERFACE` permet d’implémenter une interface :

```c
static void
viewer_file_save (ViewerEditable *self,
                  GError         **error)
{
  g_print ("File implementation of editable interface save method.\n");
}

static void
viewer_file_editable_interface_init (ViewerEditableInterface *iface)
{
  iface->save = viewer_file_save;
}

G_DEFINE_TYPE_WITH_CODE (ViewerFile,
                         viewer_file,
                         G_TYPE_OBJECT,
                         G_IMPLEMENT_INTERFACE (VIEWER_TYPE_EDITABLE,
                                                viewer_file_editable_interface_init))
```

Si le code présente des exigences particulières, il est possible d’écrire une fonction `get_type` personnalisée pour enregistrer un GType qui dérive d’un objet GObject et implémente l’interface `ViewerEditable`.

L’enregistrement associe au type une structure `GInterfaceInfo` :

```c
struct _GInterfaceInfo
{
  GInterfaceInitFunc     interface_init;
  GInterfaceFinalizeFunc interface_finalize;
  gpointer               interface_data;
};
```

La fonction `g_type_add_interface_static()` indique au système de types que le type concerné implémente l’interface. La structure `GInterfaceInfo` fournit les callbacks d’initialisation et de finalisation de cette implémentation, ainsi que les données qui leur sont associées.

### Initialisation d’une interface

Lorsqu’un type instanciable avec classe qui implémente une interface est créé pour la première fois — directement ou en héritant d’une implémentation de sa classe parente — sa structure de classe est initialisée comme décrit précédemment. Les implémentations d’interfaces associées au type sont ensuite initialisées.

Le système alloue d’abord un tampon mémoire pour la structure de l’interface. La structure de l’interface parente est copiée dans ce nouveau tampon, puisqu’elle est déjà initialisée. Si l’interface n’a pas de parent, sa structure est initialisée à zéro.

Les champs `g_type` et `g_instance_type` sont ensuite renseignés :

- `g_type` reçoit le type de l’interface la plus dérivée ;
- `g_instance_type` reçoit le type le plus dérivé qui implémente cette interface.

La fonction `base_init` de l’interface est appelée, puis sa fonction `default_init`. Enfin, si le type a enregistré une implémentation de l’interface, la fonction `interface_init` de cette implémentation est appelée.

Lorsque plusieurs implémentations d’une interface sont initialisées, les fonctions `base_init` et `interface_init` sont appelées une fois pour chaque implémentation. Il est donc recommandé d’utiliser `default_init` pour initialiser l’interface elle-même : cette fonction n’est appelée qu’une seule fois pour l’interface, quel que soit le nombre de classes qui l’implémentent.

La macro `G_DEFINE_INTERFACE` permet de déclarer cette fonction :

```c
G_DEFINE_INTERFACE (ViewerEditable,
                    viewer_editable,
                    G_TYPE_OBJECT)

static void
viewer_editable_default_init (ViewerEditableInterface *iface)
{
  /* Ajouter ici les propriétés et les signaux de l’interface. */
}
```

Il est également possible d’enregistrer manuellement le type de l’interface avec `g_type_register_static()`. Dans ce cas, la fonction `default_init` est transmise comme fonction d’initialisation de classe dans `GTypeInfo`. L’initialisation globale de l’interface reste distincte de l’initialisation de chaque implémentation.

En résumé :

- `base_init` initialise la structure de l’interface pour chaque type instanciable qui l’implémente ; son usage est rarement nécessaire ;
- `default_init` enregistre les signaux et propriétés de l’interface et n’est appelée qu’une fois ;
- `interface_init` initialise les pointeurs de méthodes de chaque implémentation et est appelée pour chaque classe qui implémente l’interface.

### Destruction d’une interface

Lorsque la dernière instance d’un type instanciable qui a enregistré une implémentation d’interface est détruite, les implémentations de cette interface associées au type sont elles aussi détruites.

Pour détruire une implémentation, GType appelle d’abord sa fonction `interface_finalize`, puis la fonction `base_finalize` la plus dérivée de l’interface.

Les fonctions `interface_finalize` et `base_finalize` sont appelées exactement une fois pour la destruction de chaque implémentation. Si elles sont utilisées pour gérer une ressource partagée par plusieurs implémentations, il faut donc suivre explicitement le nombre d’implémentations concernées — par exemple au moyen d’un compteur statique — afin de ne détruire la ressource commune que lorsque ce compteur atteint zéro.

## Suite de la traduction

La suite de la page officielle décrit la classe de base `GObject`, la construction des instances, la gestion mémoire par comptage de références, les références faibles et les cycles, puis les propriétés, les signaux et les autres mécanismes de l’objet. Ces sections seront traduites dans les prochains chapitres.

## Références

- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject — Types](https://docs.gtk.org/gobject/types.html)
- [GObject — GObject Tutorial](https://docs.gtk.org/gobject/tutorial.html)
- [GObject — documentation de référence](https://docs.gtk.org/gobject/)
