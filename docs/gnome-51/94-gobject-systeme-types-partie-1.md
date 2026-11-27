# GObject : notions du système de types — première partie

> Traduction française de la documentation officielle « Type System Concepts » de GObject 2.91.0. Cette première partie couvre l’introduction, les motivations de l’interopérabilité, le système de types dynamique, les valeurs génériques, les conventions de nommage et la conversion des noms. Elle s’arrête avant les types fondamentaux non instanciables. Les parties suivantes poursuivront la même page source, sans présenter ce découpage comme une traduction complète de la page entière.

**Source originale :** [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)  
**Référence :** API 2.0, bibliothèque 2.91.0  
**Licence de la documentation de référence :** LGPL-2.1-or-later, telle qu’indiquée par le projet GObject.

## Introduction

La plupart des langages de programmation modernes possèdent leur propre système d’objets natif ainsi que des constructions fondamentales supplémentaires. De la même manière que GLib fournit l’implémentation de types et d’algorithmes fondamentaux — listes chaînées, tables de hachage, etc. — le système d’objets GLib fournit à C un cadre orienté objet flexible, extensible et volontairement facile à interfacer avec d’autres langages.

Ses principaux éléments sont les suivants :

- un système de types générique permettant d’enregistrer des types arbitraires, dérivés par héritage simple, avec des hiérarchies plates ou profondes, ainsi que des interfaces pour les types structurés. Il prend en charge la création, l’initialisation et la gestion mémoire des structures d’objets et de classes, maintient les relations parent-enfant et gère les implémentations dynamiques. Les implémentations propres aux types peuvent ainsi être relocalisées ou déchargées pendant l’exécution ;
- un ensemble d’implémentations de types fondamentaux, notamment les entiers, les nombres flottants et les énumérations ;
- une implémentation fondamentale de référence servant de base aux hiérarchies d’objets : le type fondamental GObject ;
- un système de signaux permettant de personnaliser très librement les méthodes virtuelles ou surchargeables des objets et fournissant un mécanisme puissant de notification ;
- un système extensible de paramètres et de valeurs, prenant en charge les types fondamentaux disponibles et permettant de manipuler génériquement les propriétés des objets ou d’autres types paramétrés.

## Contexte

GObject et son système de types de plus bas niveau, GType, sont utilisés par GTK et par la plupart des bibliothèques GNOME pour fournir :

- des API orientées objet écrites en C ;
- des bindings d’API automatiques et transparents vers d’autres langages compilés ou interprétés.

De nombreux développeurs connaissent les langages exclusivement compilés ou exclusivement interprétés de manière dynamique, mais moins les difficultés liées à l’interopérabilité entre langages. Cette introduction expose ces difficultés et présente brièvement la solution retenue par GLib.

Les sections suivantes détaillent le fonctionnement de GType et de GObject et expliquent leur utilisation depuis le langage C. Il faut garder à l’esprit que l’accès aux objets C depuis d’autres langages interprétés constituait l’un des objectifs majeurs de conception. Cela permet souvent de comprendre certaines API et fonctionnalités qui peuvent sembler inutilement complexes si l’on ne considère que le point de vue du développeur C.

### Types de données et programmation

On peut considérer qu’un langage de programmation sert essentiellement à créer des types de données et à les manipuler. La plupart des langages fournissent plusieurs types natifs et quelques mécanismes primitifs permettant de construire des types plus complexes à partir de ces types de base.

En C, le langage fournit notamment les types `char`, `long` et les pointeurs. Lors de la compilation, le compilateur associe ces types du langage aux types machine de l’architecture cible. Dans un interpréteur C — à supposer qu’il en existe un — le programme d’interprétation associerait les types du langage aux types machine de la cible pendant l’exécution, ou juste avant celle-ci s’il utilisait un compilateur à la volée (JIT).

