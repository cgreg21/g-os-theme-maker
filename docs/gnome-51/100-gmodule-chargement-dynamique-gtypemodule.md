# GLib 2.91 et GObject 2.91 : chargement dynamique avec GModule et GTypeModule

Ce chapitre présente deux mécanismes liés mais distincts : `GModule` charge un fichier de code natif et permet d'en retrouver les symboles exportés ; `GTypeModule` connecte le chargement d'un module au cycle de vie des types dynamiques GObject. Un greffon qui expose simplement une fonction C peut utiliser `GModule` sans enregistrer de type GObject. Un greffon qui fournit des classes ou des interfaces GObject doit également respecter le contrat du système de types.

Les API et identifiants C sont conservés tels quels. Les exemples sont des squelettes pédagogiques : ils doivent être adaptés au système de build et au contrat ABI de l'application hôte.

## 1. Choisir le bon niveau

- `GModule` est une abstraction portable au-dessus du chargement natif de bibliothèques partagées. Il ouvre un module, recherche des symboles et gère sa fermeture.
- `GTypePlugin` est l'interface utilisée par le système GType pour obtenir les informations d'un type dynamique et contrôler l'utilisation de son implémentation.
- `GTypeModule` fournit une implémentation de `GTypePlugin`. Il mémorise les types et interfaces associés et délègue le chargement effectif aux méthodes virtuelles `load` et `unload`.

Ne confondez pas le compteur de références de `GModule` avec le compteur d'utilisation de `GTypeModule`. Ils protègent deux durées de vie différentes.

## 2. Vérifier la prise en charge

Le chargement dynamique dépend de la plateforme et de la configuration de GLib. Avant de proposer un système de greffons, vérifiez `g_module_supported()`. Le programme doit être lié à `gmodule-2.0`, par exemple avec :

```sh
pkg-config --cflags --libs gmodule-2.0
```

Un logiciel doit aussi prévoir une solution de repli lorsque les modules ne sont pas pris en charge : désactiver les greffons natifs, utiliser une implémentation statique ou signaler clairement la fonctionnalité indisponible.

## 3. Ouvrir un module

`GModule` est opaque. Il ne faut pas lire ou modifier directement sa structure. Utilisez les fonctions publiques :

- `g_module_supported()` indique si le chargement dynamique est disponible.
- `g_module_open()` ouvre un module et renvoie un handle ou `NULL`.
- `g_module_open_full()`, disponible depuis GLib 2.70, permet de recevoir un `GError` détaillé.
- `g_module_name()` renvoie le nom associé à un module ouvert.
- `g_module_close()` libère une référence au module.
- `g_module_make_resident()` empêche son déchargement ultérieur.

Depuis GLib 2.76, la recherche d'un fichier par `g_module_open_full()` suit une séquence documentée qui tient compte du chemin existant et des préfixes/suffixes propres à la plateforme. Ne construisez pas vous-même un nom de bibliothèque en supposant une convention Linux si le programme doit fonctionner ailleurs.

Exemple de gestion d'erreur :

```c
#include <gmodule.h>

GModule *module = NULL;
GError *error = NULL;

if (!g_module_supported()) {
    g_warning("Le chargement dynamique n'est pas disponible");
    return;
}

module = g_module_open_full("mon-greffon", G_MODULE_BIND_LAZY, &error);
if (module == NULL) {
    g_warning("Impossible d'ouvrir le greffon : %s",
              error != NULL ? error->message : "erreur inconnue");
    g_clear_error(&error);
    return;
}

/* Utiliser le module, puis libérer sa référence. */
if (!g_module_close(module))
    g_warning("Fermeture du module impossible : %s", g_module_error());
```

Initialisez toujours le pointeur `GError *` à `NULL`. En cas d'échec, le message d'erreur appartient à l'objet `GError` et doit être libéré avec `g_error_free()` ou `g_clear_error()`.

