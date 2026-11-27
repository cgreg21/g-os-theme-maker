# GNOME Shell 51 : actions desktop, actions D-Bus et menus contextuels

Ce chapitre explique comment exposer les actions supplémentaires d'une application dans un menu contextuel de lanceur. Il distingue les actions déclarées dans un fichier `.desktop` des actions dynamiques exportées par une application sur D-Bus.

## 1. Trois mécanismes à ne pas confondre

GNOME et les applications utilisent plusieurs mécanismes complémentaires :

- **Desktop Actions** : actions statiques déclarées dans le fichier `.desktop`, par exemple « Nouvelle fenêtre » ou « Nouvelle conversation » ;
- **GAction** : actions nommées fournies par une application ou une fenêtre, avec éventuellement un état et un paramètre ;
- **org.freedesktop.Application** : interface D-Bus normalisée qui permet notamment d'activer une application ou une Desktop Action.

Une action Desktop n'est pas automatiquement une GAction. Son nom, sa source et sa méthode d'activation sont différents.

## 2. Déclarer les actions dans un fichier desktop

La clé `Actions` du groupe principal énumère les identifiants des actions disponibles. Chaque identifiant doit correspondre à un groupe `Desktop Action IDENTIFIANT`.

Exemple :

```ini
[Desktop Entry]
Type=Application
Name=Example
Exec=example
Icon=example
Actions=new-window;private-window;

[Desktop Action new-window]
Name=New Window
Exec=example --new-window

[Desktop Action private-window]
Name=New Private Window
Exec=example --private-window
```

Les règles importantes sont simples :

- l'identifiant de l'action est technique et stable ;
- `Name` est le libellé localisé présenté à l'utilisateur ;
- `Icon` est facultatif ;
- `Exec` est requis pour la compatibilité avec les implémentations qui n'utilisent pas l'activation D-Bus ;
- une action absente de la liste `Actions` doit être ignorée.

Les actions doivent être pertinentes depuis un lanceur, indépendamment de l'état d'une fenêtre particulière.

## 3. Lire les actions d'une application dans Shell

Le chapitre 81 a présenté `Shell.App` et le catalogue d'applications. L'objet `Shell.App` fournit ici le `GDesktopAppInfo` associé au fichier desktop.

```js
function logDesktopActions(app) {
    const appInfo = app.get_app_info();
    if (!appInfo)
        return;

    for (const actionName of appInfo.list_actions()) {
        const label = appInfo.get_action_name(actionName);
        log(`${actionName}: ${label}`);
    }
}
```

`list_actions()` retourne les identifiants des actions déclarées. `get_action_name()` retourne le libellé destiné à l'utilisateur dans la langue courante.

Ne présentez pas directement l'identifiant technique comme libellé. Ne construisez pas non plus les libellés en analysant le fichier desktop à la main : GIO prend déjà en charge le format et la localisation.

## 4. Activer une Desktop Action depuis Shell

Pour activer une action Desktop connue, utilisez `Shell.App.launch_action()` :

```js
function launchNewWindow(appSystem) {
    const app = appSystem.lookup_app('org.gnome.Nautilus.desktop');
    if (!app)
        return;

    const appInfo = app.get_app_info();
    const actions = appInfo?.list_actions() ?? [];

    if (actions.includes('new-window'))
        app.launch_action('new-window', 0, -1);
}
```

Les paramètres sont :

- le nom de l'action tel qu'il apparaît dans `list_actions()` ;
- l'horodatage de l'événement, ou `0` pour l'horodatage courant ;
- l'index de l'espace de travail, ou `-1` pour le choix par défaut.

Ne supposez pas que toutes les applications proposent `new-window`. Vérifiez toujours la liste des actions avant de l'activer.

## 5. Construire un menu contextuel simple

Dans une extension GNOME Shell, `PopupMenu.PopupMenuItem` permet de créer un élément de menu. Le code suivant ajoute les Desktop Actions disponibles à un menu existant :

```js
import * as PopupMenu from
    'resource:///org/gnome/shell/ui/popupMenu.js';

function addDesktopActions(menu, app) {
    const appInfo = app.get_app_info();
    if (!appInfo)
        return;

    const actions = appInfo.list_actions();
    if (actions.length === 0)
        return;

    menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

    for (const actionName of actions) {
        const label = appInfo.get_action_name(actionName);
        if (!label)
            continue;

        const item = new PopupMenu.PopupMenuItem(label);
        item.connect('activate', () => {
            app.launch_action(actionName, 0, -1);
        });

        menu.addMenuItem(item);
    }
}
```

Cet exemple suppose que le menu appartient à l'extension et que l'objet `app` reste valide pendant son affichage. Les modules `resource:///org/gnome/shell/ui/` sont des API internes du Shell : leur usage doit être testé sur chaque version prise en charge.

Pour un menu de lanceur, reconstruisez les éléments lorsque le menu s'ouvre ou lorsque l'application change. Évitez de créer des éléments à chaque mouvement du pointeur ou de conserver des éléments liés à une application qui n'existe plus.

## 6. Actions dynamiques exportées sur D-Bus

Une application peut aussi exposer des actions GAction à travers son groupe d'actions D-Bus. Elles sont différentes des Desktop Actions du fichier `.desktop`.

`Shell.App.get_action_group()` donne accès au groupe d'actions associé à l'application lorsqu'il est disponible. Les actions peuvent être listées et interrogées avec l'interface `Gio.ActionGroup`.

