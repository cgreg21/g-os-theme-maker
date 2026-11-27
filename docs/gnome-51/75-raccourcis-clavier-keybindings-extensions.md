# GNOME Shell 51 : raccourcis clavier et keybindings des extensions

Ce chapitre explique comment ajouter un raccourci clavier à une extension GNOME Shell 51, le rendre configurable avec GSettings et retirer proprement son enregistrement. Il distingue les raccourcis d'une extension des raccourcis système et des contrôleurs clavier GTK.

## 1. Choisir le bon mécanisme

Dans une extension GNOME Shell, un raccourci global doit être enregistré auprès du Shell. Pour une extension classique, le point d'entrée pratique est le gestionnaire de fenêtres exposé par `Main.wm`.

N'utilisez pas un contrôleur clavier GTK pour intercepter les frappes du bureau : `prefs.js` s'exécute dans un processus distinct et ne possède pas cette responsabilité.

Avant d'ajouter un raccourci, vérifiez qu'il apporte une action réellement utile. Préférez un raccourci configurable à une combinaison imposée et évitez de détourner une combinaison système déjà connue.

## 2. Déclarer la combinaison dans GSettings

Une clé de raccourci est une valeur de type tableau de chaînes. Le schéma peut fournir une combinaison par défaut :

```xml
<key name="toggle-panel" type="as">
  <default>['&lt;Super&gt;&lt;Alt&gt;p']</default>
  <summary>Afficher ou masquer le panneau</summary>
</key>
```

Le nom de la clé doit rester stable. Documentez la combinaison proposée et laissez l'utilisateur la modifier depuis les préférences lorsque cela est pertinent.

Une combinaison vide ou désactivée peut représenter l'absence de raccourci. Ne supposez pas que la valeur configurée est toujours valide ou disponible : l'enregistrement peut échouer, notamment en cas de conflit.

## 3. Enregistrer le raccourci dans le Shell

L'exemple suivant utilise l'API du gestionnaire de fenêtres de GNOME Shell. Il suppose que le schéma contient la clé `toggle-panel`.

```js
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';

import {Extension} from
    'resource:///org/gnome/shell/extensions/extension.js';

export default class ExampleExtension extends Extension {
    enable() {
        this._settings = this.getSettings();

        const action = Main.wm.addKeybinding(
            'toggle-panel',
            this._settings,
            Meta.KeyBindingFlags.IGNORE_AUTOREPEAT,
            Shell.ActionMode.NORMAL,
            () => this._togglePanel()
        );

        if (action === Meta.KeyBindingAction.NONE)
            console.warn('Impossible d’enregistrer le raccourci toggle-panel');
    }

    _togglePanel() {
        // Exécuter ici l’action propre à l’extension.
    }

    disable() {
        Main.wm.removeKeybinding('toggle-panel');
        this._settings = null;
    }
}
```

Le gestionnaire reçoit le nom de la clé, l'objet GSettings, les indicateurs, les modes d'action autorisés et la fonction appelée. Conservez le même nom lors du retrait.

L'exemple utilise `Shell.ActionMode.NORMAL` pour limiter l'action au fonctionnement normal du bureau. N'ajoutez pas automatiquement les modes Overview, Popup ou LockScreen : chaque mode élargit les situations dans lesquelles le raccourci peut agir.

## 4. Choisir les indicateurs et les modes

Les indicateurs Meta décrivent le comportement du raccourci. `IGNORE_AUTOREPEAT` évite de répéter l'action tant qu'une touche est maintenue. N'utilisez les autres indicateurs que si leur effet est compris et nécessaire.

Les modes d'action Shell définissent les contextes dans lesquels la combinaison est active. Un raccourci de navigation ordinaire n'a généralement pas besoin d'être actif sur l'écran de verrouillage ou pendant l'affichage d'un menu.

Ne confondez pas ces modes avec les permissions : ils ne remplacent ni la validation des entrées ni les contrôles d'accès aux ressources.

## 5. Gérer les conflits et les échecs

L'enregistrement peut retourner `Meta.KeyBindingAction.NONE`. Traitez ce résultat comme un échec et ne présentez pas l'action comme disponible.

Pour diagnostiquer un problème :