Perl et Python sont des langages interprétés qui ne proposent pas réellement de déclarations de types comparables à celles du C. Leurs variables peuvent être manipulées sans déclaration préalable de leur type : celui-ci est déterminé lors de la première affectation ou lors de la première opération qui impose un type. L’interpréteur fournit souvent aussi de nombreuses conversions automatiques entre types.

Par exemple, en Perl, une variable contenant un entier peut être convertie automatiquement en chaîne selon le contexte :

```perl
my $tmp = 10;
print "this is an integer converted to a string:" . $tmp . "\n";
```

Il reste bien entendu possible de demander explicitement une conversion lorsque les conversions automatiques du langage ne correspondent pas au résultat attendu.

### Exporter une API C

Les API C sont définies par un ensemble de fonctions et de variables globales généralement exportées depuis un binaire. Une fonction C possède un nombre quelconque d’arguments et une seule valeur de retour. Elle est donc identifiée de manière unique par son nom et par les types C décrivant ses arguments et sa valeur de retour. Les variables globales exportées sont identifiées de la même façon, par leur nom et leur type.

Une API C se réduit ainsi à un ensemble de noms auxquels sont associés des types. Si l’on connaît la convention d’appel des fonctions et la correspondance entre les types C et les types machine de la plateforme, il est possible de résoudre le nom d’une fonction pour localiser son code en mémoire, de construire une liste d’arguments valide, puis d’appeler cette fonction C.

Voici un exemple de fonction C et du code assembleur x86 32 bits que GCC peut produire sur Linux :

```c
static void
function_foo (int foo)
{
}

int
main (int   argc,
      char *argv[])
{
    function_foo (10);
    return 0;
}
```

```asm
push   $0xa
call   0x80482f4 <function_foo>
```

Cet assembleur est direct : la première instruction empile la valeur hexadécimale `0xa` (soit 10 en décimal) comme entier de 32 bits, puis appelle `function_foo`. Les appels de fonctions C sont donc traduits par GCC en appels natifs, ce qui constitue l’une des implémentations les plus rapides possibles.

Pour appeler cette fonction C depuis un programme Python, l’interpréteur Python doit :

- trouver l’emplacement de la fonction, ce qui implique probablement de localiser le binaire qui l’exporte ;
- charger son code dans une mémoire exécutable ;
- convertir les paramètres Python en paramètres compatibles avec C ;
- effectuer l’appel en respectant la convention d’appel correcte ;
- convertir la valeur de retour C en une valeur utilisable par Python.

Ce processus est complexe. Plusieurs approches permettent de le rendre automatique et transparent pour les développeurs C et Python :

- écrire manuellement une grande quantité de code de liaison (« glue code »), fonction par fonction, afin de convertir les paramètres de Python vers C et les valeurs de retour de C vers Python. Ce code est ensuite lié à l’interpréteur, qui peut alors exposer des fonctions Python déléguant leur travail aux fonctions C ;
- générer automatiquement ce code de liaison à l’aide d’un compilateur spécialisé qui lit la signature originale de chaque fonction.

GLib utilise une autre approche : la bibliothèque GType conserve à l’exécution une description de tous les objets manipulés par le programme. Cette bibliothèque de types dynamique est ensuite utilisée par du code de liaison générique pour convertir automatiquement les paramètres et les conventions d’appel entre différents environnements d’exécution.

Le principal avantage de GType est que le code de liaison situé à la frontière entre les environnements d’exécution n’a besoin d’être écrit qu’une seule fois. Plusieurs implémentations génériques permettent ainsi d’utiliser directement des objets C fondés sur GType depuis différents langages, avec très peu de travail et sans devoir générer manuellement ou automatiquement d’énormes quantités de code de liaison.

Cet objectif d’interopérabilité a fortement influencé l’ensemble de la bibliothèque GType/GObject. Les développeurs C risquent d’être surpris par la complexité de certaines fonctionnalités s’ils oublient que GType et GObject n’ont pas seulement été conçus pour fournir des mécanismes orientés objet au C : ils ont aussi été conçus pour permettre une interopérabilité transparente entre langages.

## Le système de types dynamique de GLib

