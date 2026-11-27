# Internationalisation

> Traduction française de la page officielle « Internationalization ».
> Namespace API : GLib 2.0. Version de bibliothèque affichée par la page consultée : **2.91.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice de chaque fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/i18n.html

GLib n'impose pas une méthode particulière de localisation aux applications qui l'utilisent. Toutefois, GLib étant lui-même traduit au moyen du mécanisme `gettext()`, la bibliothèque fournit des macros pratiques pour utiliser les fonctionnalités standard de `gettext()`.

## Préparer une application

Pour utiliser ces macros dans une application, inclure l'en-tête `<glib/gi18n.h>`.

L'initialisation de `gettext()` doit être effectuée tôt dans la fonction `main()`. Il faut notamment appeler `setlocale()`, `bindtextdomain()`, `bind_textdomain_codeset()` et `textdomain()`.

Exemple :

```c
#include <glib/gi18n.h>
#include <locale.h>

int
main (int argc, char **argv)
{
  setlocale (LC_ALL, "");
  bindtextdomain (GETTEXT_PACKAGE, DATADIR "/locale");
  bind_textdomain_codeset (GETTEXT_PACKAGE, "UTF-8");
  textdomain (GETTEXT_PACKAGE);

  /* Reste de l'application. */
}
```

Dans cet exemple, `DATADIR` est généralement défini par Automake ou Meson. Le domaine de traduction `GETTEXT_PACKAGE` doit correspondre au domaine utilisé pour extraire et compiler les messages de l'application.

## Préparer une bibliothèque

Pour utiliser les macros dans une bibliothèque, inclure `<glib/gi18n-lib.h>` après avoir défini la macro `GETTEXT_PACKAGE` avec le domaine de traduction propre à la bibliothèque.

Exemple :

```c
#define GETTEXT_PACKAGE "gtk4"
#include <glib/gi18n-lib.h>
```

Une bibliothèque doit appeler `bindtextdomain()` et `bind_textdomain_codeset()` dans sa fonction d'initialisation. Si elle ne possède pas de fonction d'initialisation, ces appels doivent être effectués avant le premier message traduit.

Le manuel de GNU gettext décrit en détail l'intégration de gettext au système de compilation et au processus de développement d'un projet.

## Macros de traduction

GLib fournit plusieurs macros de préprocesseur C destinées à simplifier l'extraction des chaînes traduisibles depuis le code source d'une application ou d'une bibliothèque. Des outils comme `xgettext` reconnaissent ces macros.

Elles sont déclarées par les en-têtes `<glib/gi18n.h>` et `<glib/gi18n-lib.h>`.

### `_(String)`

Marque une chaîne comme traduisible et renvoie sa traduction à l'exécution lorsqu'elle existe. Si aucune traduction n'est disponible, la chaîne d'origine est renvoyée.

C'est la macro habituelle pour les messages directement utilisés dans le code.

### `N_(String)`

Marque une chaîne comme traduisible sans la remplacer immédiatement par sa traduction. Cette forme est utile lorsque la chaîne se trouve dans une déclaration de structure ou dans un tableau, par exemple :

```c
static const char *messages[] = {
  N_("some very meaningful message"),
  N_("and another one"),
};
```

Le développeur doit ensuite appeler explicitement `gettext()` lorsqu'il utilise la chaîne :

```c
g_print ("%s", idx >= G_N_ELEMENTS (messages)
         ? _("default message")
         : gettext (messages[idx]));
```

### `C_(Context, String)`

Récupère la traduction de `String` en utilisant `Context` comme contexte de traduction.

Cette macro est particulièrement utile pour les chaînes courtes qui peuvent avoir des traductions différentes selon leur rôle dans l'interface. Par exemple, le mot anglais « Back » peut désigner une commande de navigation ou une partie du corps :

```c
label1 = C_("Navigation", "Back");
label2 = C_("Body part", "Back");
```

Pour que `xgettext` reconnaisse cette macro lors de l'extraction, ajouter l'option suivante :

