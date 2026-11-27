# Format texte de GVariant

> Traduction française de la page officielle « GVariant Text Format ».
> Namespace API : GLib 2.0. Version de bibliothèque affichée : **2.91.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice de chaque fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/gvariant-text-format.html

Cette page décrit le format texte de `GVariant`, tel qu’il est produit par `g_variant_print()` et analysé par la famille de fonctions `g_variant_parse()`. Dans la plupart des cas, sa syntaxe ressemble à celle des littéraux Python, avec quelques ajouts et exceptions.

Les fonctions qui utilisent le format texte GVariant travaillent toujours en UTF-8. Conceptuellement, ce format est une chaîne de caractères Unicode, et non une suite d’octets. Les caractères Unicode imprimables non ASCII sont traités comme les caractères ASCII ordinaires.

## Fonctionnement de l’analyseur

L’analyseur effectue deux passes. La première détermine le type de la valeur à analyser ; la seconde réalise l’analyse proprement dite.

Comme tous les éléments d’un tableau doivent avoir le même type, GVariant peut déduire certaines informations qui ne seraient pas disponibles autrement. Par exemple :

```text
[[1, 2, 3], [4, 5, 6]]
```

est analysé comme un tableau de tableaux d’entiers, de type `aai`. En revanche :

```text
[[1, 2, 3], [4, 5, 6.0]]
```

est analysé comme un tableau de tableaux de nombres flottants, de type `aad`.

De même, l’expression suivante :

```text
["hello", nothing]
```

est reconnue comme un tableau de chaînes nullable, de type `ams`.

La validité d’une expression dépend du contexte. L’API permet de fournir à l’analyseur des informations de type externes, qui modifient son comportement. C’est notamment le cas des outils en ligne de commande GSettings et GDBus, qui disposent respectivement des informations du schéma ou des données d’introspection du service distant.

Ces informations supplémentaires peuvent permettre une analyse qui aurait autrement échoué, en levant une ambiguïté de type. Elles peuvent aussi provoquer un échec lorsqu’elles contredisent le type déduit. Sauf indication contraire, les exemples de ce chapitre supposent qu’aucune information de type externe n’est fournie.

## Résumé de la syntaxe

Les principaux symboles du format texte sont :

- `true`, `false` : valeurs booléennes ;
- `""`, `''` : littéraux de chaîne ;
- nombres : valeurs numériques ;
- `()` : tuples ;
- `[]` : tableaux ;
- `{}` : dictionnaires et entrées de dictionnaire ;
- `<>` : valeurs variants ;
- `just`, `nothing` : valeurs maybe ;
- `@` : annotations de type ;
- `boolean`, `byte`, `int16`, `uint16`, `int32`, `uint32`, `handle`, `int64`, `uint64`, `double`, `string`, `objectpath`, `signature` : mots-clés d’annotation de type ;
- `b""`, `b''` : chaînes d’octets ;
- `%` : paramètres positionnels.

## Valeurs booléennes

Les mots `true` et `false` sont analysés comme des booléens. Ce sont les seules formes permettant de spécifier une valeur booléenne dans le format texte.

## Chaînes de caractères

Les littéraux de chaîne doivent être encadrés par des guillemets doubles (`""`) ou simples (`''`). Les deux formes sont équivalentes, à l’exception du fait qu’un délimiteur ne peut pas apparaître sans échappement à l’intérieur de la chaîne correspondante.

Les chaînes sont des séquences Unicode sans encodage particulier. Pour représenter le caractère `é`, il suffit donc d’écrire :

```text
'é'
```

Il est également possible d’utiliser son point de code Unicode, U+00E9, avec la séquence d’échappement `'\\u00e9'`.

Les chaînes étant Unicode, il ne faut pas essayer d’encoder les octets UTF-8 d’un caractère au moyen de séquences d’échappement : le résultat serait une suite de caractères correspondant individuellement aux octets.

Les échappements Unicode `\\uxxxx` et `\\Uxxxxxxxx` sont pris en charge, avec des chiffres hexadécimaux. Les échappements de contrôle habituels sont également disponibles : `\\a`, `\\b`, `\\f`, `\\n`, `\\r`, `\\t` et `\\v`.

