# GIO 2.91 : présentation générale

*Traduction française de la page officielle « Overview » de GIO — API 2.0, bibliothèque 2.91.0.*

Source : [GIO — Overview](https://docs.gtk.org/gio/overview.html). Documentation générée par gi-docgen à partir du projet GLib. La référence GIO indique la licence LGPL-2.1-or-later. Cette traduction conserve les noms des types, fonctions, variables d’environnement et points d’extension de l’API.

## Présentation

GIO vise à fournir une API de système de fichiers virtuel (VFS) moderne et facile à utiliser, placée au bon niveau dans la pile logicielle, ainsi que d’autres API utiles aux applications de bureau, notamment pour le réseau et D-Bus.

L’objectif est de dépasser les limites de GnomeVFS et de proposer une API suffisamment pratique pour que les développeurs la préfèrent aux appels POSIX bruts. Cela implique notamment d’utiliser `GObject`, mais aussi de ne pas reproduire simplement l’API POSIX : GIO fournit des interfaces de plus haut niveau, centrées sur les documents.

## Modèle de système de fichiers

Le modèle abstrait de système de fichiers de GIO repose sur plusieurs interfaces et classes de base dédiées aux entrées-sorties et aux fichiers :

- `GFile` : référence vers un fichier.
- `GFileInfo` : informations sur un fichier ou un système de fichiers.
- `GFileEnumerator` : énumération des fichiers d’un répertoire.
- `GDrive` : représentation d’un lecteur pouvant contenir zéro, un ou plusieurs volumes.
- `GVolume` : représentation d’un système de fichiers pouvant être associé à un montage.
- `GMount` : représentation d’un système de fichiers monté.

GIO fournit également plusieurs classes de flux, comparables aux hiérarchies de flux d’entrée et de sortie que l’on trouve dans des environnements tels que Java :

- `GInputStream` : lecture de données.
- `GOutputStream` : écriture de données.
- `GIOStream` : lecture et écriture de données.
- `GSeekable` : interface que les flux peuvent implémenter facultativement pour prendre en charge le déplacement à une position donnée.

## Applications et icônes

Certaines interfaces concernent les applications installées et les types de fichiers qu’elles savent gérer :

- `GAppInfo` : informations sur une application installée.
- `GIcon` : type abstrait représentant les icônes de fichiers et d’applications.

## Préférences des applications

GIO fournit un mécanisme de stockage et de récupération des préférences d’application :

- `GSettings` : enregistre et récupère les paramètres d’une application.

## Réseau

GIO prend en charge la programmation réseau. Cela inclut la surveillance de la connectivité, la résolution de noms, des API de sockets de bas niveau ainsi que des classes auxiliaires de haut niveau pour les clients et les serveurs :

- `GSocket` : objet socket de bas niveau, indépendant de la plateforme.
- `GResolver` : résolveur DNS asynchrone et annulable.
- `GSocketClient` : classe auxiliaire de haut niveau pour les clients réseau.
- `GSocketService` : classe auxiliaire de haut niveau pour les serveurs réseau.
- `GSocketConnection` : flux représentant une connexion réseau.
- `GNetworkMonitor` : surveillance de la connectivité réseau.

## D-Bus

GIO permet de se connecter à [D-Bus](https://www.freedesktop.org/wiki/Software/dbus/), d’envoyer et de recevoir des messages, de posséder et surveiller des noms sur le bus, et d’exposer des objets sur celui-ci :

- `GDBusConnection` : connexion D-Bus.
- `GDBusMethodInvocation` : gestion d’un appel de méthode distant.
- `GDBusServer` : classe auxiliaire permettant d’accepter des connexions.
- `GDBusProxy` : proxy donnant accès aux interfaces D-Bus d’un objet distant.

GIO fournit également la surveillance de fichiers, les entrées-sorties asynchrones et la complétion de noms de fichiers. En plus de ses interfaces, GIO propose des implémentations pour les systèmes de fichiers locaux. Les implémentations destinées à différents systèmes de fichiers réseau sont fournies par le paquet GVFS sous la forme de modules chargeables.

Un autre choix de conception qui distingue volontairement GIO de GnomeVFS consiste à exécuter les backends hors du processus principal. Cela réduit le nombre de dépendances et améliore la robustesse. Les backends ne font pas partie de GIO : ils sont fournis séparément par GVFS. Ce paquet contient également le démon GVFS, qui lance d’autres démons de montage pour chaque connexion.

Le modèle d’entrées-sorties de GIO conserve un état. Par exemple, lorsqu’une application établit une connexion SFTP vers un serveur, cette connexion devient disponible pour toutes les applications de la session. L’utilisateur n’a donc pas à saisir son mot de passe à répétition.

Placer le VFS dans la couche GLib présente un avantage important : GTK peut l’utiliser directement, par exemple dans son sélecteur de fichiers.

## Écrire des applications GIO

Les informations de la documentation GLib consacrée à l’écriture d’applications GLib s’appliquent généralement aussi aux applications GIO.

### Threads

GDBus possède son propre thread de travail privé. Les applications qui utilisent GDBus disposent donc d’au moins trois threads. GIO utilise largement le concept de contexte principal par défaut du thread afin d’exécuter les callbacks des méthodes asynchrones dans le même contexte que celui où l’opération a été démarrée.

### Programmation asynchrone

De nombreuses fonctions GIO existent en deux versions : synchrone et asynchrone. La version asynchrone porte généralement le suffixe `_async`.

Il est important de choisir la bonne variante. Les appels synchrones ne doivent pas être utilisés depuis une boucle principale partagée avec d’autres parties du programme, par exemple celle du thread principal d’une application. Un appel synchrone bloque l’exécution jusqu’à sa fin, et une opération d’entrées-sorties peut prendre un temps notable, même sur un SSD rapide.

Lorsqu’une itération de la boucle principale est bloquée en attente d’une opération d’entrées-sorties, les autres sources ne sont plus distribuées. Cela concerne notamment les événements de saisie et les gestionnaires de redessin de l’interface. L’application peut alors sembler figée jusqu’à la fin de l’opération.

Quelques groupes de fonctions autonomes, comme celles générées par `gdbus-codegen`, suivent une convention différente : la version asynchrone est la version par défaut et la version synchrone porte le suffixe `_sync`. Malgré cette différence de nommage, elles doivent être utilisées selon les mêmes principes que les autres fonctions GIO.

Les versions asynchrones (`_async`) rendent immédiatement la main à l’appelant, après avoir programmé l’opération d’entrées-sorties et ajouté un callback à la boucle principale. Ce callback est appelé lorsque l’opération est terminée. Depuis ce callback, il faut appeler la fonction `_finish` associée afin de récupérer la valeur de retour et les éventuelles erreurs.

Pour plus d’informations sur l’utilisation et l’implémentation des fonctions asynchrones, consulter la documentation de `GAsyncResult` et de `GTask`.

En lançant plusieurs opérations asynchrones successivement, celles-ci peuvent s’exécuter en parallèle, dans la limite imposée par le pool interne de threads de GIO.

Les versions synchrones peuvent être utilisées au début du démarrage d’une application, lorsqu’aucune boucle principale n’est encore susceptible d’être bloquée, par exemple pour charger les fichiers de configuration initiaux. Elles peuvent également convenir aux entrées-sorties portant sur des fichiers dont on sait qu’ils sont petits et situés sur un disque local. Il ne faut toutefois pas supposer que le répertoire personnel de l’utilisateur se trouve nécessairement sur un disque local.

### Sécurité

Lorsqu’un programme doit effectuer une opération privilégiée, par exemple créer un nouveau compte utilisateur, plusieurs approches sont possibles :

- Implémenter un démon qui fournit l’opération privilégiée. Un service D-Bus sur le bus système constitue une solution pratique. Le démon doit probablement vérifier l’identité et les autorisations de l’appelant avant d’effectuer l’opération. [polkit](https://www.freedesktop.org/software/polkit/) est un framework qui permet de gérer ces autorisations.
- Utiliser un petit programme auxiliaire lancé avec des privilèges élevés par l’intermédiaire de `pkexec`. Ce programme de lancement fait partie de polkit.
- Utiliser un petit programme auxiliaire exécuté avec les privilèges élevés de l’utilisateur `root` grâce au bit SUID.

Aucune de ces approches ne constitue une solution universellement supérieure : chacune possède ses avantages et ses inconvénients.

Lors de l’écriture de code exécuté avec des privilèges élevés, il est important de respecter les règles élémentaires de programmation sécurisée. Le document *Secure Programming for Linux and Unix HOWTO* de David Wheeler constitue une ressource utile sur ce sujet.

L’utilisation de GIO dans un programme privilégié demande une attention particulière. GIO possède des points d’extension dont les implémentations sont chargées depuis des modules — du code exécutable contenu dans des bibliothèques partagées. Un attaquant pourrait tenter de faire charger son propre code à l’application en la trompant sur le module à charger. Toutefois, GIO ne charge jamais de modules depuis le répertoire personnel de l’utilisateur, sauf si une variable d’environnement le lui demande explicitement.

Dans la plupart des cas, un programme auxiliaire devrait être suffisamment petit pour ne pas avoir besoin de GIO, dont les API sont principalement conçues pour des applications de bureau complètes. Si l’utilisation de ces API est néanmoins nécessaire, prendre les précautions suivantes :

- Nettoyer l’environnement, par exemple avec la fonction `clearenv(`)`. La documentation de David Wheeler explique pourquoi l’assainissement de l’environnement est important. La documentation d’exécution des applications GIO recense les variables d’environnement qui influencent GIO. Parmi les plus importantes figurent `PATH` (recherche des exécutables`), `GIO_EXTRA_MODULES` (recherche des modules chargeables`) et `DBUS_{SYSTEM,SESSION}_BUS_ADDRESS` (localisation des bus D-Bus système et session`).
- Ne pas utiliser GVFS : définir `GIO_USE_VFS=local` dans l’environnement. Il est préférable d’éviter GVFS dans les programmes sensibles du point de vue de la sécurité, car il utilise de nombreuses bibliothèques qui n’ont pas nécessairement fait l’objet d’un audit de sécurité. GVFS est également fortement distribué et dépend de la présence d’un bus de session.

## Compiler des applications GIO

GIO fournit un fichier `gio-2.0.pc` qui doit être utilisé avec `pkg-config` pour obtenir les informations nécessaires sur les fichiers d’en-tête et les bibliothèques. Consulter la page de manuel de pkg-config ou la documentation GLib pour plus d’informations sur son utilisation lors de la compilation.

Sur les systèmes de type Unix, il peut être utile d’utiliser les interfaces GIO spécifiques à Unix, telles que `GUnixInputStream`, `GUnixOutputStream`, `GUnixMount` ou `GDesktopAppInfo`. Pour cela, utiliser également le fichier `gio-unix-2.0.pc`, en plus de `gio-2.0.pc`. Dans les espaces de noms GIR, cela correspond à `GioUnix-2.0` en complément de `Gio-2.0`.

## Exécuter des applications GIO

GIO examine plusieurs variables d’environnement, en plus de celles utilisées par GLib.

### Variables liées aux données et à GVFS

- `XDG_DATA_HOME`, `XDG_DATA_DIRS) : GIO utilise ces variables pour localiser les informations MIME. Consulter la spécification [Shared MIME-info Database](https://www.freedesktop.org/wiki/Specifications/shared-mime-info-spec/) et la [Base Directory Specification](https://specifications.freedesktop.org/basedir-spec/latest/`) pour plus d’informations.
- `GVFS_DISABLE_FUSE` : cette variable empêche GVFS de démarrer le backend FUSE, ce qui peut être souhaitable ou inutile selon le contexte.
- `GIO_USE_VFS` : cette variable permet de choisir le nom d’une implémentation GVFS et de remplacer l’implémentation par défaut, notamment à des fins de débogage. L’implémentation des fichiers locaux incluse dans GIO s’appelle `local`, tandis que celle fournie par le module GVFS s’appelle `gvfs`. Les logiciels système définissent souvent cette variable sur `local` afin d’éviter que les API `GFile` effectuent des appels D-Bus inutiles. La valeur spéciale `help` affiche sur la sortie standard la liste des implémentations disponibles.

