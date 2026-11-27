# GNOME Shell 51 : indicateurs, menus et réglages rapides des extensions

Ce chapitre explique comment intégrer une fonctionnalité d'extension dans les zones interactives du Shell : panneau supérieur, menus contextuels et menu système des réglages rapides. Il complète le chapitre 13 consacré au style du panneau, le chapitre 15 consacré au thème des menus et le chapitre 29 consacré au cycle de vie général d'une extension.

Le principe est de choisir le point d'intégration le plus simple. Un bouton de panneau convient à une action ou à un menu dédié ; Quick Settings convient à un état activable, un curseur ou quelques options liées. Ne dupliquez pas dans le panneau une commande déjà accessible dans le menu système sans raison fonctionnelle.

## 1. Choisir le bon composant

- **Indicateur du panneau** : information persistante ou accès rapide à un menu propre à l'extension.
- **Menu contextuel** : commandes ponctuelles liées à un indicateur ou à un objet.
- **Quick Settings** : bascule, réglage, état et point d'entrée vers les préférences dans le menu système.
- **Notification** : information temporaire qui ne nécessite pas un contrôle permanent.
- **Préférences GTK** : configuration détaillée, rarement modifiée et qui ne doit pas encombrer le panneau.

Le panneau est un espace limité. N'y ajoutez pas un indicateur uniquement pour rendre visible une option qui peut rester dans les préférences. Une icône seule doit avoir un nom accessible et une fonction compréhensible.

## 2. Imports et frontière de stabilité

Les modules couramment employés pour ces composants sont des modules JavaScript internes à GNOME Shell :

```javascript
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import * as QuickSettings from 'resource:///org/gnome/shell/ui/quickSettings.js';
import St from 'gi://St';
import GObject from 'gi://GObject';
import Gio from 'gi://Gio';
```

Ces chemins sont ceux de la génération ES modules utilisée par GNOME Shell moderne. La présence d'un module dans `resource:///org/gnome/shell/ui/` ne signifie pas qu'il constitue une API publique stable. Consultez le code de GNOME Shell 51.0 et testez la version cible avant chaque publication.

N'importez pas un module uniquement parce qu'un exemple ancien le fait. Évitez surtout les propriétés privées préfixées par un souligné, les accès aux acteurs internes du menu système et les méthodes non documentées.

## 3. Créer un indicateur de panneau avec un menu

Un bouton `PanelMenu.Button` peut contenir une icône et un menu. L'ajout au panneau se fait par `Main.panel.addToStatusArea()`. Ce point d'intégration dépend du Shell et doit être revalidé lors d'un portage.

```javascript
import {Extension} from
  'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from
  'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from
  'resource:///org/gnome/shell/ui/popupMenu.js';
import St from 'gi://St';

export default class ExampleExtension extends Extension {
  enable() {
    this._button = new PanelMenu.Button(0.0, this.metadata.name);

    const icon = new St.Icon({
      icon_name: 'preferences-system-symbolic',
      style_class: 'system-status-icon',
    });
    this._button.add_child(icon);

    const section = new PopupMenu.PopupMenuSection();
    section.addAction('Actualiser', () => this._refresh());
    section.addAction('Préférences', () => this.openPreferences());
    this._button.menu.addMenuItem(section);

    Main.panel.addToStatusArea(this.uuid, this._button);
  }

  _refresh() {
    // Mettre à jour l'état de l'extension.
  }

  disable() {
    this._button?.destroy();
    this._button = null;
  }
}
```

L'exemple est volontairement minimal : les libellés doivent être traduits dans une extension réelle et les actions doivent traiter les erreurs. Si l'actualisation est asynchrone, annulez-la ou ignorez son résultat lorsque l'extension a été désactivée.

N'ajoutez pas de gestionnaire de clic sur l'icône si le bouton et son menu gèrent déjà l'ouverture. Une seconde gestion de l'événement peut provoquer une double activation ou empêcher le comportement clavier standard.

## 4. Utiliser Quick Settings pour une bascule

Quick Settings est adapté à une fonction qui possède un état activé/désactivé. La classe `QuickSettings.QuickToggle` fournit le contrôle et son état `checked`. Un schéma GSettings permet de synchroniser cet état avec les préférences.

Exemple de composant :

```javascript
const ExampleToggle = GObject.registerClass(
  class ExampleToggle extends QuickSettings.QuickToggle {
    constructor(extension) {
      super({
        title: _('Fonction exemple'),
        subtitle: _('État de la fonction'),
        iconName: 'preferences-system-symbolic',
        toggleMode: true,
      });

      this._settings = extension.getSettings();
      this._settings.bind(
        'feature-enabled',
        this,
        'checked',
        Gio.SettingsBindFlags.DEFAULT
      );
    }
  }
);
```

