# GObject : propriétés, GParamSpec et notifications

Ce chapitre traduit la section « Object properties » de la documentation officielle GObject 2.91.0, dans la page « Type System Concepts ». Il couvre la déclaration des propriétés, leur accès, la validation des valeurs et les notifications de changement. Les noms d’API, types et symboles C sont conservés sans traduction.

## Propriétés des objets

L’un des avantages de GObject est son mécanisme générique de lecture et d’écriture des propriétés d’un objet. Lorsqu’un objet est instancié, sa fonction `class_init` doit enregistrer les propriétés au moyen de `g_object_class_install_properties()`.

Pour comprendre le fonctionnement des propriétés, prenons un exemple concret.

### Déclarer les identifiants et les spécifications

Chaque propriété possède un identifiant numérique. Ces identifiants sont généralement déclarés dans une énumération. La valeur zéro est réservée à l’usage interne de GObject ; les identifiants de propriétés commencent donc à un.

```c
typedef enum
{
  PROP_FILENAME = 1,
  PROP_ZOOM_LEVEL,
  N_PROPERTIES
} ViewerFileProperty;

static GParamSpec *obj_properties[N_PROPERTIES] = { NULL, };
```

Le tableau `obj_properties` conserve les spécifications des propriétés. Chaque `GParamSpec` décrit les caractéristiques d’une propriété : son nom canonique, son type de valeur, ses limites éventuelles, sa valeur par défaut et ses indicateurs d’accès.

### Implémenter l’écriture d’une propriété

La méthode virtuelle `set_property` reçoit l’objet, l’identifiant de la propriété, une valeur générique `GValue` et la spécification `GParamSpec`.

```c
static void
viewer_file_set_property (GObject      *object,
                          guint         property_id,
                          const GValue *value,
                          GParamSpec   *pspec)
{
  ViewerFile *self = VIEWER_FILE (object);

  switch ((ViewerFileProperty) property_id)
    {
    case PROP_FILENAME:
      g_free (self->filename);
      self->filename = g_value_dup_string (value);
      g_print ("filename: %s\n", self->filename);
      break;

    case PROP_ZOOM_LEVEL:
      self->zoom_level = g_value_get_uint (value);
      g_print ("zoom level: %u\n", self->zoom_level);
      break;

    default:
      G_OBJECT_WARN_INVALID_PROPERTY_ID (object, property_id, pspec);
      break;
    }
}
```

Le code récupère l’objet concret à l’aide de la macro de conversion `VIEWER_FILE`, puis sélectionne le traitement à effectuer selon l’identifiant de propriété.

Pour la propriété `filename`, l’ancienne chaîne est libérée avant de dupliquer la nouvelle valeur depuis le `GValue`. Pour `zoom-level`, la valeur entière non signée est lue avec `g_value_get_uint()`.

Toute propriété inconnue doit être traitée avec `G_OBJECT_WARN_INVALID_PROPERTY_ID()`. Cette macro produit un avertissement indiquant que l’identifiant reçu n’est pas reconnu par la classe.

### Implémenter la lecture d’une propriété

La méthode virtuelle `get_property` remplit le `GValue` fourni par GObject avec la valeur actuelle de la propriété.

```c
static void
viewer_file_get_property (GObject    *object,
                          guint       property_id,
                          GValue     *value,
                          GParamSpec *pspec)
{
  ViewerFile *self = VIEWER_FILE (object);

  switch ((ViewerFileProperty) property_id)
    {
    case PROP_FILENAME:
      g_value_set_string (value, self->filename);
      break;

    case PROP_ZOOM_LEVEL:
      g_value_set_uint (value, self->zoom_level);
      break;

    default:
      G_OBJECT_WARN_INVALID_PROPERTY_ID (object, property_id, pspec);
      break;
    }
}
```

Les fonctions `g_value_set_string()` et `g_value_set_uint()` doivent correspondre au type déclaré dans la spécification de chaque propriété.

### Enregistrer les propriétés dans la classe

La fonction `class_init` affecte les méthodes virtuelles `set_property` et `get_property`, construit les spécifications des propriétés, puis les installe dans la classe.