Une barre oblique inverse immédiatement suivie d’un saut de ligne provoque l’ignorance de ce saut de ligne. Tout autre caractère placé après une barre oblique inverse est copié littéralement, par exemple `\\"` ou `\\\\`. Pour préserver la compatibilité avec de futures extensions de la syntaxe, cette possibilité ne devrait être utilisée que lorsque l’échappement d’une barre oblique inverse ou d’un guillemet est nécessaire.

Les échappements octaux `\\nnn` et hexadécimaux `\\xnn` ne sont pas pris en charge pour les chaînes : ils servent à encoder des valeurs d’octets, alors que les chaînes GVariant sont Unicode.

Une chaîne d’un seul caractère n’est pas interprétée comme un octet. Les octets doivent être indiqués par leur valeur numérique.

## Nombres

Les nombres sont décimaux par défaut. Les notations octale et hexadécimale habituelles sont également disponibles, en préfixant respectivement la valeur par `0` ou `0x`.

GVariant considère les octets comme des entiers non signés et les affiche par défaut sous la forme d’un nombre hexadécimal à deux chiffres.

Les nombres à virgule flottante peuvent utiliser les notations habituelles, y compris la notation scientifique et la notation hexadécimale.

Sans information supplémentaire, les entiers sont analysés comme des valeurs `int32`. Un nombre contenant un point ou la lettre `e` est analysé par défaut comme un nombre à virgule flottante double précision. Si le type est connu explicitement ou peut être déduit du contexte, c’est ce type qui est utilisé.

Exemples :

- `5` est analysé comme la valeur entière `int32` cinq ;
- `37.5` est analysé comme un nombre à virgule flottante ;
- `3.75e1` représente la même valeur que `37.5` ;
- `uint64 7` analyse sept comme une valeur `uint64` grâce à une annotation de type.

## Tuples

Les tuples utilisent une syntaxe identique à celle de Python.

- `()` représente le tuple vide ;
- `(5,)` représente un tuple contenant une seule valeur ;
- `("hello", 42)` représente une paire. Les éléments d’un tuple peuvent être de types différents.

## Tableaux

Les tableaux utilisent une syntaxe proche de celle des listes Python. Contrairement aux listes Python, les tableaux GVariant sont typés statiquement. Deux conséquences en découlent :

- tous les éléments d’un tableau doivent avoir le même type ;
- le type du tableau doit être connu, même lorsqu’il est vide.

Un tableau vide nécessite donc une information de type explicite, sauf si son type peut être déduit d’une autre manière.

L’analyseur peut déduire certains types à partir de la contrainte d’homogénéité des éléments :

- `[1]` est analysé comme un tableau d’un entier signé ;
- `[1, 2, 3]` est analysé comme un tableau de trois entiers ;
- `[1, 2, 3.0]` est analysé comme un tableau de nombres à virgule flottante ;
- `[(1, 2), (3, 4.0)]` entraîne l’analyse de `2` comme nombre flottant également ; les valeurs `1` et `3` restent des entiers ;
- `["", nothing]` est analysé comme un tableau de chaînes nullable, puisque `nothing` implique que les éléments peuvent être absents ;
- `[[], [""]]` est valide : le type du premier tableau vide est déduit de celui du second, les deux étant des tableaux de chaînes ;
- `[b'hello', []]` est également valide ; voir la section consacrée aux chaînes d’octets.

Exemples d’erreurs :

- `["hello", 42]` échoue, car les types des éléments sont incompatibles ;
- `[]` échoue sans information de type supplémentaire.

## Dictionnaires et entrées de dictionnaire

Les dictionnaires et les entrées de dictionnaire utilisent tous deux les accolades `{}`.