Le nom `feature-enabled` doit exister dans le schéma livré par l'extension et son type doit correspondre à une valeur booléenne. N'ajoutez pas un état parallèle dans une variable JavaScript si GSettings est déjà la source de vérité.

Pour enregistrer le composant, créez un `QuickSettings.SystemIndicator` et ajoutez-y la bascule :

```javascript
const ExampleIndicator = GObject.registerClass(
  class ExampleIndicator extends QuickSettings.SystemIndicator {
    constructor(extension) {
      super();
      this.quickSettingsItems.push(new ExampleToggle(extension));
    }

    destroy() {
      this.quickSettingsItems.forEach(item => item.destroy());
      super.destroy();
    }
  }
);
```

Puis ajoutez et retirez l'indicateur dans le cycle de vie de l'extension :

```javascript
enable() {
  this._quickSettingsIndicator = new ExampleIndicator(this);
  Main.panel.statusArea.quickSettings.addExternalIndicator(
    this._quickSettingsIndicator
  );
}

disable() {
  this._quickSettingsIndicator?.destroy();
  this._quickSettingsIndicator = null;
}
```

Ce modèle suit le guide Quick Settings de GJS. Vérifiez la signature exacte et le nettoyage dans les sources de la version cible. Le composant doit être détruit une seule fois ; ne détruisez pas séparément un enfant si le parent le détruit déjà.

## 5. Ajouter un sous-menu ou un curseur

Lorsque la fonction possède plusieurs actions proches, `QuickSettings.QuickMenuToggle` fournit un menu intégré. Gardez un nombre réduit d'options et regroupez les actions secondaires dans ce sous-menu plutôt que de multiplier les tuiles.

Pour un réglage continu, `QuickSettings.QuickSlider` est prévu pour les valeurs comme un niveau ou une intensité. La valeur du curseur est normalisée entre 0 et 1 dans l'exemple du guide GJS ; convertissez-la explicitement si le schéma utilise un entier entre 0 et 100.

Points de vigilance :

- donnez un nom accessible au curseur ;
- synchronisez les changements venant de GSettings sans créer de boucle de signaux ;
- bloquez le signal de modification pendant une mise à jour programmatique si nécessaire ;
- ne sauvegardez pas chaque mouvement si cela déclenche des écritures coûteuses ;
- vérifiez les limites, la valeur initiale et le comportement lorsque le service associé est indisponible.

N'ajoutez pas de bouton d'action personnalisé dans la zone supérieure de Quick Settings en manipulant des propriétés privées comme `_system` ou `_indicator`. Le guide GJS montre ce type d'accès comme une possibilité interne, mais il ne faut pas le considérer comme une interface stable. Préférez les éléments documentés ou une entrée dans le menu d'un composant existant.

## 6. Menus : structure, commandes et préférences

Un menu doit présenter les actions par ordre d'importance. Utilisez des sections pour séparer les groupes, un séparateur uniquement lorsqu'il clarifie réellement la structure et des libellés qui décrivent l'action.

Règles pratiques :

- commencez par l'action la plus fréquente ;
- évitez les entrées redondantes avec les préférences ;
- ne placez pas une action destructive à côté d'une action courante sans distinction ;
- affichez les options indisponibles comme telles au lieu de les faire échouer silencieusement ;
- ouvrez les préférences via `openPreferences()` ;
- ne conservez pas de menu ou d'acteur après la désactivation.

Dans GNOME Shell 51, `PopupMenu.open()` et `PopupMenu.close()` prennent un objet d'options. Pour fermer sans animation, utilisez par exemple `menu.close({animate: false})`. Ne réutilisez pas les exemples qui transmettent directement une ancienne valeur d'énumération d'animation.

## 7. Session verrouillée et confidentialité

Un contrôle peut devenir inapproprié lorsque la session est verrouillée ou qu'un mode de session restreint est actif. N'exposez pas dans un menu verrouillé des actions qui révèlent des données privées ou permettent de modifier des paramètres sensibles.

Pour un lien vers les préférences, vérifiez la politique de session avant de l'afficher. Le guide Quick Settings utilise `Main.sessionMode.allowSettings` comme garde pour cette entrée. Cette propriété appartient au contexte interne du Shell : contrôlez son existence dans GNOME 51 et ne supposez pas qu'elle remplace une vérification d'autorisation dans le service réellement appelé.

