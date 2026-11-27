# Chaînes de format GVariant

> Traduction française de la page officielle « GVariant Format Strings ».
> Namespace API : GLib 2.0. Version de bibliothèque affichée : **2.91.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice de chaque fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/gvariant-format-strings.html

## Conversions d’arguments variables

Cette page décrit les conversions d’arguments variables avec `GVariant`. Les conversions sont déterminées par des chaînes de format, qui établissent une correspondance bidirectionnelle entre une valeur `GVariant` unique et une ou plusieurs valeurs C.

La conversion de valeurs C vers une valeur `GVariant` est effectuée avec `g_variant_new()`. La conversion d’une valeur `GVariant` vers des valeurs C est effectuée avec `g_variant_get()`.

## Syntaxe

Les formes suivantes constituent l’ensemble des formes valides de chaînes de format GVariant décrites par cette page. Aucune autre forme n’est valide. La syntaxe est susceptible d’être étendue à l’avenir.

Une chaîne de format valide est l’une des formes suivantes :
- une chaîne de type quelconque ;
- une chaîne de type précédée de `@` ;
- l’une des formes `&s`, `&o`, `&g`, `^as`, `^a&s`, `^ao`, `^a&o`, `^ay`, `^&ay`, `^aay` ou `^a&ay` ;
- n’importe quelle chaîne de format précédée de `m` ;
- une séquence de zéro ou plusieurs chaînes de format concaténées et placées entre parenthèses ;
- une accolade ouvrante, suivie de deux chaînes de format, puis d’une accolade fermante. La première chaîne doit correspondre à un type autorisé comme type de clé d’un dictionnaire.

## Symboles

- `b`, `y`, `n`, `q`, `i`, `u`, `x`, `t`, `h`, `d` : construction ou décomposition des types booléens, octets et numériques ;
- `s`, `o`, `g` : construction ou décomposition des types chaîne ;
- `v` : construction ou décomposition des types variant ;
- `a` : construction ou décomposition des tableaux ;
- `m` : construction ou décomposition des types maybe ;
- `()` : construction ou décomposition des tuples ;
- `{}` : construction ou décomposition des entrées de dictionnaire ;
- `@` : préfixe d’une chaîne de type GVariant, et non d’une chaîne de format. Ainsi, `as` est valide, mais `@^as` ne l’est pas. Il indique qu’un pointeur vers un `GVariant` doit être utilisé à la place du ou des types C habituels. Avec `g_variant_new()`, il faut fournir un pointeur `(GVariant *)` non nul ; si la référence est flottante, la propriété est prise comme avec `g_variant_ref_sink()`. Avec `g_variant_get()`, il faut fournir un pointeur vers un `(GVariant *)` destiné à recevoir la valeur par référence, ou `NULL` pour ignorer la valeur ;
- `*`, `?`, `r` : équivalents respectifs de `@*`, `@?` et `r`. Ils permettent notamment d’utiliser les chaînes de type GVariant comme chaînes de format ;
- `&` : préfixe d’une chaîne de type GVariant, pas d’une chaîne de format. `&s` est valide. Il demande d’utiliser un pointeur C vers les données sérialisées à la place du type C habituel ;
- `^` : préfixe réservé à certaines formes de chaînes de format, décrites dans la section des conversions pratiques.

## Types numériques

Caractères : `b`, `y`, `n`, `q`, `i`, `u`, `x`, `t`, `h`, `d`.

Lorsqu’il rencontre l’un de ces caractères, `g_variant_new()` attend comme argument le type C correspondant. `g_variant_get()` attend un pointeur vers ce type C, ou `NULL` si la valeur doit être ignorée.

Correspondance des types :
- `b` : `gboolean` ;
- `y` : `guchar` ;
- `n` : `gint16` ;
- `q` : `guint16` ;
- `i` : `gint32` ;
- `u` : `guint32` ;
- `x` : `gint64` ;
- `t` : `guint64` ;
- `h` : `gint32` (handle) ;
- `d` : `gdouble`.

En C, les petits types entiers transmis dans une liste d’arguments variables sont promus vers `int` ou `unsigned int`, selon le cas, puis lus en conséquence. Sur toutes les plateformes actuellement prises en charge par GLib, `int` fait 32 bits. Il est donc possible d’utiliser des expressions C de type `int`, notamment des littéraux entiers, avec `b`, `y`, `n`, `q`, `i`, `u` et `h`.

Avec `x` et `t`, la valeur fournie doit être sur 64 bits. Utilisez un cast ou les macros `G_GINT64_CONSTANT` et `G_GUINT64_CONSTANT`. Aucune promotion de type n’a lieu avec `g_variant_get()`, qui travaille avec des pointeurs. Chaque pointeur doit désigner une zone mémoire de taille exactement appropriée.