### Variables réservées au débogage de GIO

Les variables suivantes servent uniquement au débogage de GIO ou des modules qu’il charge. Elles ne doivent pas être définies dans un environnement de production.

- `GIO_USE_FILE_MONITOR` : sélectionne une implémentation de `GFileMonitor` à des fins de débogage. Sous Linux, l’implémentation locale incluse dans GIO s’appelle `inotify`. Selon la plateforme, d’autres implémentations compilées sous forme de modules peuvent s’appeler `kqueue` ou `win32`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_VOLUME_MONITOR` : sélectionne une implémentation de `GVolumeMonitor`. L’implémentation locale incluse dans GIO s’appelle `unix`, tandis que l’implémentation fondée sur udisks2, fournie par le module GVFS, s’appelle `udisks2`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_MEMORY_MONITOR` : sélectionne une implémentation de `GMemoryMonitor`. Les implémentations incluses dans GIO s’appellent `dbus`, `portal` et `win32`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_NETWORK_MONITOR` : sélectionne une implémentation de `GNetworkMonitor`). Les implémentations incluses dans GIO s’appellent `netlink`, `networkmanager` et `portal`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_POWER_PROFILE_MONITOR` : sélectionne une implémentation de `GPowerProfileMonitor`. Les implémentations incluses dans GIO s’appellent `dbus` et `portal`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_TLS` : sélectionne une implémentation de `GTlsBackend`). GIO ne fournit aucune implémentation de `GTlsBackend` ; l’implémentation fondée sur GnuTLS, fournie par le module glib-networking, s’appelle `gnutls`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GIO_USE_PORTALS` : remplace la détection des portails et force leur utilisation pour différentes fonctionnalités de GIO, notamment pour les tests et le débogage. Cette variable n’est pas destinée à un environnement de production.
- `GIO_MODULE_DIR` : lorsqu’elle contient un chemin, GIO charge les modules depuis ce répertoire alternatif au lieu du répertoire intégré à GIO. Cela peut être utile, par exemple, pour exécuter des tests. Cette variable est ignorée lorsqu’un programme s’exécute avec le bit SUID.
- `GIO_EXTRA_MODULES` : lorsqu’elle contient un chemin, ou plusieurs chemins séparés par deux-points, GIO tente de charger des modules supplémentaires depuis ces emplacements. Cette variable est ignorée lorsqu’un programme s’exécute avec le bit SUID.
- `GNOTIFICATION_BACKEND` : sélectionne une implémentation de `GNotificationBackend`). Les implémentations incluses dans GIO s’appellent `freedesktop`, `cocoa`, `gtk` et `portal`). La valeur spéciale `help` affiche les implémentations disponibles.
- `GSETTINGS_BACKEND` : sélectionne une implémentation de `GSettingsBackend`). L’implémentation en mémoire incluse dans GIO s’appelle `memory`, et celle fournie par dconf s’appelle `dconf`. La valeur spéciale `help` affiche les implémentations disponibles.
- `GSETTINGS_SCHEMA_DIR` : indique des répertoires supplémentaires dans lesquels rechercher les schémas compilés de `GSettings`), en complément des sous-répertoires `glib-2.0/schemas` des répertoires de données système XDG. Pour spécifier plusieurs répertoires, utiliser `G_SEARCHPATH_SEPARATOR_S` comme séparateur.
- `DBUS_SYSTEM_BUS_ADDRESS` : variable consultée pour trouver l’adresse du bus D-Bus système. La définition du format des adresses D-Bus est disponible dans la [spécification D-Bus](https://dbus.freedesktop.org/doc/dbus-specification.html`). Définir cette variable remplace les mécanismes propres à la plateforme pour déterminer l’adresse du bus système.
- `DBUS_SESSION_BUS_ADDRESS` : variable consultée pour trouver l’adresse du bus D-Bus de session. Définir cette variable remplace les mécanismes propres à la plateforme pour déterminer l’adresse du bus de session.
- `DBUS_STARTER_BUS_TYPE` : variable consultée pour identifier le bus de démarrage d’une application lancée par activation D-Bus. Les valeurs possibles sont `system` et `session`.
- `G_DBUS_DEBUG` : accepte une liste d’options de débogage qui demandent à GLib d’afficher différents types d’informations lors de l’utilisation des fonctions D-Bus :
  - `transport` : affiche l’activité d’entrées-sorties, par exemple les lectures et écritures.
  - `message` : affiche tous les messages D-Bus envoyés et reçus.
  - `payload` : affiche le contenu des messages D-Bus ; implique également `message`.
  - `call` : trace l’utilisation des API `g_dbus_connection_call(`)` et `g_dbus_connection_call_sync(`)`.
  - `signal` : indique la réception d’un signal D-Bus.
  - `incoming` : indique la réception d’un appel de méthode D-Bus.
  - `return` : indique le renvoi d’une réponse via l’API `GDBusMethodInvocation`.
  - `emission` : trace l’utilisation de l’API `g_dbus_connection_emit_signal(`)`.
  - `authentication` : affiche des informations sur l’authentification des connexions.
  - `address` : affiche des informations sur la recherche d’adresses et le lancement automatique de D-Bus.
  - `all` : active toutes les options de débogage.
  - `help` : affiche sur la sortie standard la liste des options prises en charge.
- `G_DBUS_COOKIE_SHA1_KEYRING_DIR` : permet de remplacer le répertoire utilisé pour stocker le trousseau de clés du mécanisme d’authentification `DBUS_COOKIE_SHA1`. Normalement, le répertoire utilisé est `.dbus-keyrings` dans le répertoire personnel de l’utilisateur. Ce mécanisme d’authentification, et donc cette variable d’environnement, est désactivé lorsqu’un programme s’exécute avec le bit SUID.
- `G_DBUS_COOKIE_SHA1_KEYRING_DIR_IGNORE_PERMISSION` : lorsqu’elle est définie, les permissions du répertoire utilisé pour le mécanisme `DBUS_COOKIE_SHA1` ne sont pas vérifiées. Normalement, ce répertoire doit être lisible uniquement par l’utilisateur concerné.

## Étendre GIO

Une grande partie des fonctionnalités accessibles par GIO est implémentée dans des modules chargeables. Ces modules constituent un moyen pratique d’étendre GIO.

En plus de l’API `GIOModule`), qui permet d’écrire de tels modules, GIO possède un mécanisme permettant de définir des points d’extension et d’enregistrer des implémentations correspondantes. Voir `GIOExtensionPoint`.

Les points d’extension suivants sont actuellement définis par GIO :

- `G_VFS_EXTENSION_POINT_NAME`) : permet de remplacer les fonctionnalités de la classe `GVfs`). Les implémentations de ce point d’extension doivent dériver de `GVfs`). GIO utilise l’implémentation active possédant la priorité la plus élevée, selon le résultat de `g_vfs_is_active()`). GIO fournit une implémentation pour les fichiers locaux ; GVFS en fournit une qui prend en charge tous ses backends.
- `G_VOLUME_MONITOR_EXTENSION_POINT_NAME`) : permet d’ajouter des moniteurs de volumes. Les implémentations doivent dériver de `GVolumeMonitor`). GIO utilise toutes les extensions enregistrées. GVFS fournit une implémentation qui fonctionne avec son implémentation de `GVfs`).
- `G_NATIVE_VOLUME_MONITOR_EXTENSION_POINT_NAME`) : permet de remplacer le moniteur de volumes « natif ». Les implémentations doivent dériver de `GNativeVolumeMonitor`). GIO utilise l’extension prise en charge ayant la priorité la plus élevée, selon `GVolumeMonitorClass.is_supported()`). GIO fournit une implémentation pour les montages locaux ; GVFS en fournit une fondée sur udisks2.
- `G_LOCAL_FILE_MONITOR_EXTENSION_POINT_NAME`) : permet de remplacer l’implémentation du moniteur de fichiers locaux. Les implémentations doivent dériver de `GLocalFileMonitor`). GIO utilise l’implémentation prise en charge ayant la priorité la plus élevée, selon `GLocalFileMonitorClass.is_supported()`). GIO utilise ce point d’extension en interne pour choisir entre ses implémentations de surveillance des fichiers fondées sur le polling et sur inotify.
- `G_LOCAL_DIRECTORY_MONITOR_EXTENSION_POINT_NAME`) : permet de remplacer l’implémentation du moniteur de répertoires locaux. Les implémentations doivent dériver de `GLocalDirectoryMonitor`). GIO utilise l’implémentation prise en charge ayant la priorité la plus élevée, selon `GLocalDirectoryMonitorClass.is_supported()`). GIO utilise ce point d’extension en interne pour choisir entre ses implémentations de surveillance des répertoires fondées sur le polling et sur inotify.
- `G_DESKTOP_APP_INFO_LOOKUP_EXTENSION_POINT_NAME`) : disponible uniquement sous Unix. Permet de fournir une méthode associant des gestionnaires par défaut à des schémas d’URI. Les implémentations doivent implémenter l’interface `GDesktopAppInfoLookup`). GIO utilise l’extension possédant la priorité la plus élevée. Ce point d’extension a été abandonné dans GLib 2.28. Il reste disponible pour préserver la stabilité de l’API et de l’ABI, mais GIO ne l’utilise plus pour déterminer les gestionnaires par défaut. Le mécanisme de gestion MIME est utilisé à sa place, avec les pseudo-types MIME `x-scheme-handler`.
- `G_NOTIFICATION_BACKEND_EXTENSION_POINT_NAME`) : permet de fournir une autre implémentation pour l’envoi de notifications. Les implémentations doivent dériver du type `GNotificationBackend`). GIO fournit des implémentations fondées sur l’interface D-Bus de notification freedesktop, l’API Cocoa de macOS, l’API D-Bus de GNOME Shell et le portail de bureau.
- `G_SETTINGS_BACKEND_EXTENSION_POINT_NAME`) : permet de fournir un autre stockage pour `GSettings`). Les implémentations doivent dériver du type `GSettingsBackend`). GIO fournit une implémentation fondée sur des fichiers keyfile ; dconf en fournit une autre.
- `G_PROXY_EXTENSION_POINT_NAME`) : permet de fournir des implémentations de proxy réseau. Les implémentations doivent fournir l’interface `GProxy`) et porter le nom du protocole réseau qu’elles prennent en charge. glib-networking fournit une implémentation fondée sur libproxy.
- `G_TLS_BACKEND_EXTENSION_POINT_NAME`) : permet de fournir des implémentations de prise en charge de TLS. Les implémentations doivent fournir l’interface `GTlsBackend`). glib-networking fournit une implémentation de ce point d’extension.
- `G_NETWORK_MONITOR_EXTENSION_POINT_NAME`) : permet de fournir des implémentations de surveillance de la connectivité réseau. Les implémentations doivent fournir l’interface `GNetworkMonitor`). GIO en fournit qui utilisent l’interface netlink du noyau Linux, l’interface D-Bus de NetworkManager et le portail de bureau.
- `G_MEMORY_MONITOR_EXTENSION_POINT_NAME`) : permet de fournir des implémentations de surveillance de l’utilisation de la mémoire. Les implémentations doivent fournir l’interface `GMemoryMonitor`). GIO en fournit qui utilisent l’interface D-Bus `org.freedesktop.LowMemoryMonitor`), l’API Windows et le portail de bureau.
- `G_POWER_PROFILE_MONITOR_EXTENSION_POINT_NAME`) : permet de fournir des implémentations de surveillance des profils énergétiques. Les implémentations doivent fournir l’interface `GPowerProfileMonitor`). GIO en fournit qui utilisent l’interface D-Bus `org.freedesktop.UPower.PowerProfiles`) et le portail de bureau.

## Références API et documentation complémentaire

- [GIO — Référence API 2.0](https://docs.gtk.org/gio/)
- [GIO — Présentation générale](https://docs.gtk.org/gio/overview.html)
- [GIO — GFile](https://docs.gtk.org/gio/iface.File.html)
- [GIO — GTask](https://docs.gtk.org/gio/class.Task.html)
- [GIO — GDBusConnection](https://docs.gtk.org/gio/class.DBusConnection.html)
- [GLib — Documentation des applications](https://docs.gtk.org/glib/)

Les noms des symboles API et des variables d’environnement restent inchangés afin de permettre leur recherche directe dans la documentation de référence.
