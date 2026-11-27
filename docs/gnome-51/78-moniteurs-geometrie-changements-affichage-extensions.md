# GNOME Shell 51 : moniteurs, géométrie et changements d'affichage

Ce chapitre explique comment une extension GNOME Shell 51 peut connaître les écrans disponibles, lire leur géométrie et adapter son interface aux changements de configuration. Il se concentre sur l'observation. La configuration des écrans reste sous le contrôle de Mutter et des outils système.

## 1. Distinguer moniteur physique et moniteur logique

Mutter distingue les moniteurs physiques des moniteurs logiques. Un moniteur logique représente une surface d'affichage telle que le Shell la traite ; plusieurs moniteurs physiques peuvent être regroupés, par exemple en mode miroir.

Les indices retournés par les API d'affichage sont temporaires. Ils peuvent changer après le branchement ou le retrait d'un écran et ne doivent pas être enregistrés comme identifiants persistants.

Une extension doit donc relire la configuration après chaque changement et recalculer ses propres positions. N'associez pas durablement une préférence utilisateur à un simple indice de moniteur.

## 2. Interroger les moniteurs depuis Meta.Display

Dans GNOME Shell, `global.display` expose les méthodes de consultation de l'affichage :

```js
function getMonitorSummary() {
    const display = global.display;
    const count = display.get_n_monitors();
    const monitors = [];

    for (let index = 0; index < count; index++) {
        const geometry = display.get_monitor_geometry(index);

        monitors.push({
            index,
            x: geometry.x,
            y: geometry.y,
            width: geometry.width,
            height: geometry.height,
            scale: display.get_monitor_scale(index),
        });
    }

    return monitors;
}
```

La géométrie est exprimée dans le système de coordonnées utilisé par Mutter. Le facteur d'échelle doit être pris en compte lorsqu'une extension compare des dimensions logiques à des dimensions physiques ou construit ses propres rendus.

Ne supposez pas que le premier écran est l'écran principal. Utilisez `get_primary_monitor()` pour obtenir l'indice principal et vérifiez que le résultat correspond à un moniteur actuellement disponible.

## 3. Identifier le moniteur courant

`Meta.Display.get_current_monitor()` retourne le moniteur associé à la position courante du pointeur. Cette information convient à une action explicitement déclenchée près du pointeur, mais pas nécessairement au placement d'une fenêtre.

Pour une fenêtre, utilisez sa géométrie et `get_monitor_index_for_rect()` lorsque vous devez déterminer le moniteur qui correspond à son rectangle. Une fenêtre peut chevaucher plusieurs écrans : le résultat représente la sélection de Mutter, pas une preuve que toute la fenêtre est visible sur cet écran.

Les indices doivent être revérifiés avant toute opération différée. Une configuration peut changer entre le calcul d'une position et son application.

## 4. Lire la zone de travail

La zone de travail est la portion disponible après prise en compte des réservations du Shell et des fenêtres dockées. Elle peut être plus petite que la géométrie complète du moniteur.

Le workspace actif permet de lire la zone de travail d'un moniteur :

```js
function getWorkArea(monitorIndex) {
    const workspace = global.workspace_manager.get_active_workspace();

    return workspace.get_work_area_for_monitor(monitorIndex);
}
```

Utilisez la zone de travail pour placer un panneau auxiliaire ou une fenêtre d'extension sans recouvrir les zones réservées. Ne confondez pas cette zone avec la géométrie physique de l'écran.

La zone de travail peut changer lorsqu'un panneau, un dock ou une fenêtre réservant de l'espace apparaît ou disparaît. Le signal `workareas-changed` de `Meta.Display` permet de recalculer les positions qui en dépendent.

## 5. Détecter les changements de configuration

Le gestionnaire de moniteurs de Mutter émet notamment le signal `monitors-changed`. Il indique qu'il faut relire les moniteurs et recalculer les éléments dépendant de leur disposition.

Le gestionnaire est accessible via le backend Mutter dans les environnements Shell qui exposent cet objet. Comme il s'agit d'une frontière plus proche de Mutter que de l'interface d'extension de haut niveau, vérifiez l'accès et les signaux sur la version 51 ciblée avant de vous y appuyer.

Le signal `workareas-changed` de `Meta.Display` couvre un autre cas : la géométrie disponible pour les fenêtres change, même si les écrans physiques n'ont pas changé.

```js
enable() {
    this._display = global.display;

    this._workareasChangedId = this._display.connect(
        'workareas-changed',
        () => this._updatePlacement()
    );
}

disable() {
    if (this._workareasChangedId) {
        this._display.disconnect(this._workareasChangedId);
        this._workareasChangedId = 0;
    }

    this._display = null;
}
```

Si l'extension écoute aussi `monitors-changed`, conservez l'identifiant de connexion et déconnectez-le dans `disable()`. Après le signal, reconstruisez le résumé des écrans à partir des API courantes plutôt que de réutiliser les anciens rectangles.

## 6. Réagir aux déplacements de fenêtres

`Meta.Display` expose les signaux `window-entered-monitor` et `window-left-monitor`. Ils permettent de suivre le passage d'une fenêtre d'un moniteur à un autre.