## 4. Définir un contrat de greffon stable

Le nom d'un fichier et la présence d'un symbole ne suffisent pas à définir un protocole de greffon. L'application hôte et le module doivent partager un contrat explicite :

- un point d'entrée exporté et son nom exact ;
- une version d'ABI ou une structure de fonctions versionnée ;
- les types et conventions d'appel utilisés ;
- les règles de propriété mémoire ;
- les fonctions d'initialisation et d'arrêt ;
- les conditions dans lesquelles le module peut être déchargé.

Évitez d'exposer des structures C dont la taille ou l'organisation peut changer sans versionner l'ABI. Pour faire évoluer le contrat, ajoutez des champs à la fin d'une structure versionnée et transmettez sa taille lorsque le protocole le permet.

## 5. Exporter un symbole

Le module peut exporter une fonction marquée `G_MODULE_EXPORT`. Le code hôte la recherche avec `g_module_symbol()`.

Exemple de module minimal :

```c
#include <gmodule.h>

G_MODULE_EXPORT
gint plugin_api_version(void)
{
    return 1;
}
```

Exemple côté application :

```c
#include <gmodule.h>

typedef gint (*PluginApiVersionFunc)(void);

GModule *module;
gpointer symbol = NULL;
PluginApiVersionFunc get_version = NULL;

module = g_module_open("mon-greffon", G_MODULE_BIND_LAZY);
if (module == NULL) {
    g_warning("Ouverture impossible : %s", g_module_error());
    return;
}

if (!g_module_symbol(module, "plugin_api_version", &symbol)) {
    g_warning("Point d'entrée absent : %s", g_module_error());
    g_module_close(module);
    return;
}

/* Conversion usuelle sur les plateformes prises en charge par GModule. */
get_version = (PluginApiVersionFunc) symbol;
if (get_version() != 1) {
    g_warning("Version ABI du greffon incompatible");
    g_module_close(module);
    return;
}

/* Ne fermer le module qu'après le dernier appel à son code. */
g_module_close(module);
```

Un symbole valide peut avoir une adresse nulle. Il faut donc tester le résultat booléen de `g_module_symbol()`, et non déduire la réussite du seul contenu du pointeur retourné.

Le pointeur de fonction ne doit jamais être utilisé après la fermeture du module. Toute fonction, callback, donnée statique ou destructeur fourni par le greffon cesse d'être utilisable dès que le code correspondant peut être déchargé.

## 6. Drapeaux et durée de vie

Les `GModuleFlags` déterminent notamment la manière dont les symboles sont résolus. Leur prise en charge dépend de la plateforme : ne supposez pas que chaque drapeau a un effet identique partout.

L'ouverture répétée d'un même module peut augmenter son compteur de références. Chaque référence acquise doit être équilibrée par une fermeture, sauf si le module a été rendu résident. `g_module_make_resident()` est une décision durable : elle empêche le déchargement et ne remplace pas une stratégie normale de libération des ressources.

Ne fermez pas le module tant qu'un thread peut exécuter son code ou qu'un callback enregistré peut encore être invoqué. Avant le déchargement, arrêtez les tâches, retirez les sources d'événements et déconnectez les callbacks qui pointent vers le greffon.

## 7. Fonctions d'initialisation et de déchargement

GModule reconnaît des points d'entrée conventionnels :

- `g_module_check_init()` est appelée lors du chargement si le module l'exporte. Elle renvoie `NULL` en cas de succès ou une chaîne décrivant l'erreur.
- `g_module_unload()` est appelée lors du déchargement si le module l'exporte.

Ces fonctions ne remplacent pas le contrat d'initialisation de l'application. Elles doivent rester courtes, maîtriser leurs effets secondaires et ne pas supposer que le processus est dans un état graphique ou multithread particulier. La documentation interdit également d'appeler les fonctions GModule depuis des constructeurs globaux, car cela peut provoquer un interblocage.

