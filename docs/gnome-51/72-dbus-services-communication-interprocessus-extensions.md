# GNOME Shell 51 : D-Bus, services et communication interprocessus

D-Bus permet à une extension, à une application et à un service de communiquer sans partager leur mémoire. Ce chapitre détaille les usages côté extension GNOME Shell 51 : choisir le bon bus, appeler un service, recevoir ses signaux, gérer son indisponibilité et décider quand exposer une interface.

Le chapitre 65 présente les risques de sécurité liés aux communications D-Bus. Ici, l'objectif est de concevoir une intégration fiable et maintenable. Une extension ne doit pas devenir un service système complexe si un appel à une API existante ou un réglage GSettings suffit.

## 1. Choisir le mécanisme de communication

Avant d'utiliser D-Bus, vérifiez si un mécanisme plus simple répond déjà au besoin :

- **GSettings** : partager une configuration persistante entre l'extension et son processus de préférences.
- **Gio.File** : lire ou écrire un fichier de données sans créer de protocole.
- **D-Bus de session** : communiquer avec une application ou un service de la session utilisateur.
- **D-Bus système** : consulter un service système, lorsque les permissions et l'interface le permettent.
- **Processus externe** : dernier recours, lorsque le service ne fournit aucune interface adaptée.

Ne créez pas un service D-Bus pour transmettre une simple préférence. GSettings est conçu pour ce cas et évite de maintenir un protocole supplémentaire.

## 2. Bus de session et bus système

Une session GNOME dispose généralement de deux bus distincts :

- le bus de session regroupe les applications et services associés à l'utilisateur connecté ;
- le bus système regroupe les services qui représentent des fonctions ou ressources de la machine.

Dans GJS, les connexions usuelles sont accessibles ainsi :

```javascript
import Gio from 'gi://Gio';

const sessionBus = Gio.DBus.session;
const systemBus = Gio.DBus.system;
```

Une extension interagit le plus souvent avec le bus de session. Le bus système ne doit pas être choisi simplement parce qu'un service y est visible : certains appels sont protégés par des règles de permissions ou PolicyKit.

Ne fermez pas les connexions partagées `Gio.DBus.session` et `Gio.DBus.system`. Elles appartiennent à GIO et sont réutilisées par le processus.

## 3. Comprendre les éléments d'une interface

Une adresse D-Bus identifie plusieurs éléments indépendants :

- **nom de service** : nom bien connu détenu par le processus serveur ;
- **chemin d'objet** : emplacement de l'objet exporté ;
- **nom d'interface** : contrat décrivant méthodes, propriétés et signaux ;
- **signature** : types des paramètres et des valeurs échangées.

Exemple de convention :

```text
Nom de service : org.example.SessionService
Chemin         : /org/example/SessionService
Interface      : org.example.SessionService
Méthode        : Refresh
Signal         : StateChanged
```

Les méthodes et signaux utilisent des types D-Bus, pas des objets JavaScript arbitraires. Les valeurs sont transportées dans des variantes GLib. Définissez le contrat avant d'écrire le client et le serveur.

## 4. Appeler une méthode de manière asynchrone

Un appel D-Bus peut attendre un service, une permission ou une opération matérielle. Ne bloquez pas le thread principal de GNOME Shell avec un appel synchrone.

Exemple d'appel à une méthode sans paramètre :

```javascript
import Gio from 'gi://Gio';

function refreshService(cancellable, onComplete) {
  Gio.DBus.session.call(
    'org.example.SessionService',
    '/org/example/SessionService',
    'org.example.SessionService',
    'Refresh',
    null,
    null,
    Gio.DBusCallFlags.NONE,
    5000,
    cancellable,
    (connection, result) => {
      try {
        connection.call_finish(result);
        onComplete(null);
      } catch (error) {
        onComplete(error);
      }
    }
  );
}
```

La valeur `null` signifie ici que la méthode ne reçoit aucun argument et ne déclare pas de type de retour attendu. Si le contrat prévoit des arguments ou un résultat, utilisez des `GLib.Variant` correspondant exactement aux signatures XML.

Le délai doit être adapté à l'opération. Un délai trop long peut laisser l'interface dans un état d'attente ; un délai trop court provoque des échecs sur des services légitimement lents. Affichez un état de chargement uniquement si l'utilisateur bénéficie réellement de cette information.

## 5. Transmettre et récupérer des variantes

Les types D-Bus sont stricts. Pour transmettre une chaîne, un booléen ou un entier, créez une variante dont la signature correspond au contrat.

```javascript
import GLib from 'gi://GLib';

const parameters = new GLib.Variant('(s)', ['profile-default']);
```

Pour une méthode déclarée avec un argument chaîne, la signature du tuple est `(s)`. Pour un entier non signé, le type est `u` ; pour un booléen, `b`. Une méthode avec plusieurs arguments utilise un tuple dont les types et l'ordre doivent correspondre à l'interface.

