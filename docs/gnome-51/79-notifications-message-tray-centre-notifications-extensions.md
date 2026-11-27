# GNOME Shell 51 : notifications et intégration au centre de notifications

Ce chapitre présente les choix disponibles pour signaler un événement depuis une extension GNOME Shell 51. Il distingue les notifications simples, les notifications gérées par le Shell et celles émises par une application. Les API `MessageTray` appartiennent à l'implémentation interne de GNOME Shell : elles doivent être vérifiées sur la version ciblée et ne constituent pas une API stable comparable à GIO.

## 1. Choisir le bon mécanisme

Avant d'afficher une notification, identifiez le besoin :

- Pour un message ponctuel depuis une extension, utilisez `Main.notify()`.
- Pour signaler une erreur, utilisez `Main.notifyError()`, qui journalise également l'erreur.
- Pour une application indépendante du Shell, utilisez `Gio.Notification` via son `Gio.Application`, ou l'API de portail adaptée à son contexte.
- Pour gérer une source, des actions et une politique de notification propres à une extension, `MessageTray` fournit les objets internes du Shell.

Ne créez pas une notification système pour remplacer un retour d'interface local. Une opération en cours ou une information immédiatement visible peut être mieux présentée dans le composant qui l'a déclenchée.

## 2. Afficher une notification simple

Le helper du Shell est le choix le plus court pour un message ponctuel :

```js
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

Main.notify(
    _('Theme updated'),
    _('The selected theme is now active.')
);
```

Pour une erreur, préférez `Main.notifyError()` afin que le problème soit également visible dans les journaux :

```js
try {
    await updateTheme();
} catch (error) {
    Main.notifyError(_('Theme update failed'), error.message);
}
```

Présentez un texte utile et concis. Ne transmettez pas de trace complète, de chemin privé ou de donnée sensible dans le corps visible de la notification.

## 3. Comprendre les objets MessageTray

Pour une notification personnalisée, les modules internes sont généralement importés ainsi :

```js
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as MessageTray from 'resource:///org/gnome/shell/ui/messageTray.js';
```

Les trois objets principaux ont des responsabilités distinctes :

- `MessageTray.Source` représente l'origine des notifications.
- `MessageTray.Notification` représente un événement affichable.
- `MessageTray.NotificationPolicy` définit les règles de présentation d'une source.

Le centre de notifications et les bannières sont gérés par GNOME Shell. Une extension ne doit pas créer sa propre copie de cette interface ni modifier directement les acteurs internes du centre de notifications.

## 4. Utiliser une source dédiée

Une source dédiée permet de regrouper les notifications d'une même extension et de leur associer un nom et une icône cohérents. La source doit être ajoutée au `Main.messageTray` et sa destruction doit être suivie.

```js
import Gio from 'gi://Gio';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as MessageTray from 'resource:///org/gnome/shell/ui/messageTray.js';

let notificationSource = null;

function getNotificationSource() {
    if (notificationSource)
        return notificationSource;

    notificationSource = new MessageTray.Source({
        title: _('Theme Manager'),
        icon: new Gio.ThemedIcon({name: 'preferences-desktop-theme'}),
    });

    notificationSource.connect('destroy', () => {
        notificationSource = null;
    });

    Main.messageTray.add(notificationSource);
    return notificationSource;
}
```

La source peut être détruite par le Shell. Ne conservez donc pas une référence supposée valide indéfiniment : recréez-la à la demande lorsque le signal `destroy` a été émis.

## 5. Créer et publier une notification

Une notification personnalisée précise sa source, son titre et éventuellement son corps, son icône et son niveau d'urgence.

```js
function notifyThemeChanged() {
    const source = getNotificationSource();
    const notification = new MessageTray.Notification({
        source,
        title: _('Theme updated'),
        body: _('Your theme changes have been applied.'),
        urgency: MessageTray.Urgency.NORMAL,
    });

    source.addNotification(notification);
}
```

La notification est publiée par la source. Ne manipulez pas directement les listes internes du centre de notifications.

Les niveaux d'urgence disponibles sont `LOW`, `NORMAL`, `HIGH` et `CRITICAL`. Ils influencent la présentation, mais ne doivent pas servir à contourner les préférences de l'utilisateur. Réservez le niveau critique aux événements réellement urgents qui nécessitent une prise en compte immédiate.

## 6. Actions et activation

Une notification peut réagir à son activation et proposer des boutons d'action. Les callbacks d'action ne reçoivent pas d'argument :

```js
notification.connect('activated', () => {
    openThemePreferences();
});

notification.addAction(_('Open preferences'), () => {
    openThemePreferences();
});
```

Limitez les actions à une opération claire et sûre. Si une action modifie des fichiers ou des paramètres, vérifiez à nouveau les conditions nécessaires au moment du clic : l'état peut avoir changé depuis l'émission de la notification.

Lorsque le contenu d'une notification est remplacé ou devient obsolète, retirez les actions qui ne sont plus valides avec `clearActions()`.

## 7. Suivre la fin de vie

Les notifications peuvent être détruites après expiration, fermeture par l'utilisateur, fermeture de leur source ou remplacement par une notification plus récente.

