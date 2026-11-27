# Compiler GLib pour une autre architecture

> Traduction intégrale de la page officielle « Cross-compiling the GLib package ».  
> Espace API : GLib 2.0. Version de bibliothèque affichée sur cette page : **2.91.0**.  
> Générateur : gi-docgen 2026.1.  
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice du fichier source avant redistribution.  
> Source : https://docs.gtk.org/glib/cross-compiling.html

Ce chapitre traduit le contenu de la page source. Les noms de propriétés Meson, les commandes, les outils et les identifiants techniques restent inchangés.

## Compiler la bibliothèque pour une autre architecture

La compilation croisée consiste à compiler un programme ou une bibliothèque sur une architecture ou un système d’exploitation différent de celui sur lequel le programme sera exécuté. GLib est légèrement plus difficile à compiler de cette manière que de nombreux autres paquets, car une grande partie de son rôle consiste précisément à masquer les différences entre les systèmes.

Ces notes décrivent les particularités de la compilation croisée de GLib. Pour les informations générales sur la compilation croisée, consultez la documentation de Meson.

GLib tente de détecter autant d’informations que possible sur le système cible en compilant et en liant des programmes sans les exécuter. Cependant, certaines informations nécessaires à GLib ne peuvent pas être obtenues de cette façon. Elles doivent être fournies à Meson au moyen d’un « fichier de compilation croisée » (*cross file*).

Par exemple, pour compiler de manière croisée sous Linux à destination de l’environnement d’exécution Win64 « MingW32 », créez un fichier nommé `cross_file.txt` contenant :

```ini
[host_machine]
system = 'windows'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'

[properties]
c_args = []
c_link_args = []

[binaries]
c = 'x86_64-w64-mingw32-gcc'
cpp = 'x86_64-w64-mingw32-g++'
ar = 'x86_64-w64-mingw32-ar'
ld = 'x86_64-w64-mingw32-ld'
objcopy = 'x86_64-w64-mingw32-objcopy'
strip = 'x86_64-w64-mingw32-strip'
pkgconfig = 'x86_64-w64-mingw32-pkg-config'
windres = 'x86_64-w64-mingw32-windres'
```

Exécutez ensuite la commande suivante :

```sh
meson setup --cross-file cross_file.txt builddir
```

La liste complète des propriétés de compilation croisée est présentée ci-dessous. Dans la plupart des cas, il ne sera pas nécessaire de définir la majorité d’entre elles.

## Propriétés de compilation croisée

### `have_[function]`

Lorsque Meson vérifie si une fonction est prise en charge, le résultat du test peut être remplacé en définissant la propriété `have_function` à `true` ou `false`.

Par exemple, le résultat :

```text
Checking for function “fsync” : YES
```

peut être remplacé en définissant :

```ini
have_fsync = false
```

### `growing_stack=[true/false]`

Indique si la pile croît vers les adresses hautes ou basses. Dans la plupart des cas, la valeur doit être `false`. Quelques architectures, comme PA-RISC, nécessitent `true`.

### `have_strlcpy=[true/false]`

Indique si le système fournit une fonction `strlcpy()` conforme à celle d’OpenBSD. La valeur par défaut est `false`, ce qui est sans risque puisque GLib utilise alors sa propre implémentation.

### `va_val_copy=[true/false]`

Indique si `va_list` peut être copié comme un pointeur. Si la valeur est `false`, `memcopy()` sera utilisé. Cette propriété n’a d’importance que si `va_copy()` ou `__va_copy()` n’est pas disponible — ce qui n’est pas le cas avec GCC.

La valeur par défaut est `true`, qui est légèrement plus courante que `false`.

### `have_c99_vsnprintf=[true/false]`

Indique si le système fournit une fonction `vsnprintf()` ayant la sémantique C99. Cela signifie qu’elle renvoie le nombre d’octets qui auraient été écrits si le tampon de sortie avait été suffisamment grand.

La valeur par défaut est `false`.

### `have_c99_snprintf=[true/false]`

Indique si le système fournit une fonction `snprintf()` ayant la sémantique C99. Cela signifie qu’elle renvoie le nombre d’octets qui auraient été écrits si le tampon de sortie avait été suffisamment grand.

La valeur par défaut est `false`.

## Notes de traduction

- « Cross-compilation » est rendu par « compilation croisée » ; le terme anglais *cross file* est conservé entre parenthèses lors de sa première apparition.
- Les propriétés Meson et les noms d’outils de la chaîne MinGW sont conservés sans traduction.
- La page source consultée affiche GLib 2.91.0. Cette version est relevée au niveau de la page et ne doit pas être déduite d’autres pages du namespace.