```c
GVariant *value1, *value2, *value3, *value4;

value1 = g_variant_new ("y", 200);
value2 = g_variant_new ("b", TRUE);
value3 = g_variant_new ("d", 37.5);
value4 = g_variant_new ("x", G_GINT64_CONSTANT (998877665544332211));

{
  gdouble floating;
  gboolean truth;
  gint64 bignum;

  g_variant_get (value1, "y", NULL);
  g_variant_get (value2, "b", &truth);
  g_variant_get (value3, "d", &floating);
  g_variant_get (value4, "x", &bignum);
}
```

## Chaînes

Caractères : `s`, `o`, `g`.

Les conversions utilisent des chaînes C terminées par un octet nul. Pour `s`, `o` ou `g`, `g_variant_new()` reçoit un `(const gchar *)` et en réalise une copie. `NULL` n’est pas une chaîne valide : utilisez les types maybe pour représenter une valeur absente. Avec `o` ou `g`, la chaîne transmise doit être respectivement un chemin d’objet D-Bus valide ou une signature de type D-Bus valide.

Avec `g_variant_get()`, ces caractères attendent un pointeur vers un `(gchar *)`, c’est-à-dire un `(gchar **)`, et lui affectent une copie nouvellement allouée. Cette copie doit être libérée avec `g_free()`. `NULL` peut être transmis pour ignorer la valeur ; aucune copie n’est alors créée.

```c
GVariant *value1, *value2, *value3;

value1 = g_variant_new ("s", "hello world!");
value2 = g_variant_new ("o", "/must/be/a/valid/path");
value3 = g_variant_new ("g", "iias");

/* Invalide : NULL n'est pas une chaîne. */
/* g_variant_new ("s", NULL); */

{
  gchar *result;
  g_variant_get (value1, "s", &result);
  g_print ("It was '%s'\n", result);
  g_free (result);
}
```

## Variants

Caractère : `v`.

Avec `v`, `g_variant_new()` reçoit un `(GVariant *)`. La valeur de ce `GVariant` devient le contenu de la valeur variant. `g_variant_get()` reçoit un pointeur vers un `(GVariant *)`, c’est-à-dire un `(GVariant **)`, et lui affecte une nouvelle référence vers une instance `GVariant` contenant le contenu de la valeur variant. Cette référence doit être libérée avec `g_variant_unref()`. `NULL` peut être transmis pour ignorer la valeur ; aucune nouvelle référence n’est alors créée.

Les deux formes suivantes sont équivalentes :

```c
x = g_variant_new ("v", y);
x = g_variant_new_variant (y);

g_variant_get (x, "v", &y);
y = g_variant_get_variant (x);
```

## Tableaux

Caractère : `a`.

Avec `g_variant_new()`, un caractère `a` suivi d’une chaîne de type demande un `(GVariantBuilder *)` créé comme constructeur de tableau pour le type indiqué. `g_variant_builder_end()` est appelé sur ce constructeur et le résultat est utilisé comme valeur. Exception : si la chaîne de type désigne un type défini, `NULL` peut représenter un tableau vide de ce type.

Avec `g_variant_get()`, la même forme attend un pointeur vers un `(GVariantIter *)`, c’est-à-dire un `(GVariantIter **)`. Un itérateur nouvellement alloué sur le tas est créé et initialisé pour parcourir les éléments du tableau. Il doit être libéré avec `g_variant_iter_free()` après utilisation. `NULL` peut être fourni pour ignorer le tableau.

```c
GVariantBuilder *builder;
GVariant *value;

builder = g_variant_builder_new (G_VARIANT_TYPE ("as"));
g_variant_builder_add (builder, "s", "when");
g_variant_builder_add (builder, "s", "in");
g_variant_builder_add (builder, "s", "the");
g_variant_builder_add (builder, "s", "course");
value = g_variant_new ("as", builder);
g_variant_builder_unref (builder);

{
  GVariantIter *iter;
  gchar *str;
  g_variant_get (value, "as", &iter);
  while (g_variant_iter_loop (iter, "s", &str))
    g_print ("%s\n", str);
  g_variant_iter_free (iter);
}
g_variant_unref (value);
```

## Types maybe

Caractère : `m`.

Les types maybe sont traités de deux manières, selon le format qui suit le `m`. La méthode dépend du caractère immédiatement suivant.

La première méthode s’applique aux formats commençant par `a`, `s`, `o`, `g`, `v`, `@`, `*`, `?`, `r`, `&` ou `^`. Pour les types non-maybe correspondants, `g_variant_new()` prend un pointeur vers une valeur non nulle et `g_variant_get()` renvoie par référence un pointeur non nul. Lorsque le format est préfixé par `m`, les types d’arguments collectés ne changent pas ; `NULL` devient une valeur autorisée pour représenter le cas Nothing.