Ne convertissez pas arbitrairement une valeur utilisateur en variante. Vérifiez le type, les limites et les valeurs permises avant l'appel. Pour les résultats, contrôlez la signature et extrayez les champs attendus au lieu de supposer que le service renvoie toujours des données valides.

## 6. Surveiller la disponibilité d'un service

Un service peut démarrer après l'extension, redémarrer ou disparaître pendant la session. L'extension doit distinguer l'absence temporaire du service d'une erreur permanente.

`Gio.bus_watch_name()` permet de suivre l'apparition et la disparition d'un nom bien connu :

```javascript
this._watchId = Gio.bus_watch_name(
  Gio.BusType.SESSION,
  'org.example.SessionService',
  Gio.BusNameWatcherFlags.NONE,
  (connection, name, owner) => {
    this._serviceAvailable = true;
    this._updateInterface();
  },
  (connection, name) => {
    this._serviceAvailable = false;
    this._updateInterface();
  }
);
```

À la désactivation, retirez la surveillance :

```javascript
if (this._watchId) {
  Gio.bus_unwatch_name(this._watchId);
  this._watchId = 0;
}
```

Ne lancez pas une boucle de tentatives rapides lorsque le service est absent. Le mécanisme de surveillance fournit déjà les événements de disponibilité nécessaires. Une action utilisateur peut également proposer une nouvelle tentative explicite.

## 7. Recevoir les signaux du service

Les signaux D-Bus notifient le client lorsqu'un état change. Utilisez `Gio.DBusConnection.signal_subscribe()` pour écouter un signal ciblé.

```javascript
this._signalId = Gio.DBus.session.signal_subscribe(
  'org.example.SessionService',
  'org.example.SessionService',
  'StateChanged',
  '/org/example/SessionService',
  null,
  Gio.DBusSignalFlags.NONE,
  (connection, sender, path, interfaceName, signalName, parameters) => {
    const [state] = parameters.deepUnpack();
    this._applyServiceState(state);
  }
);
```

Désabonnez-vous lorsque l'extension est désactivée :

```javascript
if (this._signalId) {
  Gio.DBus.session.signal_unsubscribe(this._signalId);
  this._signalId = 0;
}
```

Le callback doit rester court. Si le signal arrive fréquemment, regroupez les mises à jour visuelles et évitez de reconstruire entièrement l'interface à chaque événement. Vérifiez aussi la signature reçue et ignorez les états inconnus.

## 8. Utiliser un proxy pour une interface réutilisée

Pour une interface utilisée à plusieurs endroits, un `Gio.DBusProxy` peut centraliser l'accès aux méthodes, propriétés et signaux. Il évite de répéter les paramètres de destination dans chaque appel.

Un proxy doit être créé de manière asynchrone et son erreur de construction doit être traitée. Vérifiez la disponibilité du nom avant de présenter l'interface comme opérationnelle. La création d'un proxy ne garantit pas que le service restera disponible après son initialisation.

Le proxy peut également suivre les propriétés et les signaux standards. N'ajoutez pas une seconde surveillance si les notifications du proxy suffisent déjà à votre cas d'usage. Choisissez un seul mécanisme de synchronisation pour éviter les états contradictoires.

Les helpers de proxy de GJS évoluent avec les versions. Pour GNOME Shell 51, vérifiez la forme exacte de l'API utilisée et les changements du guide de portage avant de copier un exemple provenant d'une ancienne version.

## 9. Exposer un service : seulement si nécessaire

Une extension peut techniquement exporter une interface sur le bus de session, mais ce choix augmente sa surface d'attaque et son coût de maintenance. Il faut définir qui peut appeler les méthodes, quelles données sont exposées, comment les erreurs sont renvoyées et comment l'objet est retiré.

Une interface D-Bus est décrite en XML :

```xml
<node>
  <interface name="org.example.Extension">
    <method name="GetState">
      <arg name="state" type="s" direction="out"/>
    </method>
    <signal name="StateChanged">
      <arg name="state" type="s"/>
    </signal>
  </interface>
</node>
```

GJS fournit `Gio.DBusExportedObject.wrapJSObject()` pour relier une interface introspectée à un objet JavaScript. Le service doit ensuite exporter l'objet sur une connexion et acquérir un nom bien connu. À la désactivation, il doit libérer le nom et retirer l'objet exporté.

N'exposez pas une méthode générique qui exécute des commandes ou accepte des chemins arbitraires. Préférez des méthodes étroites, typées et limitées à une opération clairement définie. Validez tous les paramètres comme des entrées non fiables, même si les appels viennent du bus de session.

Avant de créer un service propre à l'extension, vérifiez qu'une application compagnon ou un service système existant ne fournit pas déjà la fonction. Un service indépendant ne se justifie que si plusieurs processus doivent réellement partager cette capacité.

## 10. Annulation et cycle de vie

Les opérations asynchrones peuvent se terminer après la désactivation de l'extension. Utilisez un `Gio.Cancellable` par opération ou par groupe cohérent d'opérations.

```javascript
enable() {
  this._cancellable = new Gio.Cancellable();
}

disable() {
  this._cancellable?.cancel();
  this._cancellable = null;
}
```