```c
static void
viewer_file_class_init (ViewerFileClass *klass)
{
  GObjectClass *object_class = G_OBJECT_CLASS (klass);

  object_class->set_property = viewer_file_set_property;
  object_class->get_property = viewer_file_get_property;

  obj_properties[PROP_FILENAME] =
    g_param_spec_string ("filename",
                         "Filename",
                         "Name of the file to load and display from.",
                         NULL,
                         G_PARAM_CONSTRUCT_ONLY | G_PARAM_READWRITE);

  obj_properties[PROP_ZOOM_LEVEL] =
    g_param_spec_uint ("zoom-level",
                       "Zoom level",
                       "Zoom level to view the file at.",
                       0,
                       10,
                       2,
                       G_PARAM_READWRITE);

  g_object_class_install_properties (object_class,
                                     N_PROPERTIES,
                                     obj_properties);
}
```

La propriété `filename` est une chaîne dont la valeur par défaut est `NULL`. Elle porte les indicateurs `G_PARAM_CONSTRUCT_ONLY` et `G_PARAM_READWRITE` : elle peut être lue et écrite, mais uniquement pendant la construction de l’objet.

La propriété `zoom-level` est un entier non signé compris entre zéro et dix, avec une valeur par défaut de deux. Elle est accessible en lecture et en écriture après la construction.

La fonction `g_object_class_install_properties()` installe le tableau de spécifications dans la classe. Il existe également `g_object_class_install_property()` pour installer une propriété individuellement.

## GParamSpec : décrire et valider une propriété

`GParamSpec` encapsule les métadonnées nécessaires à la définition d’un paramètre, notamment les propriétés GObject. Chaque spécification indique le type de valeur attendu et les contraintes qui s’appliquent à cette valeur.

Les fonctions `g_param_spec_*` créent une spécification adaptée au type concerné. Parmi les familles disponibles figurent :

- `g_param_spec_boolean()` pour les booléens ;
- `g_param_spec_char()`, `g_param_spec_uchar()` pour les caractères numériques ;
- `g_param_spec_int()`, `g_param_spec_uint()`, `g_param_spec_int64()` et les variantes pour les entiers ;
- `g_param_spec_float()` et `g_param_spec_double()` pour les nombres flottants ;
- `g_param_spec_string()` pour les chaînes ;
- `g_param_spec_enum()` et `g_param_spec_flags()` pour les énumérations et ensembles de drapeaux ;
- `g_param_spec_object()` pour les propriétés contenant un objet ;
- `g_param_spec_boxed()` et `g_param_spec_variant()` pour les valeurs structurées correspondantes.

Les noms de propriétés sont constitués d’un ou plusieurs segments de lettres ASCII et de chiffres. Les segments sont séparés par un tiret ou un souligné. Le premier caractère doit être une lettre. Les deux séparateurs peuvent être utilisés lors de la création ou de la recherche d’une spécification, mais ils ne doivent pas être mélangés dans un même nom.

Le tiret (`-`) est la forme canonique et la plus efficace. L’utilisation du souligné (`_`) est déconseillée.

### Indicateurs des propriétés

Les valeurs `GParamFlags` déterminent les caractéristiques d’une propriété. Les plus courantes sont :

- `G_PARAM_READABLE` : propriété accessible en lecture ;
- `G_PARAM_WRITABLE` : propriété accessible en écriture ;
- `G_PARAM_READWRITE` : combinaison de lecture et d’écriture ;
- `G_PARAM_CONSTRUCT` : propriété définie pendant la construction ;
- `G_PARAM_CONSTRUCT_ONLY` : propriété modifiable uniquement pendant la construction ;
- `G_PARAM_LAX_VALIDATION` : validation stricte non exigée lors d’une conversion de valeur ;
- `G_PARAM_EXPLICIT_NOTIFY` : GObject n’émet pas automatiquement `notify` à chaque écriture ; l’implémentation doit notifier explicitement les changements ;
- `G_PARAM_DEPRECATED` : propriété obsolète, dont l’utilisation peut produire un avertissement avec les diagnostics activés.

