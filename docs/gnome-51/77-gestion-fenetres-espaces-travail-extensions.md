# GNOME Shell 51 : gestion des fenêtres et espaces de travail dans les extensions

Ce chapitre décrit comment observer les fenêtres et les espaces de travail depuis une extension GNOME Shell 51. Il s'appuie sur les objets Mutter `Meta.Display`, `Meta.Window`, `Meta.WorkspaceManager` et `Meta.Workspace`. Il ne cherche pas à remplacer le gestionnaire de fenêtres : une extension doit respecter les décisions de Mutter et les actions de l'utilisateur.

## 1. Séparer observation et contrôle

Mutter gère les fenêtres, leur placement, leur état et les espaces de travail. GNOME Shell construit l'interface autour de ces objets. Dans une extension, l'import `Meta` donne accès aux types de Mutter ; l'objet global du Shell expose notamment l'affichage et le gestionnaire d'espaces de travail.

Privilégiez l'observation lorsque l'objectif est d'afficher des informations ou de synchroniser un indicateur. Ne déplacez, ne maximisez et n'activez une fenêtre que si l'utilisateur a explicitement demandé cette action.

Les objets `Meta.Window` représentent les fenêtres indépendamment du protocole client. Ils peuvent correspondre à des clients Wayland ou X11 ; ne supposez pas qu'une propriété spécifique à X11 est toujours disponible.

## 2. Observer la fenêtre active

L'affichage permet d'obtenir la fenêtre ayant le focus :

```js
const display = global.display;

function getFocusedWindowTitle() {
    const window = display.get_focus_window();

    if (!window)
        return null;

    return window.get_title();
}
```

Le titre est une donnée fournie par l'application. Il peut être vide, changer à tout moment ou contenir du texte arbitraire. Ne l'utilisez pas comme identifiant stable et ne l'affichez pas sans l'échapper dans un contexte HTML ou markup.

Pour suivre les changements de focus, connectez le signal `notify::focus-window` de `Meta.Display` et relisez la fenêtre active. Déconnectez le signal pendant `disable()`.

## 3. Suivre la création et la disparition des fenêtres

`Meta.Display` expose des signaux tels que `window-created`, `focus-window` et `window-demands-attention`. Les fenêtres exposent notamment `unmanaged`, `workspace-changed`, `position-changed` et `size-changed`.

Un suivi minimal peut conserver les identifiants de signaux :

```js
enable() {
    this._display = global.display;

    this._windowCreatedId = this._display.connect(
        'window-created',
        (_display, window) => this._trackWindow(window)
    );
}

disable() {
    if (this._windowCreatedId) {
        this._display.disconnect(this._windowCreatedId);
        this._windowCreatedId = 0;
    }

    this._display = null;
}
```

Dans une extension complète, `_trackWindow()` doit aussi connecter le signal `unmanaged` de la fenêtre et retirer ses propres connexions lorsqu'elle disparaît. Ne gardez pas une référence forte à chaque fenêtre sans stratégie de nettoyage.

Une extension activée après l'ouverture de plusieurs fenêtres doit également traiter l'état initial. Le signal `window-created` ne rejoue pas les créations antérieures : énumérez les fenêtres déjà présentes avec l'API appropriée si le besoin le justifie.

## 4. Lire l'état d'une fenêtre

`Meta.Window` expose les informations utiles à l'observation :

- titre et type de fenêtre ;
- état maximisé, minimisé ou plein écran ;
- moniteur associé ;
- espace de travail courant ;
- fenêtre parente pour les dialogues transitoires ;
- état de visibilité et demandes d'attention.

Vérifiez les valeurs avant de les utiliser. Une fenêtre peut être détruite pendant une opération différée ; une référence JavaScript ne garantit pas que son objet natif soit encore géré par Mutter.

N'utilisez pas le titre ou la classe WM comme clé persistante. Pour un suivi temporaire, préférez une structure indexée par objet et supprimez l'entrée au signal `unmanaged`.

## 5. Énumérer les fenêtres

Pour obtenir les fenêtres d'un espace de travail, utilisez `Meta.Workspace.list_windows()`. Cette méthode inclut les fenêtres épinglées sur tous les espaces et exclut les fenêtres override-redirect.

Pour une liste ordonnée comme celle utilisée par Alt-Tab, `Meta.Display.get_tab_list()` fournit les fenêtres dans l'ordre de récence. Ce résultat n'est pas équivalent à une liste brute de toutes les fenêtres : il suit les règles de sélection du changement de fenêtre.

Choisissez la méthode selon le besoin. N'utilisez pas une liste Alt-Tab pour construire un inventaire exhaustif et ne triez pas arbitrairement les fenêtres si l'ordre de Mutter est important.

## 6. Observer les espaces de travail

Le gestionnaire d'espaces de travail est accessible depuis le contexte du Shell. Il permet d'obtenir l'espace actif et le nombre d'espaces disponibles. Chaque objet `Meta.Workspace` fournit son index, ses voisins, ses fenêtres et des signaux de changement.

```js
const workspaceManager = global.workspace_manager;

function getActiveWorkspaceIndex() {
    const workspace = workspaceManager.get_active_workspace();

    return workspace.index();
}
```

Les espaces de travail peuvent être dynamiques. Ne mémorisez pas durablement leur index : il peut changer lorsqu'un espace est ajouté ou supprimé. Conservez l'objet pendant une opération courte et relisez l'index au moment de l'affichage.