Une extension qui suit une fenêtre doit également gérer sa destruction et le changement de focus. Les signaux de déplacement ne remplacent pas le recalcul global après un changement de configuration des écrans.

Ne déduisez pas la disposition complète des moniteurs à partir des seuls événements d'une fenêtre. Une extension peut être activée alors que les fenêtres sont déjà ouvertes et ne recevra pas rétroactivement leurs événements précédents.

## 7. Échelle, rotation et coordonnées

Les écrans peuvent utiliser des facteurs d'échelle différents et des transformations différentes. Évitez les calculs qui supposent que toutes les coordonnées correspondent à des pixels physiques ou que tous les moniteurs ont la même échelle.

Pour positionner un élément Shell, partez des coordonnées et rectangles retournés par Mutter et respectez le système de coordonnées de l'acteur concerné. N'appliquez pas une multiplication par le facteur d'échelle sans vérifier l'unité de départ : cela peut produire un décalage ou une taille erronée.

Les changements d'orientation, de résolution ou d'échelle doivent déclencher un nouveau calcul. Ne conservez pas les dimensions comme constantes globales.

## 8. Brancher et retirer un écran

Un écran externe peut apparaître ou disparaître pendant la session. Le moniteur principal peut changer, les indices peuvent être réattribués et la zone de travail peut être recalculée.

Lorsqu'un écran disparaît :

- retirez les références aux acteurs ou rectangles propres à cet écran ;
- déplacez les éléments d'interface vers un moniteur encore disponible ;
- vérifiez les indices avant d'utiliser une géométrie mise en cache ;
- évitez de laisser une fenêtre d'extension hors de toute zone visible.

Lorsqu'un écran apparaît, relisez la liste entière et reconstruisez l'état dérivé. Ne supposez pas que le nouvel écran est ajouté à la fin de la liste.

## 9. Ne pas reconfigurer les écrans depuis une extension

Mutter fournit le service D-Bus `org.gnome.Mutter.DisplayConfig` utilisé notamment par GNOME Settings. Ce service gère les modes, l'échelle, les positions et les configurations de moniteurs.

Une extension ordinaire n'a pas besoin de modifier directement cette configuration pour adapter son interface. Évitez d'appeler le service DisplayConfig ou de modifier `monitors.xml` pour contourner les réglages système. Cela peut perturber la session ou appliquer une configuration non validée.

Si le produit doit réellement proposer un outil de configuration d'écrans, traitez-le comme une application système distincte, avec validation, confirmation utilisateur et mécanisme de retour arrière. Ce n'est pas une fonction à ajouter implicitement à une extension de thème.

## 10. Tests multi-écrans

Validez les scénarios dans une session GNOME Shell 51 :

- un seul écran ;
- deux écrans étendus avec des résolutions différentes ;
- écrans avec facteurs d'échelle différents ;
- écran principal différent du moniteur d'indice zéro ;
- mode miroir ;
- branchement et retrait à chaud ;
- changement de résolution ou d'orientation ;
- changement de zone de travail après apparition ou disparition d'un dock ;
- fenêtre traversant deux écrans ;
- désactivation de l'extension pendant que la configuration change.

Vérifiez que les signaux sont déconnectés, que les positions sont recalculées et qu'aucune référence à un ancien indice n'est utilisée.

## 11. Checklist

- [ ] Les moniteurs logiques et physiques ne sont pas confondus.
- [ ] Les indices sont traités comme temporaires.
- [ ] Le moniteur principal est obtenu via l'API dédiée.
- [ ] Géométrie, échelle et zone de travail sont distinguées.
- [ ] Les changements de moniteurs et de zones de travail sont suivis.
- [ ] Les rectangles mis en cache sont invalidés après reconfiguration.
- [ ] Les fenêtres qui changent de moniteur sont traitées si nécessaire.
- [ ] Les écrans retirés ne laissent aucune référence obsolète.
- [ ] L'extension ne modifie pas directement la configuration DisplayConfig.
- [ ] Les tests couvrent plusieurs écrans, échelles et configurations.

## 12. Sources et périmètre

Les API ci-dessous correspondent à Mutter 51. Les objets internes utilisés par le Shell peuvent évoluer ; vérifiez toujours les signatures et les signaux de la version cible.

- [Mutter 51 : Meta.Display](https://mutter.gnome.org/meta/class.Display.html)
- [Mutter 51 : géométrie d'un moniteur](https://mutter.gnome.org/meta/method.Display.get_monitor_geometry.html)
- [Mutter 51 : Meta.MonitorManager](https://mutter.gnome.org/meta/class.MonitorManager.html)
- [Mutter 51 : Meta.LogicalMonitor](https://gnome.pages.gitlab.gnome.org/mutter/meta/class.LogicalMonitor.html)
- [Mutter 51 : signal workareas-changed](https://mutter.gnome.org/meta/signal.Display.workareas-changed.html)
- [Mutter 51 : zone de travail par moniteur](https://mutter.gnome.org/meta/method.Workspace.get_work_area_for_monitor.html)

Ce chapitre décrit la lecture et le suivi de l'affichage. Il ne remplace ni GNOME Settings ni le service de configuration de Mutter.