Un type manipulé par le système de types GLib est une notion beaucoup plus générale que ce que l’on désigne habituellement par « type objet ». On le comprend mieux en examinant les structures et les fonctions utilisées pour enregistrer de nouveaux types.

```c
typedef struct _GTypeInfo GTypeInfo;

struct _GTypeInfo
{
  /* Types avec interface, classe ou instances */
  guint16                class_size;

  GBaseInitFunc          base_init;
  GBaseFinalizeFunc      base_finalize;

  /* Types avec classe ou instances */
  GClassInitFunc         class_init;
  GClassFinalizeFunc     class_finalize;
  gconstpointer          class_data;

  /* Types instanciables */
  guint16                instance_size;
  guint16                n_preallocs;
  GInstanceInitFunc      instance_init;

  /* Gestion des valeurs */
  const GTypeValueTable *value_table;
};

GType
g_type_register_static (GType            parent_type,
                        const gchar     *type_name,
                        const GTypeInfo *info,
                        GTypeFlags       flags);

GType
g_type_register_fundamental (GType                       type_id,
                             const gchar                *type_name,
                             const GTypeInfo            *info,
                             const GTypeFundamentalInfo *finfo,
                             GTypeFlags                  flags);
```

Les fonctions C `g_type_register_static()`, `g_type_register_dynamic()` et `g_type_register_fundamental()`, déclarées dans `gtype.h` et implémentées dans `gtype.c`, servent à enregistrer un nouveau GType dans le système de types du programme. Il est peu probable que vous ayez besoin de `g_type_register_fundamental()` ; la dernière partie de la documentation explique néanmoins comment créer de nouveaux types fondamentaux.

Les types fondamentaux sont des types de premier niveau qui ne dérivent d’aucun autre type. Les autres types, non fondamentaux, dérivent d’un type parent. Lors de son initialisation, le système de types initialise ses structures internes et enregistre plusieurs types essentiels : certains sont fondamentaux, d’autres dérivent de ces types fondamentaux.

Les types fondamentaux et non fondamentaux sont caractérisés par :

- la taille de leur classe, indiquée par le champ `class_size` de `GTypeInfo` ;
- leurs fonctions d’initialisation de classe, analogues aux constructeurs C++, indiquées par `base_init` et `class_init` ;
- leurs fonctions de finalisation de classe, analogues aux destructeurs C++, indiquées par `base_finalize` et `class_finalize` ;
- la taille de leurs instances, indiquée par `instance_size` ;
- leur politique d’instanciation, indiquée par `n_preallocs` ;
- leurs fonctions de copie, décrites par `value_table` ;
- leurs indicateurs de caractéristiques, décrits par `GTypeFlags`.

Les types fondamentaux sont également définis par un ensemble de `GTypeFundamentalFlags`, stockés dans une structure `GTypeFundamentalInfo`. Les types non fondamentaux sont en outre caractérisés par leur type parent, transmis au paramètre `parent_type` de `g_type_register_static()` ou de `g_type_register_dynamic()`.

## Fonctions de copie

Le point commun essentiel entre tous les types GLib — fondamentaux ou non, avec ou sans classe, instanciables ou non — est qu’ils peuvent tous être manipulés au moyen d’une API unique de copie et d’affectation.

La structure `GValue` sert de conteneur abstrait pour ces types. Son API simple, déclarée dans `gobject/gvalue.h`, permet d’appeler les fonctions `value_table` enregistrées lors de l’inscription du type. Par exemple, `g_value_copy()` copie le contenu d’un `GValue` dans un autre. Le principe ressemble à une affectation C++ qui invoquerait un opérateur de copie pour remplacer la copie bit à bit habituelle des structures ou classes C/C++.

L’exemple suivant montre la copie d’un entier non signé de 64 bits, puis celle d’un pointeur vers une instance GObject :