1. vérifiez que la clé existe dans le schéma compilé ;
2. vérifiez que sa valeur est une combinaison valide ;
3. essayez une combinaison moins susceptible d'être utilisée par le bureau ;
4. contrôlez les journaux du processus GNOME Shell ;
5. vérifiez que l'extension ne tente pas d'enregistrer deux fois la même clé.

Ne forcez pas la prise de contrôle d'un raccourci système. Expliquez à l'utilisateur comment choisir une autre combinaison.

## 6. Relier les préférences au raccourci

Le processus des préférences utilise GTK 4 et Libadwaita, tandis que le raccourci est enregistré dans le processus Shell. Les deux processus partagent la valeur via GSettings.

Utilisez un contrôle adapté aux raccourcis si la version de GTK cible en fournit un et vérifiez sa disponibilité dans la version réellement supportée. Sinon, conservez une interface simple qui affiche la combinaison et permet de la modifier sans inventer un parseur de clavier.

Ne dupliquez pas la valeur dans un fichier de configuration parallèle. GSettings reste la source de vérité.

## 7. Respecter le cycle de vie

Enregistrez le raccourci pendant `enable()` et retirez-le pendant `disable()`. Ne laissez pas de gestionnaire actif après la désactivation de l'extension.

Si l'extension enregistre plusieurs raccourcis, gardez une liste explicite de leurs noms pour les retirer tous. Pour un seul raccourci, un simple appel de retrait est plus lisible qu'un système générique.

Si la combinaison change pendant l'exécution, utilisez la prise en charge GSettings du gestionnaire et testez le changement en direct. Évitez de multiplier les connexions de signaux si le gestionnaire met déjà à jour l'enregistrement à partir de la clé.

## 8. Tester le comportement

Testez au minimum les cas suivants :

- activation de l'extension et enregistrement du raccourci ;
- déclenchement dans le mode d'action attendu ;
- absence de déclenchement dans les modes non autorisés ;
- modification de la combinaison depuis les préférences ;
- désactivation du raccourci par une valeur vide ou désactivée ;
- conflit avec un raccourci existant ;
- désactivation puis réactivation de l'extension ;
- absence de déclenchement répété lorsque l'indicateur ignore l'autorépétition.

Testez dans une session GNOME Shell 51 réelle. Un test unitaire de la fonction appelée ne valide pas à lui seul l'intégration du gestionnaire de raccourcis.

## 9. Limites de compatibilité

`Main.wm` et les modules internes de GNOME Shell ne constituent pas une API stable entre versions. Vérifiez la signature et le comportement dans les sources de la version cible, puis maintenez une matrice de versions testées.

Mutter documente également `Meta.Display.add_keybinding()` et `remove_keybinding()`. Cette API de bas niveau ne doit pas être mélangée avec l'approche `Main.wm` sans raison : choisissez une seule voie cohérente avec l'architecture de l'extension.

## 10. Checklist

- [ ] Le raccourci répond à une action utile et clairement nommée.
- [ ] La combinaison est déclarée dans un schéma GSettings de type tableau de chaînes.
- [ ] L'enregistrement utilise le gestionnaire du Shell dans le processus de l'extension.
- [ ] Les modes d'action sont limités au strict nécessaire.
- [ ] L'échec d'enregistrement est traité.
- [ ] Les conflits avec les raccourcis système ne sont pas forcés.
- [ ] Les préférences et le Shell partagent la valeur via GSettings.
- [ ] Le raccourci est retiré dans `disable()`.
- [ ] Les changements de valeur et les cycles activation/désactivation sont testés.
- [ ] La compatibilité est vérifiée sur chaque version GNOME annoncée.

## 11. Sources et périmètre

Les API internes de GNOME Shell peuvent évoluer. La documentation Meta décrit le mécanisme de bas niveau et les formats de combinaisons ; les exemples d'extensions GNOME Shell illustrent l'intégration via le gestionnaire de fenêtres.

Sources :

- [Mutter : Meta.Display.add_keybinding](https://mutter.gnome.org/meta/method.Display.add_keybinding.html)
- [Mutter : Meta.Display.remove_keybinding](https://mutter.gnome.org/meta/method.Display.remove_keybinding.html)
- [GJS : documentation des extensions](https://gjs.guide/extensions/)
- [GNOME Shell 51 : guide de portage des extensions](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Exemple d'extension GNOME utilisant Main.wm.addKeybinding](https://extensions.gnome.org/review/75156)