## 8. Pourquoi GTypeModule existe

Un type GObject dynamique peut être enregistré alors que son implémentation réside dans un module qui n'est pas constamment chargé. Le système de types doit pouvoir rappeler les informations de classe et d'interface au moment opportun, puis empêcher le déchargement tant que des instances ou des classes utilisent le code.

`GTypePlugin` formalise ce protocole. `GTypeModule` en fournit une base réutilisable : le système maintient le nombre d'utilisations et appelle les méthodes virtuelles de chargement et de déchargement au bon moment.

Un type enregistré dynamiquement n'est pas simplement « oublié » lorsque le module est déchargé. Les informations de type sont conservées par le système, et l'implémentation peut être rechargée lorsque le type est utilisé de nouveau.

## 9. Implémenter les méthodes load et unload

Une sous-classe concrète de `GTypeModule` doit implémenter :

- `load` : charger le code et enregistrer les types et interfaces fournis par le module ; renvoyer `TRUE` uniquement si l'opération a réussi ;
- `unload` : libérer les ressources propres au module et fermer le handle lorsqu'il n'est plus utilisé.

La classe de base ne charge pas elle-même une bibliothèque. Elle gère le protocole du système de types ; la sous-classe choisit comment ouvrir le fichier, résoudre les symboles et effectuer le nettoyage.

Pseudo-code de la méthode de chargement :

```c
static gboolean
plugin_module_load(GTypeModule *type_module)
{
    PluginModule *self = (PluginModule *) type_module;

    self->module = g_module_open_full(self->filename,
                                      G_MODULE_BIND_LAZY,
                                      NULL);
    if (self->module == NULL)
        return FALSE;

    /*
     * Résoudre le point d'entrée du greffon.
     * Enregistrer ici les types avec
     * g_type_module_register_type() et les interfaces
     * avec g_type_module_add_interface().
     */

    return TRUE;
}
```

Pseudo-code de déchargement :

```c
static void
plugin_module_unload(GTypeModule *type_module)
{
    PluginModule *self = (PluginModule *) type_module;

    if (self->module != NULL) {
        g_module_close(self->module);
        self->module = NULL;
    }
}
```

Ces extraits ne constituent pas une classe compilable complète : la sous-classe doit déclarer son instance et sa classe, initialiser son chemin, installer les méthodes virtuelles et définir un protocole d'enregistrement cohérent.

## 10. Enregistrer les types et interfaces

Pendant `load`, utilisez les méthodes prévues par `GTypeModule` :

- `g_type_module_register_type()` enregistre ou retrouve un type implémenté par le module ;
- `g_type_module_add_interface()` associe une implémentation d'interface au type ;
- `g_type_module_register_enum()` et `g_type_module_register_flags()` gèrent les types d'énumération et de drapeaux dynamiques ;
- `g_type_module_set_name()` définit un nom utile pour identifier le module.

Lorsqu'un module est rechargé, le nom du type, le module et le type parent doivent rester identiques à ceux de l'enregistrement initial. Un module ne doit pas créer un nouveau nom de type à chaque chargement.

Le paramètre module peut être `NULL` dans certaines fonctions d'enregistrement depuis GLib 2.56 : dans ce cas, l'enregistrement statique correspondant est utilisé. Cela permet notamment de construire une variante statique du greffon sans changer toute la définition du type.

## 11. Comprendre use et unuse

`g_type_module_use()` augmente le compteur d'utilisation. Si celui-ci passe de zéro à un, la méthode `load` est appelée. Si le chargement échoue, l'opération échoue et le compteur revient à sa valeur précédente.

`g_type_module_unuse()` diminue le compteur. Lorsque celui-ci atteint zéro, `unload` peut être appelé. Le type `GTypeModule` lui-même n'est toutefois pas détruit et les types qui lui sont associés ne sont pas désenregistrés : une instance de ce module doit rester disponible pendant toute la durée de vie du système de types.