```c
static void test_int (void)
{
  GValue a_value = G_VALUE_INIT;
  GValue b_value = G_VALUE_INIT;
  guint64 a, b;

  a = 0xdeadbeef;

  g_value_init (&a_value, G_TYPE_UINT64);
  g_value_set_uint64 (&a_value, a);

  g_value_init (&b_value, G_TYPE_UINT64);
  g_value_copy (&a_value, &b_value);

  b = g_value_get_uint64 (&b_value);
  if (a == b) {
    g_print ("Yay !! 10 lines of code to copy around a uint64.\n");
  } else {
    g_print ("Are you sure this is not a Z80 ?\n");
  }
}

static void test_object (void)
{
  GObject *obj;
  GValue obj_vala = G_VALUE_INIT;
  GValue obj_valb = G_VALUE_INIT;

  obj = g_object_new (VIEWER_TYPE_FILE, NULL);

  g_value_init (&obj_vala, VIEWER_TYPE_FILE);
  g_value_set_object (&obj_vala, obj);
  g_value_init (&obj_valb, G_TYPE_OBJECT);

  /* Pour G_TYPE_OBJECT, g_value_copy() copie la référence.
   * Elle appelle donc g_object_ref().
   * Cette affectation fonctionne car VIEWER_TYPE_FILE
   * est un G_TYPE_OBJECT.
   */
  g_value_copy (&obj_vala, &obj_valb);

  g_object_unref (G_OBJECT (obj));
  g_object_unref (G_OBJECT (obj));
}
```

Il est important de noter que la sémantique exacte des opérations de copie n’est pas définie de manière uniforme : elle dépend de l’implémentation de la fonction de copie. Certaines implémentations peuvent allouer un nouveau bloc mémoire puis y copier les données sources. D’autres peuvent simplement incrémenter le compteur de références de l’instance et copier la référence dans le nouveau `GValue`.

La table de valeurs utilisée pour définir ces fonctions de copie est documentée par `GTypeValueTable`.

En pratique, il est très rare d’avoir à fournir soi-même une `value_table` lors de l’enregistrement d’un type, car les types non fondamentaux héritent de la table de valeurs de leur type parent.

## Conventions

Lors de la création de types destinés à être exportés dans un fichier d’en-tête, plusieurs conventions doivent être respectées :

- les noms de types, y compris les noms d’objets, doivent comporter au moins trois caractères et commencer par une lettre ASCII ou un caractère souligné ;
- les noms de fonctions suivent le modèle `objet_methode` : pour appeler la méthode `save` sur une instance de type `file`, on utilise `file_save` ;
- un préfixe doit éviter les conflits de noms entre projets. Si votre bibliothèque ou application s’appelle `Viewer`, préfixez toutes ses fonctions par `viewer_`, par exemple `viewer_file_save` ;
- le préfixe doit être un seul terme et ne doit pas contenir de majuscules après sa première lettre : préférez `Exampleprefix` à `ExamplePrefix` ;
- cette règle permet de générer automatiquement et sans ambiguïté les noms en minuscules séparées par des soulignés à partir des noms en casse mixte. Voir la section consacrée à la conversion des noms ;
- les préfixes composés de plusieurs termes sont possibles si des arguments supplémentaires sont transmis aux outils de typage et d’introspection, mais il est préférable d’éviter cette nécessité ;
- les noms de classes et d’objets peuvent, eux, contenir plusieurs termes, par exemple `LocalFile` ;
- créez une macro nommée `PREFIX_TYPE_OBJECT` qui renvoie toujours le `GType` associé. Pour un objet `File` dans l’espace de noms `Viewer`, utilisez `VIEWER_TYPE_FILE`. Cette macro repose sur une fonction nommée `prefix_object_get_type`, par exemple `viewer_file_get_type` ;
- utilisez `G_DECLARE_FINAL_TYPE` ou `G_DECLARE_DERIVABLE_TYPE` pour déclarer les autres macros conventionnelles de l’objet.

Les macros usuelles sont les suivantes :