```sh
--keyword=C_:1c,2
```

Cette prise en charge nécessite GNU gettext dans une version postérieure à 0.15. La macro est disponible depuis GLib 2.16.

### `NC_(Context, String)`

Marque une chaîne comme traduisible avec un contexte, sans effectuer immédiatement la traduction. Elle joue pour les contextes le même rôle que `N_()` pour les chaînes ordinaires.

Exemple :

```c
static const char *messages[] = {
  NC_("some context", "some very meaningful message"),
  NC_("some context", "and another one")
};
```

Lors de l'utilisation de la chaîne, le développeur doit appeler explicitement `g_dpgettext2()` :

```c
g_print ("%s", idx >= G_N_ELEMENTS (messages)
         ? g_dpgettext2 (NULL, "some context", "a default message")
         : g_dpgettext2 (NULL, "some context", messages[idx]));
```

Pour extraire ces chaînes, configurer `xgettext` avec :

```sh
--keyword=NC_:1c,2
```

Cette option nécessite GNU gettext dans une version postérieure à 0.15. Intltool prend en charge la macro `NC_()` depuis sa version 0.40.1. La macro est disponible depuis GLib 2.18.

### `Q_(String)`

Fonctionne comme `_()`, mais permet d'intégrer un contexte directement dans la chaîne traduisible. Cette approche ajoute un préfixe qui garantit l'unicité du message et fournit une indication au traducteur.

La chaîne est composée de deux parties séparées par le caractère `|` :

- le préfixe, qui sert de contexte et ne doit pas être traduit ;
- le texte du message, qui doit être traduit.

Cette notation permet notamment de distinguer deux entrées de menu intitulées « Open » dans une interface graphique. On peut écrire `"File|Open"` pour une commande d'ouverture de fichier et `"Printer|Open"` pour une commande concernant une imprimante.

Elle permet également de distinguer des mots dont la traduction dépend du sens. Par exemple, « Russian » peut désigner une langue ou un jeu de caractères ; les chaînes `"language|Russian"` et `"charset|Russian"` fournissent des contextes différents.

La macro `C_()` permet elle aussi d'associer un contexte à un message, mais sous la forme de deux arguments distincts.

Pour extraire les chaînes utilisant `Q_()`, ajouter l'option suivante à `xgettext` :

```sh
--keyword=Q_
```

Avec une version de GNU gettext postérieure à 0.15, il est également possible d'utiliser :

```sh
--keyword=Q_:1g
```

Cette variante demande à `xgettext` de séparer le contexte et de le placer dans une ligne `msgctxt` du fichier `.po`. La macro est disponible depuis GLib 2.4.

## Choisir la macro adaptée

- Utiliser `_()` pour une chaîne traduite immédiatement à son point d'utilisation.
- Utiliser `N_()` lorsque la chaîne doit être marquée dans une déclaration puis traduite explicitement plus tard.
- Utiliser `C_()` pour fournir un contexte séparé au moment de la traduction.
- Utiliser `NC_()` pour marquer une chaîne avec contexte sans la traduire immédiatement.
- Utiliser `Q_()` lorsque le contexte peut être inclus dans la chaîne au moyen d'un préfixe séparé par `|`.

Les options de `xgettext` doivent correspondre aux macros réellement utilisées dans le projet. Sans la déclaration des mots-clés adaptés, les chaînes concernées risquent de ne pas être extraites dans les fichiers de catalogue.

## Notes de traduction et de version

- Les noms des macros, fonctions, en-têtes, paramètres et options de `xgettext` sont conservés sans traduction.
- Les exemples de chaînes anglaises sont gardés tels quels afin de préserver les identifiants de messages utilisés dans les catalogues gettext.
- La page source consultée affiche GLib 2.91.0 et gi-docgen 2026.1.
- Cette traduction couvre la page conceptuelle « Internationalization » ; elle ne remplace pas la documentation individuelle des fonctions gettext de GLib ni le manuel GNU gettext.