La syntaxe du dictionnaire est la plus courante. C’est celle que l’imprimante choisit normalement lorsqu’une entrée de dictionnaire apparaît dans un tableau, c’est-à-dire dans un dictionnaire. La syntaxe distincte d’une entrée isolée sert généralement lorsque cette entrée apparaît seule, en dehors d’un tableau. Cette forme est valide, mais inhabituelle. Il est possible de l’utiliser dans un tableau, mais cela n’apporte aucun avantage ; l’imprimante ne l’utilise jamais dans ce contexte.

Comme pour les tableaux, le type d’un dictionnaire vide doit être établi explicitement ou par déduction.

La syntaxe des dictionnaires est identique à celle des dictionnaires Python. Exemples :

- `@a{sv} {}` représente un dictionnaire vide de type `a{sv}` ;
- `@a{sv} []` représente le même dictionnaire, puisque les dictionnaires sont en réalité des tableaux ;
- `{1: "one", 2: "two", 3: "three"}` représente un dictionnaire associant des entiers à des chaînes.

Une entrée de dictionnaire isolée ressemble à une paire (tuple de deux éléments), mais utilise des accolades au lieu de parenthèses. La présence d’une virgule immédiatement après la clé permet de la distinguer de la syntaxe du dictionnaire, qui utilise deux-points après la première clé.

- `{1, "one"}` est une entrée de dictionnaire autonome, analysable seule ou à l’intérieur d’une autre valeur conteneur ;
- `[{1, "one"}, {2, "two"}, {3, "three"}]` est équivalent au dictionnaire présenté plus haut.

## Variants

Les variants sont représentés par des chevrons `<>`. Ces délimiteurs sont obligatoires.

L’utilisation des chevrons interrompt les déductions de type qui se produisent entre les éléments d’un tableau. Cela peut être utile ou, au contraire, empêcher une déduction qui aurait autrement réussi.

Par exemple :

```text
[<"hello">, <42>]
```

est analysé correctement, alors que `["hello", 42]` échoue à cause des types incompatibles.

En revanche :

```text
[<['']>, <[]>]
```

échoue, alors que `[[''], []]` est analysé correctement. Il faut préciser le type du tableau vide :

```text
[<['']>, <@as[]>]
```

Un usage fréquent combine dictionnaires et variants :

```text
{"title": <"frobit">, "enabled": <true>, "width": <800>}
```

## Types maybe

La syntaxe des types maybe s’inspire de Haskell.

Le cas nul est indiqué par le mot-clé `nothing`. Le cas non nul est indiqué explicitement par `just`. GVariant permet d’omettre `just` lorsqu’il peut déterminer sans ambiguïté l’intention de l’auteur.

Il existe deux situations dans lesquelles `just` doit être écrit :

- lorsqu’on utilise des types maybe imbriqués et qu’il faut représenter le cas `just nothing` ;
- lorsqu’il faut établir qu’une valeur est nullable sans spécifier explicitement son type complet.

Exemples :

- `just 'hello'` est analysé comme une chaîne nullable contenant une valeur ;
- `@ms 'hello'` est équivalent : le type étant déjà connu, `just` peut être omis ;
- `nothing` ne peut pas être analysé sans information de type supplémentaire ;
- `@ms nothing` représente une chaîne nullable absente ;
- `[just 3, nothing]` est un tableau d’entiers nullable ;
- `[3, nothing]` est équivalent, car `just` peut être omis ;
- `[3, just nothing]` est un tableau de maybe imbriqués contenant des entiers, de type `ammi`.

## Annotations de type

Les annotations permettent de fournir des informations de type supplémentaires à l’analyseur. Selon le contexte, elles peuvent modifier le résultat, provoquer une erreur qui n’aurait pas eu lieu sans elles, ou résoudre une erreur qui aurait autrement empêché l’analyse.

Il existe deux formes d’annotation : les codes de type et les mots-clés de type.

Les mots-clés sont des formes plus lisibles de certains codes de type courants. Les mots-clés `boolean`, `byte`, `int16`, `uint16`, `int32`, `uint32`, `handle`, `int64`, `uint64`, `double`, `string`, `objectpath` et `signature` correspondent exactement à leurs codes de type respectifs.

Un code de type est constitué du caractère `@` suivi d’une chaîne de type GVariant définie.