Avant de mettre à jour un acteur, vérifiez que l'extension est toujours active et que l'objet existe. Annulez les appels en cours lorsque l'API le permet ; sinon, ignorez leur résultat après désactivation.

Ne partagez pas un même `Gio.Cancellable` entre des opérations indépendantes si l'annulation de l'une ne doit pas arrêter les autres. Évitez aussi de créer un cancellable par requête sans conserver de moyen de l'annuler.

Le nettoyage doit retirer les surveillances de noms, abonnements de signaux, objets exportés et noms détenus. Chaque ressource doit avoir un identifiant conservé puis libéré une seule fois.

## 11. Gérer les erreurs et les délais

Les erreurs D-Bus ont plusieurs origines : service absent, méthode inconnue, permission refusée, délai dépassé, paramètre invalide ou erreur métier du serveur.

Adoptez un comportement adapté :

- service absent : désactiver l'action ou proposer une nouvelle tentative ;
- permission refusée : expliquer que l'opération n'est pas autorisée ;
- délai dépassé : restaurer l'état visuel et permettre une nouvelle action ;
- réponse invalide : ignorer la valeur et journaliser un diagnostic sans donnée privée ;
- erreur métier : présenter un message compréhensible et conserver l'état précédent.

Ne transformez pas toutes les erreurs en une valeur par défaut silencieuse. Cela masque les pannes et peut faire croire à l'utilisateur que l'action a réussi.

Ne journalisez ni jeton, ni contenu privé, ni arguments contenant des secrets. Les messages techniques doivent identifier le service et l'opération sans révéler les données échangées.

## 12. Intégration avec Quick Settings et les préférences

Une bascule Quick Settings peut refléter un état fourni par un service D-Bus. Le service reste alors la source de vérité ; l'interface affiche son état et transmet les demandes de changement.

Ne modifiez pas immédiatement l'état affiché comme si le service avait accepté l'action. Vous pouvez montrer un état temporaire « en cours », puis mettre à jour le contrôle à la réception de la réponse ou du signal. En cas d'échec, restaurez l'état confirmé.

Les préférences GTK peuvent lire les mêmes données si elles disposent d'une interface adaptée. Toutefois, ne faites pas dépendre le processus de préférences d'objets Shell. Les deux processus doivent communiquer par GSettings ou D-Bus, avec un contrat explicite et des données sérialisables.

## 13. Diagnostic et tests

Utilisez D-Spy ou l'inspecteur D-Bus de GNOME Builder pour examiner les noms, objets, interfaces, méthodes, propriétés et signaux disponibles.

Validez les scénarios suivants :

1. le service est déjà lancé avant l'activation ;
2. le service démarre après l'activation ;
3. le service disparaît pendant un appel ;
4. le service redémarre et reprend son nom ;
5. une méthode renvoie une erreur ;
6. une réponse dépasse le délai ;
7. les paramètres sont invalides ou hors limites ;
8. un signal contient un état inconnu ;
9. l'extension est désactivée pendant une opération ;
10. l'extension est réactivée plusieurs fois sans abonnement dupliqué.

Pour les tests automatisés, isolez le contrat D-Bus et utilisez un service de test contrôlé. Ne dépendez pas d'un service système réel dont la présence varie selon la distribution. Les tests doivent vérifier les résultats, les erreurs, les annulations et le nettoyage des ressources.

## 14. Checklist de conception

- [ ] Le besoin ne peut pas être couvert plus simplement par GSettings ou une API existante.
- [ ] Le bus de session ou système est choisi selon le rôle réel du service.
- [ ] Le nom, le chemin, l'interface et les signatures sont documentés.
- [ ] Les appels sont asynchrones et ont un délai adapté.
- [ ] Les paramètres et résultats sont validés.
- [ ] L'indisponibilité et le redémarrage du service sont gérés.
- [ ] Les signaux et surveillances sont désabonnés.
- [ ] Les opérations en cours sont annulées ou ignorées après désactivation.
- [ ] Un service exporté expose uniquement des méthodes minimales.
- [ ] Les permissions et données privées sont traitées explicitement.
- [ ] Les scénarios d'échec et le cycle de vie sont testés.

## 15. Références

- [Guide GJS : D-Bus](https://gjs.guide/guides/gio/dbus.html)
- [GJS : overrides Gio et API des proxies](https://github.com/GNOME/gjs/blob/master/doc/Overrides.md)
- [GIO : vue d'ensemble](https://gnome.pages.gitlab.gnome.org/gtk/gio/overview.html)
- [GIO : Gio.DBusConnection](https://gnome.pages.gitlab.gnome.org/gtk/gio/class.DBusConnection.html)
- [Portage des extensions vers GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)

Les interfaces des services externes ne sont pas toutes stables. Vérifiez leur documentation, leur version et leurs règles d'accès sur les distributions ciblées. Le code de GNOME Shell 51 et les documentations GJS/GIO de la version installée restent les références pour les détails d'implémentation.
