# Écrire des applications avec GLib

> Traduction intégrale de la page officielle « Writing GLib Applications ».  
> Espace API : GLib 2.0. Version de bibliothèque affichée sur cette page : **2.90.0**.  
> Générateur : gi-docgen 2026.1.  
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice du fichier source avant redistribution.  
> Source : https://docs.gtk.org/glib/programming.html

Ce chapitre traduit le contenu de la page source, sans ajouter les sujets des pages liées. Les noms d’API, les fonctions et les identifiants techniques restent inchangés.

## Allocations mémoire

Sauf indication contraire, toutes les fonctions de GLib qui allouent de la mémoire interrompent le processus si l’allocation sur le tas échoue. En effet, récupérer proprement d’un échec d’allocation est trop difficile dans un programme non trivial et, en particulier, il est difficile de tester tous les chemins de code correspondant à ces échecs.

## UTF-8 et encodage des chaînes

Toutes les fonctions de GLib, GObject et GIO acceptent et renvoient des chaînes encodées en UTF-8, sauf indication contraire.

Les chaînes fournies en entrée aux appels de fonctions ne sont pas vérifiées pour déterminer si elles constituent un UTF-8 valide. Il revient au développeur de l’application de valider les chaînes à leur point d’entrée, à la frontière du programme ou de la bibliothèque, et de n’utiliser que des constantes de chaîne UTF-8 valides dans l’application. Si GLib validait toutes les chaînes reçues par toutes ses fonctions, les performances diminueraient de manière significative.

De même, les chaînes renvoyées par les fonctions sont garanties en UTF-8 : la fonction appelante n’a pas besoin de les valider. Si une fonction renvoie un UTF-8 invalide alors que sa documentation ne le prévoit pas, il s’agit d’un bogue.

Cette règle s’applique également aux fonctions qui reçoivent une longueur exprimée en octets : la chaîne jusqu’à cette position doit être un UTF-8 valide. En particulier, elle ne doit pas se terminer au milieu d’un caractère.

Consultez `g_utf8_validate()` et `g_utf8_make_valid()` pour valider une entrée UTF-8.

## Threads

La règle générale de GLib est que toutes les fonctions sont implicitement sûres vis-à-vis des threads, à l’exception des fonctions qui manipulent des structures de données. Lorsque deux threads manipulent la même structure de données, ils doivent synchroniser leurs opérations au moyen d’un verrou.

GLib crée un thread de travail pour ses propres besoins. Les applications GLib disposent donc toujours d’au moins deux threads.

Cela signifie notamment qu’un programme ne doit utiliser que des fonctions sûres vis-à-vis des signaux asynchrones entre les appels à `fork()` et `exec()`, même s’il n’a pas explicitement créé d’autre thread jusque-là.

Consultez les sections consacrées aux threads et à `GThreadPool` pour découvrir les API GLib qui prennent en charge les applications multithread.

## Sécurité et utilisation de setuid

Lors de l’écriture de code exécuté avec des privilèges élevés, il est important de respecter quelques règles élémentaires de programmation sécurisée. David Wheeler a écrit un excellent ouvrage sur ce sujet : *Secure Programming for Linux and Unix HOWTO*.

Concernant GLib et les bibliothèques qui lui sont associées, GLib et GObject peuvent généralement être utilisés sans problème dans du code exécuté avec des privilèges élevés : ils ne chargent pas de modules (du code exécutable contenu dans des objets partagés) et ne lancent pas d’autres programmes « à l’insu » de l’application. En revanche, GIO n’est pas conçu pour être utilisé dans des programmes privilégiés, qu’ils soient lancés par un processus privilégié ou exécutés avec le bit setuid activé.

Les programmes setuid doivent toujours réinitialiser leur environnement afin de ne conserver que des valeurs considérées comme sûres avant d’appeler des bibliothèques non triviales telles que GIO. Cela réduit le risque qu’une variable d’environnement contrôlée par un attaquant soit utilisée pour amener un processus GIO privilégié à exécuter du code arbitraire, par exemple au moyen du chargement d’un module GIO.

## Notes de traduction

- « heap allocation » est rendu par « allocation sur le tas ».
- « async-signal-safe » désigne les fonctions utilisables de manière sûre dans le contexte des signaux asynchrones ; le terme technique anglais est conservé dans le texte pour éviter toute ambiguïté.
- La page source consultée affiche la version 2.90.0, alors que la page d’accueil GLib consultée affiche 2.91.0. La version est donc relevée au niveau de chaque page, et non déduite du namespace.