- `PREFIX_OBJECT (obj)` : renvoie un pointeur de type `PrefixObject`. Cette macro réalise une conversion de type explicite, vérifie le type statiquement et effectue également une vérification dynamique à l’exécution. Ces contrôles dynamiques peuvent être désactivés dans les compilations de production. Pour notre exemple, il s’agirait de `VIEWER_FILE (obj)` ;
- `PREFIX_OBJECT_CLASS (klass)` : réalise l’équivalent de la conversion précédente pour les structures de classe, avec vérification dynamique du type. Elle renvoie un pointeur vers une structure de classe `PrefixObjectClass`, par exemple `VIEWER_FILE_CLASS` ;
- `PREFIX_IS_OBJECT (obj)` : renvoie un booléen indiquant si le pointeur d’instance est non nul et correspond au type `OBJECT`, par exemple `VIEWER_IS_FILE` ;
- `PREFIX_IS_OBJECT_CLASS (klass)` : indique si le pointeur de classe correspond à une classe de type `OBJECT`, par exemple `VIEWER_IS_FILE_CLASS` ;
- `PREFIX_OBJECT_GET_CLASS (obj)` : renvoie le pointeur vers la structure de classe associée à une instance, avec les mêmes garanties de vérification statique et dynamique, par exemple `VIEWER_FILE_GET_CLASS`.

L’implémentation de ces macros est simple : `gtype.h` fournit plusieurs macros faciles à utiliser. Pour notre exemple, la déclaration se résume à :

```c
#define VIEWER_TYPE_FILE viewer_file_get_type()
G_DECLARE_FINAL_TYPE (ViewerFile, viewer_file, VIEWER, FILE, GObject)
```

Sauf besoin particulier, utilisez la macro `G_DEFINE_TYPE` pour définir une classe :

```c
G_DEFINE_TYPE (ViewerFile, viewer_file, G_TYPE_OBJECT)
```

Dans le cas contraire, la fonction `viewer_file_get_type` doit être implémentée manuellement :

```c
GType viewer_file_get_type (void)
{
  static GType type = 0;
  if (type == 0) {
    const GTypeInfo info = {
      /* À compléter. */
    };
    type = g_type_register_static (G_TYPE_OBJECT,
                                   "ViewerFile",
                                   &info, 0);
  }
  return type;
}
```

## Conversion des noms

Les outils GObject, en particulier ceux d’introspection, doivent pouvoir convertir sans ambiguïté les noms de types en casse mixte — par exemple `GNetworkMonitor` ou `MyViewerFile` — en préfixes de fonctions composés de minuscules et de soulignés — par exemple `g_network_monitor` ou `my_viewer_file`. Ces préfixes servent ensuite à former les noms de méthodes, comme `g_network_monitor_can_reach()` ou `my_viewer_file_get_type()`.

L’algorithme de conversion de la casse mixte vers les minuscules séparées par des soulignés fonctionne ainsi :

1. le résultat est une version en minuscules du nom d’entrée, dans laquelle zéro ou plusieurs séparations peuvent être insérées ;
2. à chaque séparation détectée dans le nom d’entrée, un souligné est ajouté au résultat ;
3. une séparation est insérée :
   - avant chaque caractère majuscule, après le premier caractère, lorsque le caractère précédent n’est pas une majuscule ;
   - avant le deuxième caractère lorsque celui-ci est une majuscule et que le premier l’est également ;
   - avant chaque caractère situé après le deuxième lorsque ce caractère et les deux caractères précédents sont des majuscules.

## Suite de la traduction

La suite de la page officielle traite les types fondamentaux non instanciables, les types instanciables avec classe, les interfaces, l’initialisation et la destruction des classes, puis les mécanismes de GObject. Elle sera traduite dans les chapitres suivants.

## Références

- [GObject — documentation de référence](https://docs.gtk.org/gobject/)
- [GObject — Type System Concepts](https://docs.gtk.org/gobject/concepts.html)
- [GObject — GObject Tutorial](https://docs.gtk.org/gobject/tutorial.html)
- [GLib — documentation de référence](https://docs.gtk.org/glib/)