L’exception des tableaux permettant de construire un tableau vide est ignorée dans ce contexte. Avec le format `mas`, un pointeur `NULL` construit la valeur Nothing, et non un tableau vide.

La seconde méthode s’applique à tous les autres formats. `g_variant_new()` collecte un argument `gboolean` supplémentaire ; `g_variant_get()` collecte un argument supplémentaire de type `(gboolean *)`. Les arguments normalement collectés pour le type non-maybe correspondant sont ensuite collectés.

Si `FALSE` est transmis à `g_variant_new()`, la valeur Nothing est construite et les arguments collectés sont ignorés. Si `TRUE` est transmis, les arguments sont utilisés normalement pour construire la valeur Just.

Si `NULL` est transmis à `g_variant_get()`, la valeur est ignorée. Avec un pointeur non nul, celui-ci reçoit par référence l’information indiquant si la valeur est Just. Si c’est le cas, le booléen vaut `TRUE` et la valeur est stockée normalement dans les arguments. Si la valeur est Nothing, le booléen vaut `FALSE` et les arguments sont collectés normalement, mais leurs valeurs sont mises à zéro binaire.

```c
GVariant *value1, *value2, *value3, *value4, *value5;

value1 = g_variant_new ("ms", "Hello world");
value2 = g_variant_new ("ms", NULL);
value3 = g_variant_new ("(m(ii)s)", TRUE, 123, 456, "Done");
value4 = g_variant_new ("(m(ii)s)", FALSE, -1, -1, "Done");
value5 = g_variant_new ("(m@(ii)s)", NULL, "Done");

{
  GVariant *contents;
  const gchar *cstr;
  gboolean just;
  gint32 x, y;
  gchar *str;

  g_variant_get (value1, "ms", &str);
  g_free (str);
  g_variant_get (value2, "m&s", &cstr); /* cstr est emprunté. */

  /* Le pointeur gboolean est NULL, mais les deux pointeurs gint32
   * sont tout de même collectés. */
  g_variant_get (value3, "(m(ii)s)", NULL, NULL, NULL, &str);
  g_free (str);

  /* Avec &s, aucune libération de cstr n'est nécessaire. */
  g_variant_get (value4, "(m(ii)&s)", &just, &x, &y, &cstr);
  if (just)
    g_print ("it was (%d, %d)\n", x, y);
  else
    g_print ("it was null\n");

  g_variant_get (value5, "(m*s)", &contents, NULL);
  if (contents != NULL)
    {
      g_variant_get (contents, "(ii)", &x, &y);
      g_variant_unref (contents);
    }
}
```

## Tuples

Caractères : `()`.

Les tuples sont traités en parcourant chacun de leurs éléments dans l’ordre. Chaque élément suit les règles habituelles de son propre format.

```c
GVariant *value1, *value2;
value1 = g_variant_new ("(s(ii))", "Hello", 55, 77);
value2 = g_variant_new ("()");

{
  gchar *string;
  gint x, y;
  g_variant_get (value1, "(s(ii))", &string, &x, &y);
  g_print ("%s, %d, %d\n", string, x, y);
  g_free (string);
  g_variant_get (value2, "()");
}
```

## Pointeur GVariant

Caractères : `@`, `*`, `?`, `r`.

Lorsqu’un `@` précède une chaîne de type, `g_variant_new()` reçoit un pointeur non nul vers un `GVariant` et utilise directement sa valeur au lieu de collecter des arguments pour construire une nouvelle valeur. Le type du `GVariant` fourni doit correspondre à la chaîne de type qui suit `@`.

`*` est équivalent à `@*` et accepte un `GVariant` de n’importe quel type. `?` est équivalent à `@?` et accepte un `GVariant` de n’importe quel type de base. `r` accepte un `GVariant` de n’importe quel type tuple.

Avec `g_variant_get()`, `@` attend un pointeur vers un `(GVariant *)`, c’est-à-dire un `(GVariant **)`, et lui affecte une nouvelle référence vers un `GVariant` contenant la valeur, au lieu de décomposer cette valeur en types C. `NULL` peut être transmis pour ignorer la valeur. `*`, `?` et `r` suivent des règles analogues.

Il est toujours possible d’utiliser `*` à la place de `?`, `r` ou de n’importe quelle forme de `@`. Il est toutefois recommandé d’utiliser les autres caractères lorsque cela est possible, car ils améliorent la sécurité des types et l’auto-documentation du code.