Pour suivre les changements, connectez les signaux du gestionnaire adaptés à la version cible, puis déconnectez-les au nettoyage. Évitez les boucles de polling périodiques lorsque les signaux suffisent.

## 7. Déplacer ou activer une fenêtre

Mutter expose des méthodes pour activer une fenêtre, changer son espace de travail, la maximiser ou la minimiser. Ces opérations modifient l'état du bureau et doivent être déclenchées par une action explicite.

Avant de déplacer une fenêtre, vérifiez qu'elle est encore gérée et que l'opération est pertinente. Pour l'activation, utilisez un horodatage d'événement utilisateur valide lorsque l'API le demande ; n'inventez pas un timestamp arbitraire.

Ne forcez pas le focus depuis une tâche asynchrone sans interaction utilisateur. Wayland et les règles de prévention du vol de focus imposent des limites qui ne doivent pas être contournées.

## 8. Fenêtres transitoires et types particuliers

Une boîte de dialogue peut être liée à une fenêtre parente. Consultez `get_transient_for()` avant de traiter toutes les fenêtres comme des fenêtres principales indépendantes.

Les fenêtres de type dock, desktop, utility, notification ou dialog n'ont pas nécessairement le même comportement qu'une fenêtre normale. Filtrez les types uniquement lorsque la fonction de l'extension l'exige et évitez d'ignorer silencieusement les fenêtres inconnues.

Ne tuez jamais un processus ou une fenêtre en réponse à un simple changement de focus. Une fermeture doit résulter d'une action explicite et passer par le mécanisme de fermeture normal.

## 9. Multi-écrans et géométrie

Une fenêtre est associée à un moniteur, mais les indices de moniteur ne sont pas des identifiants permanents. La configuration peut changer lorsqu'un écran est branché, retiré ou réordonné.

Pour positionner une interface, préférez les méthodes de géométrie et les zones de travail fournies par Mutter. Tenez compte de l'échelle, des marges réservées aux panneaux et des changements de moniteur.

N'imposez pas des coordonnées absolues basées sur une configuration unique. Une extension qui affiche une fenêtre ou un indicateur doit se réadapter aux changements de géométrie.

## 10. Nettoyage et robustesse

Chaque connexion de signal doit avoir un propriétaire clair. Déconnectez les signaux de `Meta.Display`, du gestionnaire d'espaces et des fenêtres suivies lorsque l'extension est désactivée.

Lorsqu'une fenêtre émet `unmanaged`, supprimez les connexions et les données associées. Lorsqu'une extension est désactivée, videz les collections et annulez les tâches asynchrones qui pourraient encore utiliser des fenêtres.

Évitez de modifier les prototypes ou de remplacer des méthodes internes de Mutter ou Shell pour observer les fenêtres. Les signaux publics et les méthodes documentées sont plus simples à maintenir.

## 11. Tests

Testez dans une session GNOME Shell 51 avec Wayland et, si la distribution le propose, X11 :

- ouverture et fermeture de fenêtres ;
- changement de focus ;
- fenêtre sans titre et titre modifié ;
- dialogue transitoire et fenêtre normale ;
- déplacement entre espaces de travail ;
- espaces dynamiques ajoutés ou supprimés ;
- fenêtre épinglée sur tous les espaces ;
- changement de moniteur et de résolution ;
- désactivation de l'extension alors que des fenêtres sont suivies ;
- absence de signaux ou de références résiduels après désactivation.

Les tests doivent vérifier les changements d'état réels, pas uniquement les fonctions de rappel. Reproduisez également les scénarios avec plusieurs fenêtres d'une même application.

## 12. Checklist

- [ ] Les API Mutter sont utilisées pour observer les fenêtres et espaces de travail.
- [ ] L'observation est séparée des actions qui modifient le bureau.
- [ ] Les titres sont considérés comme des données non fiables et non stables.
- [ ] Les fenêtres déjà ouvertes sont prises en compte à l'activation si nécessaire.
- [ ] Les fenêtres détruites sont retirées des structures de suivi.
- [ ] Les indices d'espaces et de moniteurs ne sont pas persistés comme identifiants.
- [ ] Les fenêtres transitoires et types particuliers sont traités explicitement.
- [ ] Les opérations de focus respectent les interactions utilisateur et Wayland.
- [ ] Toutes les connexions sont nettoyées dans le cycle de vie de l'extension.
- [ ] Les tests couvrent plusieurs espaces, fenêtres et moniteurs.

## 13. Sources et périmètre

Les API Mutter sont versionnées et doivent être vérifiées sur la documentation de la version cible. Les modules JavaScript internes de GNOME Shell ne constituent pas une API stable.

- [GJS : architecture des extensions](https://gjs.guide/extensions/overview/architecture.html)
- [Mutter 51 : Meta.Window](https://mutter.gnome.org/meta/class.Window.html)
- [Mutter 51 : Meta.Display](https://mutter.gnome.org/meta/class.Display.html)
- [Mutter 51 : Meta.Display.get_tab_list](https://mutter.gnome.org/meta/method.Display.get_tab_list.html)
- [Mutter 51 : Meta.Workspace](https://mutter.gnome.org/meta/class.Workspace.html)
- [Mutter 51 : Meta.Workspace.list_windows](https://mutter.gnome.org/meta/method.Workspace.list_windows.html)

Ce chapitre couvre l'observation et les opérations courantes d'une extension. Il ne décrit pas l'écriture d'un gestionnaire de fenêtres ou d'un compositeur personnalisé.
