# GNOME Shell 51 : gestes, contrôleurs d'événements et interactions tactiles

Ce chapitre présente les contrôleurs d'événements et les gestes utilisables dans une extension GNOME Shell 51. Il complète les chapitres sur les raccourcis clavier et les indicateurs en se concentrant sur les interactions souris, clavier, molette et écran tactile.

## 1. Comprendre le modèle d'événements

GNOME Shell utilise Clutter et St pour construire son interface. Les éléments visuels sont des acteurs Clutter ; St fournit des widgets adaptés au Shell, comme les boutons, les libellés et les conteneurs.

Les événements sont distribués dans la scène. Un acteur peut recevoir une action ou un contrôleur qui interprète une séquence d'événements. Cette approche permet de séparer la reconnaissance d'un geste du code métier déclenché par ce geste.

Ne confondez pas ce modèle avec celui de GTK 4 : les contrôleurs GTK sont destinés aux widgets GTK dans le processus des préférences, pas aux acteurs St du processus Shell.

## 2. Préférer les contrôleurs modernes

Pour GNOME Shell 51, le guide de portage recommande les contrôleurs Clutter plutôt que les anciens signaux d'événements directement connectés aux acteurs.

Parmi les contrôleurs utiles :

- `Clutter.ClickGesture` pour reconnaître un clic ;
- `Clutter.LongPressGesture` pour une pression prolongée ;
- `Clutter.KeyController` pour les touches ;
- `Clutter.ScrollController` pour la molette ;
- `Clutter.MotionController` pour suivre le pointeur.

Les actions sont attachées à un acteur avec `add_action()` ou `add_action_full()`, puis retirées avec `remove_action()`. Le contrôleur peut ainsi être activé, désactivé ou placé dans une phase de propagation appropriée.

## 3. Ajouter un geste de clic

Exemple minimal pour un acteur St :

```js
import Clutter from 'gi://Clutter';
import St from 'gi://St';

const button = new St.Button({
    label: 'Activer',
    reactive: true,
});

const clickGesture = new Clutter.ClickGesture();

clickGesture.connect('recognize', () => {
    performAction();
});

button.add_action(clickGesture);
```

La fonction `performAction()` représente l'action métier de l'extension. Dans une extension réelle, conservez une référence au contrôleur afin de pouvoir le retirer pendant le nettoyage.

Un clic ne doit pas être déclenché à la fois par le contrôleur et par le signal `clicked` du bouton pour une seule interaction. Choisissez le mécanisme qui correspond au comportement recherché.

## 4. Gérer les pressions longues

Un geste de pression longue peut servir à afficher un menu contextuel ou à proposer une action secondaire. Il faut éviter de déclencher simultanément l'action principale et l'action secondaire.

```js
const longPress = new Clutter.LongPressGesture();

longPress.connect('recognize', () => {
    showContextMenu();
});

button.add_action(longPress);
```

Vérifiez le comportement avec une souris et un écran tactile. La durée et les conditions de reconnaissance doivent rester cohérentes avec les attentes de l'utilisateur.

## 5. Contrôler le clavier et la molette

Pour un contrôle clavier attaché à un acteur, utilisez `Clutter.KeyController`. Le contrôleur permet de lire la touche reconnue sans dépendre des anciens signaux clavier de l'acteur.

```js
const keyController = new Clutter.KeyController();

keyController.connect('key-press', () => {
    const [, keyval] = keyController.get_key();

    if (keyval === Clutter.KEY_Escape)
        closeTransientUi();

    return Clutter.EVENT_PROPAGATE;
});

button.add_action(keyController);
```

Pour la molette, utilisez `Clutter.ScrollController` et traitez explicitement les directions prises en charge. N'interceptez pas le défilement si l'acteur ne réalise aucune action utile ; laissez l'événement se propager dans les autres cas.

## 6. Gérer la propagation

Un gestionnaire qui a traité un événement peut renvoyer `Clutter.EVENT_STOP`. Lorsqu'il ne souhaite pas le consommer, il renvoie `Clutter.EVENT_PROPAGATE`.

La phase d'attachement compte également : `add_action_full()` permet de choisir une phase de propagation. N'utilisez la capture que si le contrôle doit réellement observer l'événement avant ses descendants.

Évitez les interceptions globales sur `global.stage` pour une interaction locale. Elles peuvent perturber les menus, les raccourcis et les contrôles natifs du Shell.

