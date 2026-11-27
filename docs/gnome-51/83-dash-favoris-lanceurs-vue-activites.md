# GNOME Shell 51 : Dash, applications favorites et lanceurs dans la vue Activités

Ce chapitre approfondit le fonctionnement visible du Dash et des favoris d'applications. Il complète le chapitre 73, consacré à l'implémentation des fournisseurs de recherche d'extensions, et le chapitre 81, consacré au catalogue `Shell.App`.

## 1. Distinguer les trois zones

La vue Activités rassemble trois usages complémentaires :

- le sélecteur de fenêtres permet de retrouver une fenêtre déjà ouverte ;
- le Dash regroupe les applications favorites et les applications en cours d'exécution ;
- la grille des applications donne accès aux applications installées.

La recherche constitue un accès transversal : elle peut retrouver des applications et transmettre la requête aux fournisseurs activés dans les paramètres de recherche.

Une extension doit choisir le point d'intégration correspondant à son besoin. Ajouter un raccourci permanent au Dash n'est pas la même opération que fournir un résultat de recherche ou ajouter une action au menu contextuel d'un lanceur.

## 2. Favoris : le réglage de référence

La liste des favoris est stockée dans la clé GSettings `favorite-apps` du schéma `org.gnome.shell`. Elle contient des identifiants de fichiers desktop, dans l'ordre d'affichage souhaité.

Lire la liste depuis un terminal :

```sh
gsettings get org.gnome.shell favorite-apps
```

Définir une liste pour l'utilisateur courant :

```sh
gsettings set org.gnome.shell favorite-apps "['org.gnome.Nautilus.desktop', 'org.gnome.Terminal.desktop', 'org.gnome.TextEditor.desktop']"
```

Réinitialiser la clé à sa valeur par défaut :

```sh
gsettings reset org.gnome.shell favorite-apps
```

Utilisez les identifiants réellement présents sur le système. Un nom de paquet Flatpak, un nom d'exécutable et un identifiant desktop ne sont pas nécessairement identiques.

La clé représente une préférence utilisateur. Une extension ne doit pas la réécrire à chaque activation : cela écraserait les choix de l'utilisateur et pourrait provoquer des changements répétés de l'ordre des favoris.

## 3. Définir des favoris par défaut pour un parc de postes

Pour une configuration administrée, dconf permet de fournir une valeur système par défaut. Le profil utilisateur doit inclure une base de données système, par exemple :

```ini
user-db:user
system-db:local
```

Le fichier de clés peut ensuite contenir :

```ini
[org/gnome/shell]
favorite-apps = ['org.gnome.Nautilus.desktop', 'org.gnome.Terminal.desktop']
```

Après modification des bases de données, exécutez `dconf update`. Une politique de verrouillage peut rendre la clé non modifiable, mais elle doit être réservée aux postes réellement administrés : verrouiller les favoris retire à l'utilisateur la possibilité de les personnaliser.

Ne confondez pas une valeur par défaut d'entreprise avec une préférence personnelle. Documentez clairement la portée de la configuration et son mode de retour arrière.

## 4. Observer les applications depuis une extension

Le chapitre 81 a présenté `Shell.AppSystem` et `Shell.App`. Une extension peut utiliser le catalogue du Shell pour retrouver une application et lire son état :

```js
import Shell from 'gi://Shell';

function inspectApplication(desktopId) {
    const appSystem = Shell.AppSystem.get_default();
    const app = appSystem.lookup_app(desktopId);

    if (!app)
        return null;

    return {
        id: app.get_id(),
        name: app.get_name(),
        state: app.get_state(),
        windows: app.get_n_windows(),
    };
}
```

L'identifiant transmis à `lookup_app()` est généralement le nom du fichier desktop, suffixe `.desktop` compris. Une recherche infructueuse doit être traitée normalement : une application peut être absente, masquée ou ne pas disposer d'une entrée desktop exploitable.

Pour observer les changements du catalogue ou de l'état des applications, les signaux `installed-changed` et `app-state-changed` de `Shell.AppSystem` sont disponibles. Déconnectez-les dans `disable()` :

```js
import Shell from 'gi://Shell';

import {Extension} from
    'resource:///org/gnome/shell/extensions/extension.js';

export default class ExampleExtension extends Extension {
    enable() {
        this._appSystem = Shell.AppSystem.get_default();
        this._installedChangedId =
            this._appSystem.connect('installed-changed', () => {
                this._refreshApplicationData();
            });
    }

    disable() {
        if (this._installedChangedId) {
            this._appSystem.disconnect(this._installedChangedId);
            this._installedChangedId = 0;
        }

        this._appSystem = null;
    }

    _refreshApplicationData() {
        // Recalculer uniquement les données réellement affichées.
    }
}
```

L'import de `Extension` est explicite afin que l'extrait puisse être repris sans dépendance implicite. Les signaux et objets Shell sont des API internes ou de bas niveau : testez leur comportement sur GNOME Shell 51 et sur chaque version annoncée.

## 5. Favoris, applications actives et ordre du Dash

