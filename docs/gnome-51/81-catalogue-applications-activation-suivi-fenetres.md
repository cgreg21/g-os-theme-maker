# GNOME Shell 51 : catalogue des applications, activation et suivi des fenêtres

Ce chapitre explique comment une extension peut retrouver une application installée, distinguer une application en cours d'exécution et associer une fenêtre à son application. Il couvre aussi l'activation d'une application sans contourner les mécanismes de lancement de GNOME.

## 1. Distinguer les trois objets

GNOME Shell expose plusieurs objets qui répondent à des besoins différents :

- `Shell.AppSystem` donne accès au catalogue d'applications et permet de retrouver une application par son identifiant desktop ;
- `Shell.App` représente une application dans Shell, avec son état, ses fenêtres et ses opérations d'activation ;
- `Shell.WindowTracker` associe les fenêtres Mutter aux applications correspondantes.

Ne confondez pas ces objets avec `Gio.AppInfo`. Cette interface décrit une application installée et fournit des opérations génériques de lancement, sans fournir le suivi des fenêtres propre à Shell.

## 2. Accéder au catalogue d'applications

Le catalogue est accessible depuis l'objet global de Shell. Pour une extension, utilisez le module `Main` déjà chargé par GNOME Shell :

```js
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const appSystem = Shell.Global.get().get_app_system();
const app = appSystem.lookup_app('org.gnome.Nautilus.desktop');

if (app)
    log(`Application trouvée : ${app.get_name()}`);
```

Dans du code GJS d'extension, le symbole `Shell` doit être importé explicitement depuis l'introspection si vous utilisez cette forme. Pour limiter les dépendances aux détails internes, préférez le service déjà utilisé par votre fonctionnalité et vérifiez le module d'import correspondant à GNOME Shell 51.

L'identifiant attendu est généralement le nom du fichier desktop, par exemple `org.gnome.Nautilus.desktop`. Ne le déduisez pas du nom affiché dans le menu : le nom traduit et l'identifiant technique sont deux valeurs différentes.

## 3. Retrouver une application

La méthode `lookup_app()` renvoie un objet `Shell.App` ou `null`. Il faut donc toujours gérer l'absence de résultat :

```js
const app = appSystem.lookup_app('org.gnome.Nautilus.desktop');

if (!app) {
    log('Application absente du catalogue');
    return;
}

log(app.get_id());
log(app.get_name());
```

Le catalogue propose également des recherches par classe de fenêtre ou par identifiant de démarrage. Ces méthodes sont utiles pour rapprocher une fenêtre d'une entrée desktop, mais ne constituent pas une preuve absolue : certaines applications utilisent plusieurs fenêtres, des classes particulières ou des identifiants incomplets.

## 4. Distinguer applications installées et applications actives

Le catalogue permet d'obtenir les applications installées et celles qui possèdent actuellement au moins une fenêtre suivie. Ces listes ne répondent pas à la même question :

- une application installée peut ne pas être lancée ;
- une application active peut avoir plusieurs fenêtres ;
- une fenêtre isolée sans association desktop peut être représentée par une application liée à cette fenêtre.

Pour une liste de tâches ou un indicateur d'applications ouvertes, utilisez les applications actives plutôt que de parcourir tout le catalogue puis de deviner leur état.

Les applications et leurs fenêtres évoluent pendant la session. Ne conservez pas une copie permanente de la liste sans écouter les signaux appropriés.

## 5. Suivre les changements du catalogue

Le signal `installed-changed` indique que le catalogue d'applications a changé. Il faut alors reconstruire les données dérivées utilisées par l'extension.

```js
enable() {
    this._appSystem = Shell.Global.get().get_app_system();
    this._installedChangedId = this._appSystem.connect(
        'installed-changed',
        () => this._reloadApplications()
    );

    this._reloadApplications();
}

disable() {
    if (this._installedChangedId) {
        this._appSystem.disconnect(this._installedChangedId);
        this._installedChangedId = 0;
    }

    this._appSystem = null;
    this._applications = [];
}
```

L'exemple suppose que `Shell` est importé et que `_reloadApplications()` remplace proprement les données précédentes. Si l'extension ne présente pas un catalogue, elle n'a pas besoin de maintenir cette liste.

Le signal `app-state-changed` permet de suivre les changements d'état d'une application. N'écoutez que les événements nécessaires à l'interface : une mise à jour trop fréquente peut provoquer des reconstructions inutiles.

## 6. Associer une fenêtre à une application

`Shell.WindowTracker` fournit notamment l'application associée à une fenêtre et l'application actuellement focalisée. Il évite de refaire soi-même les heuristiques basées sur WM_CLASS, l'identifiant d'application GTK ou les informations de démarrage.

```js
const tracker = Shell.Global.get().get_window_tracker();
const focusedApp = tracker.get_focus_app();

if (focusedApp)
    log(`Application active : ${focusedApp.get_name()}`);
```

Le signal `tracked-windows-changed` permet de réagir aux changements d'association. La propriété `focus-app` peut être observée avec `notify::focus-app`.

Une fenêtre peut ne pas être associée à une application connue. Le code doit accepter ce cas sans planter ni inventer un identifiant.

## 7. Activer une application correctement

Pour une action d'extension qui doit ouvrir ou ramener une application au premier plan, utilisez l'objet `Shell.App` :

```js
const app = appSystem.lookup_app('org.gnome.Nautilus.desktop');

if (app)
    app.activate();
```