En règle générale, laissez le système GObject gérer les utilisations induites par les classes et les instances. Les appels explicites à `use` et `unuse` servent à maintenir le module chargé pendant une phase d'initialisation ou une opération qui en a réellement besoin.

Ne libérez jamais la dernière référence au module depuis du code exécuté dans le module lui-même : le retour de la fonction pourrait nécessiter d'exécuter une instruction dans une bibliothèque déjà déchargée.

## 12. Sécurité des greffons natifs

Un module natif exécute du code avec les privilèges du processus hôte. GModule n'est ni un bac à sable ni un mécanisme de validation de confiance.

- Ne chargez pas automatiquement des bibliothèques depuis un répertoire modifiable par un utilisateur non fiable.
- Évitez les chemins relatifs dépendant du répertoire courant.
- Contrôlez les permissions, l'origine et l'intégrité des fichiers avant leur chargement.
- Validez la version ABI avant d'appeler les autres fonctions du greffon.
- Traitez toute chaîne, taille et donnée fournie par le module comme une entrée non fiable.
- Isolez les greffons non fiables dans un processus séparé avec un protocole IPC et des permissions réduites.

Une signature ou une somme de contrôle ne rend pas un greffon sûr à elle seule : elle permet seulement de vérifier une provenance ou une intégrité selon la clé et la chaîne de confiance employées.

## 13. Diagnostic et tests

Un système de greffons doit tester les chemins d'échec autant que le chemin nominal :

- plateforme sans prise en charge de GModule ;
- fichier absent, illisible ou incompatible ;
- symbole d'entrée manquant ;
- version ABI inconnue ;
- échec d'initialisation partielle ;
- fermeture répétée ou oubliée ;
- callback encore actif lors d'une tentative de déchargement ;
- type dynamique utilisé après une phase de déchargement/rechargement ;
- interface enregistrée plusieurs fois ;
- module construit en version dynamique puis en version statique.

Ajoutez des journaux autour des transitions de chargement, de validation ABI, d'enregistrement des types et de déchargement. Le message `g_module_error()` fournit le dernier diagnostic GModule ; pour `g_module_open_full()`, préférez un `GError` lorsque le contexte d'erreur doit être propagé.

## 14. Règles pratiques à retenir

- Utilisez `GModule` pour ouvrir un module et résoudre des symboles.
- Utilisez `GTypeModule` lorsque le module fournit des types ou des interfaces GObject dynamiques.
- Gardez un contrat ABI explicite et versionné.
- Ne déchargez jamais un module tant qu'un pointeur vers son code peut être appelé.
- N'essayez pas de désenregistrer un type GObject comme si c'était une simple entrée de registre temporaire.
- Considérez les greffons natifs comme du code de confiance, pas comme des données isolées.

## Sources officielles

- [GModule — référence API 2.0](https://docs.gtk.org/gmodule/)
- [GModule — chargement dynamique des modules](https://docs.gtk.org/gmodule/modules.html)
- [g_module_open_full()](https://docs.gtk.org/gmodule/type_func.Module.open_full.html)
- [GModule — structure et méthodes](https://docs.gtk.org/gmodule/struct.Module.html)
- [GObject.TypeModule](https://docs.gtk.org/gobject/class.TypeModule.html)
- [GObject.TypePlugin](https://docs.gtk.org/gobject/iface.TypePlugin.html)
- [GObject — types statiques et dynamiques](https://docs.gtk.org/gobject/types.html)
- [g_type_register_dynamic()](https://docs.gtk.org/gobject/func.type_register_dynamic.html)

La documentation GModule consultée indique la licence LGPL-2.1-or-later. Les symboles, déclarations et exemples d'API sont conservés ou reformulés pour expliquer leur usage ; ce chapitre est un guide français original fondé sur les références officielles, et non une reproduction intégrale de toutes les pages API.