Les données affichées dans un indicateur doivent être minimales. Évitez les noms de fichiers, messages ou informations personnelles dans un libellé persistant du panneau. Ne considérez jamais le masquage d'un bouton comme une protection d'accès : le code métier doit vérifier lui-même les droits nécessaires.

## 8. Accessibilité et interaction

Un indicateur doit rester utilisable au clavier et compréhensible par un lecteur d'écran. Vérifiez :

- nom accessible explicite pour les icônes sans texte ;
- état activé/désactivé annoncé correctement ;
- ordre de focus cohérent ;
- activation par clavier et souris ;
- taille de cible suffisante ;
- libellés traduits sans troncature ;
- fonctionnement en RTL ;
- distinction entre état actif, indisponible et erreur.

Ne transmettez pas une information uniquement par la couleur ou par une icône ambiguë. Pour une bascule, le texte du titre doit décrire la fonction et l'état doit être porté par le contrôle lui-même.

## 9. CSS des composants d'extension

Donnez à vos acteurs des classes spécifiques. Ne stylisez pas globalement `button`, ` St.Button` ou `label` depuis la feuille de style de l'extension : une règle trop large peut modifier d'autres menus et composants du Shell.

Exemple :

```css
.example-extension-indicator {
  padding: 0 6px;
  border-radius: 6px;
}

.example-extension-item {
  spacing: 6px;
}
```

Le nom de classe doit être ajouté explicitement au widget concerné. Inspectez l'arbre St dans Looking Glass et vérifiez les états hover, focus, active et disabled. Les règles de style ne doivent jamais simuler un état fonctionnel qui n'existe pas.

## 10. Nettoyage et robustesse

Le nettoyage suit les mêmes règles que les autres ressources de l'extension :

- créez l'indicateur et ses éléments dans `enable()` ;
- détruisez le composant racine dans `disable()` ;
- déconnectez les signaux connectés à des objets qui survivent à l'indicateur ;
- annulez les temporisateurs et opérations différées ;
- ne laissez pas un callback modifier un widget détruit ;
- remettez les propriétés d'instance à `null`.

N'appelez pas plusieurs fois `destroy()` sur le même objet et évitez de détruire à la fois un conteneur et ses enfants de manière indépendante. Une seule responsabilité de nettoyage par niveau suffit.

## 11. Vérification sur GNOME Shell 51

Validez chaque composant dans une session de test GNOME Shell 51.0 :

1. activez l'extension depuis un état initial propre ;
2. vérifiez la présence et l'emplacement de l'indicateur ;
3. ouvrez le menu à la souris puis au clavier ;
4. testez chaque action et chaque état ;
5. modifiez le réglage depuis les préférences et vérifiez la synchronisation ;
6. testez les valeurs limites du curseur ;
7. verrouillez puis déverrouillez la session ;
8. désactivez et réactivez l'extension plusieurs fois ;
9. vérifiez les journaux et l'absence de signaux ou timers résiduels ;
10. testez les libellés longs, une autre locale et le sens RTL.

Contrôlez aussi les scénarios d'échec : service D-Bus absent, permission refusée, délai dépassé, configuration invalide et retour asynchrone après désactivation. L'interface doit rester cohérente et offrir une explication exploitable.

## 12. Checklist de revue

- [ ] Le composant choisi correspond à la fréquence et à la nature de l'action.
- [ ] Le panneau n'est pas encombré par des contrôles secondaires.
- [ ] Les API internes utilisées sont identifiées et documentées comme dépendances de version.
- [ ] Les réglages persistants utilisent une source de vérité unique.
- [ ] Les entrées sensibles sont adaptées au mode de session.
- [ ] Les contrôles sont accessibles au clavier et aux lecteurs d'écran.
- [ ] Les classes CSS sont spécifiques à l'extension.
- [ ] Le nettoyage détruit les ressources une seule fois.
- [ ] Activation, désactivation et réactivation ont été testées sur Shell 51.
- [ ] Les erreurs et états indisponibles restent compréhensibles.

## 13. Références

- [Guide GJS : Quick Settings](https://gjs.guide/extensions/topics/quick-settings.html)
- [Guide GJS : menus contextuels](https://gjs.guide/extensions/topics/popup-menus.html)
- [Guide GJS : architecture des extensions](https://gjs.guide/extensions/overview/architecture.html)
- [Guide GJS : changements et ruptures de compatibilité](https://gjs.guide/extensions/overview/updates-and-breakage.html)
- [Portage officiel vers GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Sources GNOME Shell 51.0](https://github.com/GNOME/gnome-shell/tree/51.0)