```c
GVariant *value1, *value2;
value1 = g_variant_new ("(i@ii)", 44, g_variant_new_int32 (55), 66);

/* Consomme la référence flottante de value1. */
value2 = g_variant_new ("(@(iii)*)", value1, g_variant_new_string ("foo"));

{
  const gchar *string;
  GVariant *tmp;
  gsize length;
  gint x, y, z;

  g_variant_get (value2, "((iii)*)", &x, &y, &z, &tmp);
  string = g_variant_get_string (tmp, &length);
  g_print ("it is %d %d %d %s (length=%d)\n",
           x, y, z, string, (int) length);
  g_variant_unref (tmp);

  /* Ignore rapidement toutes les valeurs du tuple. */
  g_variant_get (value2, "(rs)", NULL, &string);
  g_free ((gpointer) string);
}
```

## Dictionnaires

Caractères : `{}`.

Les entrées de dictionnaire sont traitées en traitant d’abord la clé, puis la valeur. Chaque élément suit les règles habituelles de son format.

```c
GVariantBuilder *b;
GVariant *dict;
b = g_variant_builder_new (G_VARIANT_TYPE ("a{sv}"));
g_variant_builder_add (b, "{sv}", "name", g_variant_new_string ("foo"));
g_variant_builder_add (b, "{sv}", "timeout", g_variant_new_int32 (10));
dict = g_variant_builder_end (b);
```

Pour extraire des données de dictionnaires imbriqués, il est possible de passer par un vardict.

```c
GVariant *data;
gint value = 1;
gint max = 3;

/* type (oa{sa{sv}) */
data = g_variant_new_parsed (
    "(%o, {'brightness': {'value': <%i>, 'max': <%i>}})",
    "/object/path", value, max);

{
  GVariant *params;
  GVariant *p_brightness;
  gchar *obj;
  gint p_max;

  g_variant_get (data, "(o@a{?*})", &obj, &params);
  g_print ("object_path: %s\n", obj);
  p_brightness = g_variant_lookup_value (
      params, "brightness", G_VARIANT_TYPE_VARDICT);
  g_variant_lookup (p_brightness, "max", "i", &p_max);
}
```

## Pointeurs vers les données sérialisées

Caractère : `&`.

Le caractère `&` indique que les données sérialisées doivent être échangées directement au moyen d’un pointeur. Actuellement, il ne s’utilise que devant une chaîne : `&s`, `&o` ou `&g`.

Pour `g_variant_new()`, il ne change rien : la chaîne est collectée et dupliquée normalement. Pour `g_variant_get()`, il indique qu’au lieu de créer une copie nouvellement allouée, un pointeur vers les données sérialisées est renvoyé. Ce pointeur ne doit pas être libéré. Des vérifications garantissent que les données de chaîne sont correctement terminées par un octet nul.

```c
{
  const gchar *str;
  GVariant *value;
  value = g_variant_new ("&s", "hello world");
  g_variant_get (value, "&s", &str);
  g_print ("string is: %s\n", str);
  /* Pas besoin de libérer str. */
}
```

## Conversions pratiques

Caractère : `^`.

Le caractère `^` prend actuellement en charge les conversions vers et depuis les chaînes d’octets, ainsi que les tableaux de chaînes ou de chaînes d’octets. Il ne prend pas en charge les tableaux d’octets.

Dans toutes ces formes, avec `g_variant_new()`, un pointeur est collecté dans les arguments variables et transmis à la fonction indiquée ; le résultat de cette fonction devient la valeur à cette position. Avec `g_variant_get()`, un pointeur est produit par la fonction correspondante et renvoyé par référence.

Conversions prises en charge :
- `^as` : `g_variant_new_strv()` pour la construction ; `g_variant_dup_strv()` pour l’extraction ;
- `^a&s` : `g_variant_get_strv()` pour l’extraction ;
- `^ao` : `g_variant_new_objv()` pour la construction ; `g_variant_dup_objv()` pour l’extraction ;
- `^a&o` : `g_variant_get_objv()` pour l’extraction ;
- `^ay` : `g_variant_new_bytestring()` pour la construction ; `g_variant_dup_bytestring()` pour l’extraction ;
- `^&ay` : `g_variant_get_bytestring()` pour l’extraction ;
- `^aay` : `g_variant_new_bytestring_array()` pour la construction ; `g_variant_dup_bytestring_array()` pour l’extraction ;
- `^a&ay` : `g_variant_get_bytestring_array()` pour l’extraction.

## Notes de traduction et de version

- Les noms des fonctions, types, macros, caractères de format et exemples C sont conservés sans traduction.
- Nothing et Just désignent les deux états du type maybe ; ces termes sont conservés pour relier les explications au vocabulaire des API.
- La page source consultée affiche GLib 2.91.0 et gi-docgen 2026.1.
- La syntaxe décrite est celle publiée sur cette page et peut évoluer ; vérifier la documentation de la version de GLib effectivement utilisée.