L'activation Shell tient compte de l'état de l'application : elle peut lancer l'application si elle n'est pas active, ou présenter une fenêtre existante. C'est généralement préférable à l'exécution manuelle d'une commande avec `GLib.spawn_command_line_async()`.

Pour demander une nouvelle fenêtre, vérifiez d'abord `can_open_new_window()`, puis utilisez `open_new_window()` avec l'index d'espace de travail approprié. Ne supposez pas que toutes les applications prennent en charge l'ouverture d'une nouvelle fenêtre.

## 8. Quand utiliser Gio.AppInfo

Utilisez `Gio.AppInfo` lorsque le besoin est générique et ne dépend pas du suivi interne de GNOME Shell : obtenir l'application par défaut pour un type MIME, vérifier si une application accepte des URI ou lancer un fichier avec son application associée.

```js
import Gio from 'gi://Gio';

const appInfo = Gio.AppInfo.get_default_for_type(
    'text/plain',
    false
);

if (appInfo)
    log(appInfo.get_display_name());
```

Pour lancer des fichiers ou des URI, privilégiez les méthodes de `Gio.AppInfo` et fournissez un contexte de lancement adapté lorsque l'API le permet. N'utilisez pas une chaîne de commande construite à partir d'un chemin ou d'une entrée utilisateur.

Dans une extension Shell, ne remplacez pas automatiquement `Shell.App.activate()` par `Gio.AppInfo.launch()` : la première méthode gère l'activation et la présentation des fenêtres, la seconde est une opération de lancement générique.

## 9. Contexte de lancement et espace de travail

GNOME Shell fournit un contexte de lancement qui peut porter un horodatage et un espace de travail cible. L'horodatage permet au système de gérer correctement la séquence de démarrage et le focus ; l'espace de travail évite de lancer une application dans un contexte inattendu.

N'inventez pas un horodatage arbitraire. Lorsqu'une API Shell réalise déjà l'activation, laissez-la gérer ce contexte. Pour un lancement GIO explicite, utilisez le contexte approprié à l'action et au point d'entrée de l'extension.

## 10. Cycle de vie et nettoyage

Les objets du catalogue sont gérés par Shell, mais les connexions de signaux créées par l'extension lui appartiennent. Déconnectez-les dans `disable()`.

- Conservez les identifiants de connexion, pas des booléens approximatifs.
- Ne connectez pas plusieurs fois le même signal à chaque rafraîchissement.
- Ne gardez pas une référence à une fenêtre après sa destruction.
- Recalculez les listes lorsque le catalogue ou les associations changent.
- Traitez les résultats absents et les applications liées à une fenêtre.
- Évitez de parcourir tout le catalogue à chaque changement de focus.

Pour les signaux de fenêtres, préférez le suivi centralisé de Shell plutôt qu'une collection parallèle de connexions sur toutes les fenêtres.

## 11. Tests pratiques

Effectuez les vérifications dans une session GNOME Shell 51 :

- application installée mais non lancée ;
- application lancée avec une seule fenêtre ;
- application avec plusieurs fenêtres ;
- fenêtre de dialogue transitoire ;
- application retirée ou installée pendant la session ;
- fenêtre sans identifiant desktop exploitable ;
- application déjà active au moment de l'activation ;
- demande d'ouverture d'une nouvelle fenêtre non prise en charge ;
- désactivation de l'extension après plusieurs changements du catalogue ;
- absence de connexions résiduelles après `disable()`.

Testez également les applications Flatpak : leur identifiant desktop reste utilisable dans le catalogue, mais leur environnement d'exécution et leurs permissions ne doivent pas être assimilés à ceux d'une application native.

## 12. Checklist

- [ ] Les identifiants desktop sont utilisés plutôt que les noms traduits.
- [ ] Les résultats `null` sont traités.
- [ ] `Shell.AppSystem` sert au catalogue et à la recherche.
- [ ] `Shell.App` sert à l'activation et à l'état Shell.
- [ ] `Shell.WindowTracker` sert à l'association fenêtre/application.
- [ ] `Gio.AppInfo` est réservé aux opérations génériques d'applications.
- [ ] Les signaux du catalogue sont déconnectés dans `disable()`.
- [ ] Les listes sont actualisées sans balayages inutiles.
- [ ] Les tests couvrent les applications multi-fenêtres et Flatpak.

## 13. Sources et limites

Les classes `Shell.App`, `Shell.AppSystem`, `Shell.WindowTracker` et `Shell.Global` font partie de l'API documentée de GNOME Shell 51, mais les modules d'interface importés depuis `resource:///org/gnome/shell/ui/` restent des API internes pour les extensions. Vérifiez les imports et le comportement sur la version réellement ciblée.

- [GNOME Shell 51 : Shell.AppSystem.lookup_app](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.AppSystem.lookup_app.html)
- [GNOME Shell 51 : Shell.App.get_id](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.App.get_id.html)
- [GNOME Shell 51 : Shell.App.open_new_window](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.App.open_new_window.html)
- [GNOME Shell 51 : Shell.AppSystem.installed-changed](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/signal.AppSystem.installed-changed.html)
- [GNOME Shell 51 : Shell.Global.create_app_launch_context](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.Global.create_app_launch_context.html)
- [GNOME Shell 51 : Shell.WindowTracker](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/class.WindowTracker.html)
- [GLib : Gio.AppInfo](https://docs.gtk.org/gio/iface.AppInfo.html)