Les indicateurs `G_PARAM_STATIC_NAME`, `G_PARAM_STATIC_NICK` et `G_PARAM_STATIC_BLURB` indiquent que les chaînes fournies pour le nom, le nom court et la description restent valides et inchangées pendant toute la durée de vie de la spécification. `G_PARAM_STATIC_STRINGS` regroupe ces trois indicateurs.

### Conversion et validation des valeurs

Lorsqu’un client appelle `g_object_set_property()`, GObject commence par vérifier que la propriété a été enregistrée dans la fonction `class_init` de la classe.

Le système parcourt ensuite la hiérarchie des classes, de la classe la plus dérivée jusqu’à la classe fondamentale, afin de retrouver celle qui a enregistré la propriété. Il tente ensuite de convertir le `GValue` fourni par le client vers un `GValue` dont le type correspond à celui de la propriété.

Par exemple, si le client fournit un `GValue` contenant un caractère signé alors que la propriété attend un entier non signé, `g_value_transform()` tente d’effectuer cette conversion. Sa réussite dépend de la présence d’une fonction de conversion adaptée.

Après la conversion, la valeur est vérifiée par `g_param_value_validate()`. Cette fonction s’assure que le contenu du `GValue` respecte les contraintes définies dans le `GParamSpec`.

Dans l’exemple précédent, la propriété `zoom-level` accepte les valeurs comprises entre zéro et dix. Une valeur égale à onze ne respecte pas cette plage et est donc refusée par le chemin de définition de propriété décrit dans la documentation.

Lorsque la valeur est valide, GObject appelle la méthode virtuelle `set_property` de la classe qui a enregistré la propriété. L’identifiant transmis à cette méthode est celui qui a été associé à la spécification lors de l’installation de la propriété.

### Lire et écrire une propriété

L’accès générique à une propriété s’effectue avec `g_object_set_property()` et `g_object_get_property()`. Ces fonctions utilisent des `GValue` et sont particulièrement adaptées aux bindings de langages.

```c
ViewerFile *file;
GValue val = G_VALUE_INIT;

file = g_object_new (VIEWER_TYPE_FILE, NULL);

g_value_init (&val, G_TYPE_UINT);
g_value_set_uint (&val, 11);

g_object_set_property (G_OBJECT (file), "zoom-level", &val);

g_value_unset (&val);
```

L’appel à `g_value_unset()` libère les ressources détenues par le conteneur `GValue`. Il faut toujours respecter le type attendu par la propriété et initialiser le `GValue` avec un type compatible.

Après la mise à jour par `set_property`, GObject émet le signal `notify` pour la propriété modifiée, sauf si les notifications ont été temporairement gelées.

## Notifications de modification

Le signal `notify` est émis lorsqu’une propriété est définie au moyen de `g_object_set_property()`, `g_object_set()` ou d’une fonction apparentée.

La réception du signal ne garantit pas, à elle seule, que la valeur ait réellement changé. Sans l’indicateur `G_PARAM_EXPLICIT_NOTIFY`, un appel à `g_object_set_property()` peut provoquer une notification même lorsque la nouvelle valeur est identique à l’ancienne.

Avec `G_PARAM_EXPLICIT_NOTIFY`, l’implémentation doit appeler explicitement `g_object_notify()` ou `g_object_notify_by_pspec()`. La pratique habituelle consiste à n’émettre la notification que lorsque la valeur a effectivement changé.

### Notifier une propriété

Depuis le code de la classe qui a enregistré la propriété, il est préférable d’utiliser `g_object_notify_by_pspec()` lorsque la spécification est déjà disponible. Cette fonction évite de rechercher la propriété à partir de son nom.

```c
static void
viewer_file_set_zoom_level (ViewerFile *self,
                            guint       zoom_level)
{
  if (self->zoom_level == zoom_level)
    return;

  self->zoom_level = zoom_level;

  g_object_notify_by_pspec (G_OBJECT (self),
                            obj_properties[PROP_ZOOM_LEVEL]);
}
```

La fonction `g_object_notify()` reste disponible lorsque le nom canonique de la propriété est connu. Les deux fonctions déclenchent le signal `notify` correspondant.