Exemples :

- `uint32 5` analyse le nombre comme un entier non signé plutôt que signé ;
- `@u 5` est équivalent ;
- `objectpath "/org/gnome/xyz"` crée un chemin d’objet plutôt qu’une chaîne ordinaire ;
- `@au []` indique le type du tableau vide, qui ne pourrait pas être analysé autrement ;
- `@ms ""` indique qu’une chaîne doit avoir un type maybe.

## Chaînes d’octets

La syntaxe des chaînes d’octets est un raccourci destiné à compléter les API de chaînes d’octets de GVariant. Elle construit des tableaux d’octets non nuls (type `ay`) auxquels un terminateur nul est ajouté à la fin.

Il s’agit de chaînes C ordinaires, sans encodage imposé : les octets ne sont donc pas nécessairement du UTF-8 valide.

Les chaînes d’octets constituent un cas particulier des tableaux d’octets. Dans le cas général, un tableau d’octets (également de type `ay`) peut contenir un octet nul à n’importe quelle position et n’est pas obligé de se terminer par un octet nul.

Une chaîne d’octets s’écrit `b""` ou `b''`. Comme pour les chaînes Unicode, les deux types de guillemets sont équivalents.

Les échappements de contrôle de style C suivants sont pris en charge : `\\a`, `\\b`, `\\f`, `\\n`, `\\r`, `\\t` et `\\v`. Une barre oblique inverse suivie d’un saut de ligne entraîne l’ignorance de ce saut de ligne.

Contrairement aux chaînes Unicode, les chaînes d’octets acceptent les échappements octaux de la forme `\\nnn`. Tout autre caractère placé après une barre oblique inverse est copié littéralement, par exemple `\\"` ou `\\\\`. Pour préserver la compatibilité avec de futures extensions, cette possibilité devrait être réservée à l’échappement des barres obliques inverses et des guillemets.

Les échappements Unicode ne sont pas pris en charge dans les chaînes d’octets.

L’expression `b'abc'` est équivalente à :

```text
[byte 0x61, 0x62, 0x63, 0]
```

Lorsqu’il affiche un tableau d’octets, l’imprimante choisit la forme chaîne d’octets si le tableau se termine par un octet nul et ne contient aucun autre octet nul. Dans les autres cas, elle utilise la représentation d’un tableau ordinaire.

## Paramètres positionnels

Les paramètres positionnels ne font pas partie du format texte GVariant habituel. Ils sont décrits ici parce qu’ils peuvent être utilisés avec `g_variant_new_parsed()`.

Un paramètre positionnel est indiqué par le caractère `%` suivi d’une chaîne de format GVariant valide. Les arguments variables sont collectés conformément à cette chaîne de format, puis la valeur obtenue est insérée à la position courante.

Exemple :

```c
char *t = "xyz";
gboolean en = false;
GVariant *value;

value = g_variant_new_parsed ("{'title': <%s>, 'enabled': <%b>}", t, en);
```

Cet exemple construit un dictionnaire associant des chaînes à des variants, de type `a{sv}`, contenant deux éléments. Les noms des clés sont analysés depuis la chaîne de format ; les valeurs correspondantes sont fournies par les arguments variables.

Les arguments sont toujours collectés dans l’ordre où ils apparaissent dans la chaîne à analyser. Les chaînes de format qui collectent plusieurs arguments sont autorisées : le nombre d’arguments variables requis peut donc être supérieur au nombre de caractères `%` présents. Il est également possible d’utiliser une chaîne de format qui ne collecte aucun argument, même si cela n’a pas d’utilité pratique.

## Notes de traduction et de version

- Les noms des fonctions, types, codes de type, mots-clés, syntaxes et exemples C sont conservés.
- Les exemples sont adaptés uniquement lorsque la typographie de la page HTML rendait la syntaxe ambiguë ; les types GVariant indiqués restent inchangés.
- La page source consultée affiche GLib 2.91.0 et gi-docgen 2026.1.
- Le comportement décrit correspond à cette version de la documentation et doit être vérifié pour la version de GLib réellement utilisée.