```js
notification.connect('destroy', (_notification, reason) => {
    if (reason === MessageTray.NotificationDestroyedReason.DISMISSED)
        console.debug('Notification dismissed by user');
});
```

Ne confondez pas expiration et acquittement explicite. Le signal `destroy` est utile pour libérer un état associé à la notification, mais ne doit pas déclencher une opération métier irréversible.

La source peut également être détruite. Déconnectez les signaux appartenant à l'extension et remettez les références à `null` pendant son désengagement.

## 8. Respecter les politiques de notification

`MessageTray.NotificationGenericPolicy` suit les réglages de notification du bureau. Une politique personnalisée peut définir notamment :

- l'activation des notifications ;
- l'autorisation du son ;
- l'affichage des bannières ;
- l'expansion automatique ;
- l'affichage sur l'écran verrouillé ;
- la visibilité du contenu sur l'écran verrouillé.

Ne forcez pas l'affichage d'un contenu privé sur l'écran verrouillé. Pour une extension ordinaire, conservez autant que possible la politique générique et les choix de l'utilisateur.

Une politique personnalisée basée sur `MessageTray.NotificationPolicy` doit implémenter les propriétés attendues par la version du Shell ciblée. Cette classe et son contrat étant internes, vérifiez les définitions de GNOME Shell 51 avant de les surcharger.

## 9. Distinguer extension et application

Une extension s'exécute dans le processus GNOME Shell et peut appeler les helpers du Shell. Une application indépendante ne doit pas importer `resource:///org/gnome/shell/ui/...` : elle utilise les API de plateforme prévues pour les applications, notamment `Gio.Notification` et, selon son environnement, les portails XDG.

Ces mécanismes ne sont pas strictement interchangeables. Le backend et certaines capacités peuvent varier selon le chemin utilisé. Ne supposez pas qu'une notification émise par une application et une notification créée directement avec `MessageTray` auront exactement le même comportement de persistance ou de présentation.

## 10. Confidentialité et accessibilité

Une notification peut apparaître au-dessus d'une fenêtre, dans le centre de notifications ou sur l'écran verrouillé. Appliquez les règles suivantes :

- ne placez pas de jeton, mot de passe, contenu privé ou donnée personnelle dans le titre ou le corps ;
- gardez les messages courts et compréhensibles hors de leur contexte initial ;
- ne communiquez pas une information uniquement par une icône ou une couleur ;
- fournissez des libellés explicites aux actions ;
- ne multipliez pas les notifications pour une succession d'états transitoires ;
- respectez les préférences de notification et de confidentialité du bureau.

Pour une opération longue, une seule notification de fin ou d'échec est souvent préférable à une notification par étape.

## 11. Tests et diagnostic

Testez les scénarios suivants sur GNOME Shell 51 :

- notification simple et notification d'erreur ;
- source créée une seule fois puis réutilisée ;
- destruction de la source et recréation ;
- activation de la notification et activation de chaque action ;
- expiration, fermeture par l'utilisateur et remplacement ;
- mode Ne pas déranger et bannières désactivées ;
- session verrouillée et confidentialité du contenu ;
- désactivation de l'extension avec une notification encore visible ;
- erreurs dans les callbacks et opérations asynchrones.

Utilisez les journaux de la session pour diagnostiquer les exceptions. Ne supposez pas qu'une notification est affichée simplement parce que l'appel n'a pas levé d'exception : les préférences, la politique et l'état de la session peuvent en modifier la présentation.

## 12. Checklist

- [ ] Le besoin justifie une notification système.
- [ ] `Main.notify()` est privilégié pour un message ponctuel.
- [ ] Les erreurs utilisent `Main.notifyError()` lorsque cela convient.
- [ ] Une source dédiée est réutilisée et sa destruction est suivie.
- [ ] Chaque notification est publiée via sa source.
- [ ] Les niveaux d'urgence restent proportionnés.
- [ ] Les actions vérifient l'état courant avant de modifier le système.
- [ ] Les signaux et références sont nettoyés au bon moment.
- [ ] Les préférences et la confidentialité de l'utilisateur sont respectées.
- [ ] Les API internes sont vérifiées sur GNOME Shell 51.

## 13. Sources et stabilité des API

Les helpers `Main.notify()` et `Main.notifyError()`, ainsi que les classes `MessageTray`, sont des éléments de l'implémentation JavaScript de GNOME Shell. Ils sont utiles aux extensions, mais ne constituent pas une API publique stable garantie entre versions. Vérifiez les signatures, les propriétés et le comportement dans les sources de la version cible.

- [Guide GJS : notifications dans les extensions](https://gjs.guide/extensions/topics/notifications.html)
- [GNOME Shell : évolution de l'architecture des notifications](https://blogs.gnome.org/shell-dev/2024/04/23/notifications-in-46-and-beyond/)
- [Guide de portage GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)

Ce chapitre couvre l'émission et le cycle de vie des notifications par une extension. Il ne décrit pas l'implémentation interne complète du centre de notifications ni le protocole D-Bus des applications.