### Écouter une propriété précise

Le signal `notify` est un signal détaillé. Il est possible de filtrer les notifications à l’aide du nom canonique de la propriété dans le détail du signal :

```c
g_signal_connect (file,
                  "notify::zoom-level",
                  G_CALLBACK (on_zoom_level_changed),
                  user_data);
```

Le callback reçoit notamment le `GParamSpec` de la propriété concernée. Il est important d’utiliser le nom canonique de la propriété dans la chaîne de détail.

La notification est généralement utilisée pour observer une propriété particulière sans devoir traiter toutes les modifications de l’objet.

### Geler et réactiver les notifications

`g_object_freeze_notify()` suspend temporairement l’émission des notifications de propriétés sur un objet.

Les modifications réalisées pendant cette période ne sont pas perdues. Lorsque `g_object_thaw_notify()` est appelé, les notifications en attente sont émises. Plusieurs modifications d’une même propriété sont regroupées en une seule notification.

Ce mécanisme ne suspend que les notifications de propriétés : il ne constitue pas un système général de mise en attente de tous les signaux GObject.

## Accéder à plusieurs propriétés à la fois

La gestion manuelle des `GValue` est rarement nécessaire dans le code applicatif. Les fonctions variadiques `g_object_set()` et `g_object_get()` permettent respectivement de définir et de lire plusieurs propriétés en un seul appel.

```c
ViewerFile *file;

file = /* ... */;

g_object_set (G_OBJECT (file),
              "zoom-level", 6,
              "filename", "~/some-file.txt",
              NULL);
```

Chaque propriété modifiée provoque une notification `notify`, sous réserve des règles de notification et de gel décrites précédemment.

Les fonctions `g_object_get()` et `g_object_get_valist()` permettent de lire plusieurs propriétés. Les variantes `g_object_set_valist()` et `g_object_get_valist()` acceptent une liste d’arguments de type `va_list`.

Ces fonctions de haut niveau ont une limite importante : elles ne renvoient pas de valeur de retour permettant de signaler une erreur de type ou de plage. Il faut donc respecter précisément le type et la taille de chaque argument. Passer un entier à une propriété qui attend un nombre flottant peut décaler l’interprétation des arguments suivants. Omettre le `NULL` final conduit à un comportement indéfini.

Les fonctions `g_object_new()`, `g_object_newv()` et `g_object_new_valist()` suivent un principe similaire : elles analysent les paramètres variadiques fournis par l’appelant et appliquent les propriétés après la construction de l’objet. Une notification est émise pour chaque propriété définie.

## Règles pratiques

- Déclarer les identifiants de propriétés à partir de un ; zéro est réservé à GObject.
- Stocker les `GParamSpec` dans un tableau indexé par les identifiants de propriétés.
- Utiliser des noms canoniques en minuscules séparées par des tirets.
- Choisir une fonction `g_param_spec_*` adaptée au type réel de la propriété.
- Définir les limites et la valeur par défaut au moment de créer la spécification.
- Vérifier que les fonctions `g_value_get_*` et `g_value_set_*` correspondent au type de la propriété.
- Utiliser `G_PARAM_CONSTRUCT_ONLY` pour les valeurs qui ne doivent être définies qu’à la construction.
- Utiliser `G_PARAM_EXPLICIT_NOTIFY` si la classe doit maîtriser précisément le moment où les changements sont notifiés.
- Préférer `g_object_notify_by_pspec()` dans le code interne de la classe.
- Terminer les appels variadiques à `g_object_set()` et `g_object_get()` par `NULL` et respecter les types attendus.

## Références

- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject.ParamSpec](https://docs.gtk.org/gobject/class.ParamSpec.html)
- [GObject.ParamFlags](https://docs.gtk.org/gobject/flags.ParamFlags.html)
- [GObject.Object::notify](https://docs.gtk.org/gobject/signal.Object.notify.html)
- [GObject.Object.notify_by_pspec](https://docs.gtk.org/gobject/method.Object.notify_by_pspec.html)
- [Tutoriel GObject](https://docs.gtk.org/gobject/tutorial.html)