Le Dash n'est pas une simple copie de `favorite-apps`. Il présente les favoris et tient compte des applications en cours d'exécution. Une application active mais non favorite peut donc être visible pendant son exécution sans être ajoutée durablement aux favoris.

L'activation d'un lanceur suit le comportement de l'application :

- si aucune fenêtre n'est ouverte, l'application est lancée ;
- si des fenêtres existent, le Shell peut présenter la fenêtre la plus récemment utilisée ;
- si plusieurs fenêtres existent, le menu du lanceur peut permettre de choisir une fenêtre ;
- l'ouverture d'une nouvelle fenêtre dépend des capacités de l'application.

Pour ces opérations, réutilisez `Shell.App.activate()`, `activate_full()` ou `open_new_window()` selon le résultat attendu. Le chapitre 81 détaille ces méthodes. N'ouvrez pas directement un exécutable avec une commande construite à la main.

## 6. Ne pas reconstruire la grille d'applications inutilement

La grille est alimentée par le catalogue d'applications du Shell. Une extension qui souhaite seulement proposer un raccourci, une recherche ciblée ou une action rapide n'a pas besoin de remplacer la grille entière.

Avant de créer une interface personnalisée, vérifiez si le besoin peut être satisfait par :

- un favori géré par la préférence GNOME ;
- une Desktop Action dans le menu contextuel du lanceur ;
- un fournisseur de recherche d'extension ;
- une page de préférences ou un menu propre à l'extension.

Les vues internes telles que `AppDisplay`, les pages de catégories et les acteurs du Dash ne constituent pas une API publique stable. Les modifier directement augmente le risque de régression à chaque mise à jour du Shell. Si une intégration visuelle profonde est indispensable, isolez le code, ciblez explicitement GNOME Shell 51 et prévoyez un test de compatibilité dédié.

## 7. Bonnes pratiques pour une extension

- Ne modifiez pas `favorite-apps` sans action explicite de l'utilisateur.
- Préservez l'ordre des favoris existants lorsque vous ajoutez une fonctionnalité.
- Vérifiez qu'un identifiant desktop correspond à une application installée.
- Gérez les applications sans fenêtre et les applications sans fichier desktop.
- Écoutez uniquement les signaux nécessaires et déconnectez-les à la désactivation.
- Évitez de recalculer la grille complète à chaque changement d'état.
- Ne dupliquez pas les fonctions de recherche déjà fournies par GNOME.
- Préférez les API `Shell.App` documentées aux manipulations directes des acteurs internes.

## 8. Vérifications pratiques

Dans une session de test GNOME Shell 51 :

1. Relevez la valeur initiale de `favorite-apps`.
2. Ajoutez puis retirez un favori depuis l'interface GNOME.
3. Vérifiez que l'ordre affiché correspond à la préférence.
4. Lancez une application non favorite et observez son apparition dans le Dash.
5. Fermez toutes ses fenêtres et vérifiez son retrait éventuel.
6. Activez une application possédant plusieurs fenêtres et contrôlez le comportement du lanceur.
7. Déconnectez puis reconnectez l'extension pour détecter les signaux dupliqués.
8. Testez une application native, une application Flatpak et un identifiant desktop absent.
9. Vérifiez que la désactivation de l'extension ne modifie pas les favoris de l'utilisateur.

## 9. Checklist

- [ ] Les favoris sont traités comme une préférence utilisateur.
- [ ] Les identifiants desktop sont vérifiés.
- [ ] L'ordre de la liste est conservé.
- [ ] Les applications actives ne sont pas confondues avec les favoris persistants.
- [ ] Les méthodes d'activation de `Shell.App` sont utilisées.
- [ ] Les signaux sont déconnectés dans `disable()`.
- [ ] Aucune vue interne n'est modifiée sans nécessité.
- [ ] Les tests couvrent les applications natives, Flatpak et les cas absents.

## 10. Sources et limites

Les pages d'aide GNOME décrivent le comportement utilisateur du Dash, de la grille et des favoris. La documentation d'administration décrit la configuration de `favorite-apps` par GSettings et dconf. Les objets `Shell.AppSystem` et `Shell.App` sont documentés dans l'API du Shell ; les vues visuelles internes restent des détails d'implémentation.

- [GNOME : épingler des applications favorites au Dash](https://help.gnome.org/gnome-help/shell-apps-favorites.html)
- [GNOME : vue d'ensemble du Shell et des applications](https://help.gnome.org/gnome-help/shell-introduction.html)
- [GNOME : définir les applications favorites par défaut](https://help.gnome.org/admin/system-admin-guide/stable/desktop-favorite-applications.html.fr)
- [GNOME Shell 51 : Shell.AppSystem.lookup_app](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.AppSystem.lookup_app.html)
- [GNOME Shell 51 : Shell.App.get_id](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.App.get_id.html)
- [GNOME Shell 51 : Shell.Global.create_app_launch_context](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.Global.create_app_launch_context.html)

Les modules `resource:///org/gnome/shell/ui/` et les structures internes du Dash ne sont pas des contrats de compatibilité. Vérifiez toujours les sources de GNOME Shell 51.0 avant de dépendre d'un détail d'implémentation.