```js
const actionGroup = app.get_action_group();

if (actionGroup) {
    for (const actionName of actionGroup.list_actions())
        log(actionName);
}
```

La présence d'un groupe ne garantit pas que toutes les actions soient adaptées à un menu de lanceur. Une action peut dépendre de l'état d'une fenêtre, demander un paramètre ou ne pas être activable dans le contexte courant.

Avant de présenter une action, vérifiez son existence et son état activable. Pour une action avec paramètre, vérifiez aussi le type attendu. Ne fabriquez pas de paramètres arbitraires.

## 7. Desktop Action et ActivateAction D-Bus

La méthode `Shell.App.activate_action()` utilise l'interface D-Bus `org.freedesktop.Application`. Elle ne doit pas être confondue avec `Shell.App.launch_action()`, qui lance une action déclarée dans le fichier desktop.

Utilisez le mécanisme correspondant à la source de l'action :

- action issue de `DesktopAppInfo.list_actions()` : `launch_action()` ;
- action de l'interface D-Bus `org.freedesktop.Application` : `activate_action()` ;
- action GAction d'un groupe déjà obtenu : méthodes de `Gio.ActionGroup`.

L'activation D-Bus est asynchrone et doit être terminée avec la méthode de fin correspondante. Gérez les erreurs et l'annulation éventuelle au lieu de considérer l'appel comme réussi dès son lancement.

## 8. Menus applicatifs et menus de lanceur

Les anciens menus d'application affichés dans la barre supérieure ne sont plus le modèle recommandé. Les applications GNOME modernes placent leurs commandes principales dans leur propre interface, généralement dans la barre d'en-tête ou le menu principal.

Un menu contextuel de lanceur répond à un autre besoin : proposer des raccourcis d'ouverture ou des tâches rapides sans remplacer l'interface de l'application.

Ne déplacez pas toutes les commandes d'une application dans le menu du lanceur. Réservez les Desktop Actions aux opérations courtes, fréquentes et compréhensibles sans ouvrir l'application.

## 9. Sécurité et robustesse

- N'exécutez pas directement une chaîne `Exec` lue depuis un fichier desktop.
- N'utilisez pas `GLib.spawn_command_line_async()` pour contourner les API de lancement.
- Ne construisez pas une commande à partir d'une entrée utilisateur.
- Vérifiez que l'action existe avant de l'activer.
- Ne supposez pas qu'une application expose un groupe d'actions D-Bus.
- Traitez les applications sans fichier desktop associé.
- Fermez ou reconstruisez les menus lorsque l'application disparaît.
- Déconnectez les signaux et détruisez les éléments créés par l'extension dans son cycle de désactivation.

Le lancement via Shell ou GIO conserve le contexte de lancement et les mécanismes d'activation prévus par la plateforme.

## 10. Tests pratiques

Vérifiez les cas suivants dans GNOME Shell 51 :

- application sans Desktop Action ;
- application avec une ou plusieurs actions ;
- libellés traduits ;
- action dont le groupe desktop est absent ou incomplet ;
- action qui démarre une nouvelle fenêtre ;
- application activable par D-Bus ;
- application avec groupe GAction dynamique ;
- action GAction désactivée ;
- application supprimée pendant que le menu est ouvert ;
- fermeture du menu puis désactivation de l'extension ;
- application Flatpak et application native.

Vérifiez qu'une action Desktop n'est pas affichée deux fois parce qu'elle est également implémentée en interne par une GAction.

## 11. Checklist

- [ ] Les identifiants sont lus depuis `list_actions()`.
- [ ] Les libellés sont obtenus avec `get_action_name()`.
- [ ] Les actions desktop sont lancées avec `Shell.App.launch_action()`.
- [ ] Les actions D-Bus sont distinguées des actions desktop.
- [ ] Les GActions sont vérifiées avant d'être présentées.
- [ ] Les actions désactivées ou incompatibles sont masquées ou désactivées.
- [ ] Le menu est reconstruit au bon moment.
- [ ] Aucun fichier desktop ni aucune commande `Exec` n'est exécuté manuellement.

## 12. Sources et limites

Les Desktop Actions sont définies par la spécification freedesktop. GNOME Shell expose les méthodes de lancement correspondantes sur `Shell.App`. Les menus construits avec `PopupMenu` utilisent des modules internes du Shell et ne constituent pas une API stable entre versions.

- [Freedesktop : Additional application actions](https://specifications.freedesktop.org/desktop-entry/latest/extra-actions.html)
- [Freedesktop : Desktop Entry Specification](https://specifications.freedesktop.org/desktop-entry/latest-single/)
- [GNOME Shell 51 : Shell.App](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/class.App.html)
- [GNOME Shell : Shell.App.launch_action](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.App.launch_action.html)
- [GIO : DesktopAppInfo.list_actions](https://docs.gtk.org/gio-unix/method.DesktopAppInfo.list_actions.html)
- [GIO : DesktopAppInfo.get_action_name](https://docs.gtk.org/gio-unix/method.DesktopAppInfo.get_action_name.html)
- [GIO : DesktopAppInfo.launch_action](https://docs.gtk.org/gio-unix/method.DesktopAppInfo.launch_action.html)
- [GNOME : évolution des menus applicatifs](https://wiki.gnome.org/HowDoI/ApplicationMenu)