## 7. Reconnaître le début d'un glisser-déposer

St 51 expose `St.DndStartGesture`, un geste spécialisé pour identifier le début d'une séquence de glisser-déposer. Il hérite de `Clutter.Gesture` et fournit notamment l'événement qui a déclenché le glissement ainsi que la méthode `start_drag()`.

Cette classe ne constitue pas à elle seule une implémentation complète d'une source et d'une cible de dépôt. La logique de transfert, la validation de la cible et la fin de l'opération doivent suivre le mécanisme de glisser-déposer effectivement utilisé par le composant Shell concerné.

N'utilisez pas directement les anciennes classes `Clutter.DragAction` et `Clutter.DropAction` comme si elles représentaient automatiquement le système DnD moderne de GNOME Shell. Vérifiez leur disponibilité et leur pertinence dans la version cible avant de bâtir une fonctionnalité dessus.

## 8. Distinguer Shell et GTK 4

Dans `prefs.js`, les widgets GTK 4 utilisent les API GTK dédiées :

- `Gtk.DragSource` pour émettre une opération de glissement ;
- `Gtk.DropTarget` pour recevoir les données ;
- `Gtk.DropTargetAsync` pour les transferts nécessitant une gestion asynchrone plus complète.

Ces contrôleurs sont attachés à des widgets GTK avec `add_controller()`. Ils ne remplacent pas les gestes Clutter des acteurs St dans le processus Shell.

Définissez des formats de données explicites, limitez les actions acceptées et validez les données reçues avant de les utiliser.

## 9. Nettoyer les contrôleurs

Un contrôleur ajouté à un acteur doit avoir un propriétaire et un cycle de vie clairs. Lorsque l'extension désactive un composant encore vivant, retirez explicitement ses actions avec `remove_action()` et déconnectez les signaux qui ne sont plus nécessaires.

Si l'acteur est détruit avec son parent, ne conservez pas ailleurs une référence qui prolongerait inutilement sa durée de vie. Évitez les gestionnaires globaux lorsque l'interaction peut rester locale à un acteur.

## 10. Accessibilité et tests

Toute action disponible par souris doit disposer d'un chemin d'accès au clavier lorsque cela est pertinent. Un geste tactile ne doit jamais être le seul moyen d'exécuter une fonction essentielle.

Vérifiez les cas suivants :

- clic simple et clic répété ;
- pression longue et annulation ;
- touches prises en charge et touche Échap ;
- défilement dans les deux sens ;
- propagation vers les acteurs parents ;
- interaction avec menus et Quick Settings ;
- souris, pavé tactile et écran tactile ;
- désactivation de l'extension pendant ou après une interaction ;
- absence de contrôleur ou de signal conservé après nettoyage.

Les tests doivent être réalisés dans une session GNOME Shell 51. Un test unitaire de la fonction appelée ne vérifie pas à lui seul la reconnaissance du geste ni sa propagation dans la scène.

## 11. Checklist

- [ ] Les contrôleurs modernes Clutter sont privilégiés aux anciens signaux d'événements.
- [ ] Chaque contrôleur est attaché à l'acteur approprié.
- [ ] La propagation n'est interrompue que lorsqu'un événement est réellement traité.
- [ ] Les événements globaux ne sont pas interceptés sans nécessité.
- [ ] Les gestes tactiles ne sont pas l'unique moyen d'accéder à une action essentielle.
- [ ] Le DnD du Shell est distingué du DnD GTK 4.
- [ ] Les données déposées sont validées.
- [ ] Les contrôleurs et signaux sont nettoyés au bon moment.
- [ ] Les tests couvrent les périphériques et les modes d'interaction annoncés.

## 12. Sources et périmètre

Les API de Clutter et St évoluent avec GNOME Shell. Les pages API versionnées doivent être consultées pour confirmer les signatures exactes.

- [Guide de portage GJS vers GNOME Shell 51 : contrôleurs Clutter](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [St 51 : St.DndStartGesture](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.DndStartGesture.html)
- [St 51 : méthode start_drag](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.DndStartGesture.start_drag.html)
- [Clutter 51 : API des acteurs](https://gnome.pages.gitlab.gnome.org/mutter/clutter/class.Actor.html)
- [GTK 4 : glisser-déposer](https://developer.gnome.org/documentation/tutorials/drag-and-drop.html)
- [GJS : architecture des extensions](https://gjs.guide/extensions/overview/architecture.html)
