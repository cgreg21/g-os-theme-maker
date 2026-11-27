# GNOME Shell 51 : changements d'API et portage des extensions

Ce chapitre complète la politique de maintenance du chapitre 67 par une fiche de portage ciblée sur GNOME Shell 51. Il distingue les changements effectivement documentés pour cette version des règles générales de compatibilité des extensions.

GNOME Shell n'offre pas aux extensions une API interne entièrement stable. Une extension qui utilise les modules de `js/ui`, St ou Clutter doit être vérifiée sur chaque version cible. Ne considérez jamais l'ajout de `"51"` dans `shell-version` comme une preuve de compatibilité.

## 1. Commencer par le guide de portage officiel

Avant de modifier une extension, consultez le guide de portage GNOME Shell 51 et comparez-le au code réellement utilisé.

Pour GNOME Shell 51, le guide officiel indique notamment :

- aucun changement spécifique requis dans `metadata.json` ;
- aucun changement spécifique requis dans `prefs.js` ;
- `disable()` ne doit pas être asynchrone ;
- la propriété `vertical` des widgets St a été supprimée ;
- la gestion du mouvement réduit est exposée par `St.Settings` ;
- le nom de classe CSS du widget concerné par le changement `St.ButtonMask` est `qr-code`.

Ces points ne signifient pas que toutes les extensions sont compatibles sans modification. Les changements antérieurs, les dépendances externes et les usages d'API internes doivent également être contrôlés.

## 2. Vérifier le cycle de vie synchrone

La méthode `disable()` doit terminer le nettoyage avant de rendre la main. GNOME Shell 51 signale une erreur si cette méthode est asynchrone.

Ne déclarez pas cette méthode avec le modificateur `async`. Un arrêt asynchrone doit être déclenché et suivi séparément, sans retarder le nettoyage synchrone exigé par le cycle de vie du Shell.

Préférez un arrêt synchrone lorsque l'API le permet :

```js
disable() {
    this._settingsChangedId &&
        this._settings?.disconnect(this._settingsChangedId);
    this._settingsChangedId = 0;

    this._indicator?.destroy();
    this._indicator = null;

    this._settings = null;
}
```

Si une ressource exige un arrêt asynchrone, démarrez et gérez cette opération explicitement sans transformer `disable()` en fonction `async`. Annulez les tâches en attente, empêchez leurs callbacks de modifier l'interface après désactivation et traitez les erreurs. Le nettoyage immédiat des signaux, acteurs et sources doit rester déterministe.

## 3. Supprimer l'ancienne propriété St vertical

La propriété `vertical` des widgets St a été supprimée dans GNOME Shell 51 après avoir été dépréciée dans une version antérieure.

Recherchez les usages dans les sources de l'extension :

```sh
grep -RIn --include='*.js' '\bvertical\b' .
```

Ne remplacez pas mécaniquement chaque occurrence : le mot peut désigner une variable métier ou une propriété d'un autre type de composant. Inspectez le widget concerné et utilisez les propriétés d'orientation réellement prises en charge par sa classe dans la version ciblée.

Vérifiez le rendu et la disposition dans une session de test GNOME Shell 51. Un remplacement syntaxiquement valide ne garantit pas une disposition identique.

## 4. Respecter le réglage de mouvement réduit

GNOME Shell 51 expose le réglage de mouvement réduit via `St.Settings` :

```js
import St from 'gi://St';

const {reducedMotion} = St.Settings.get();
const useMotion = reducedMotion !== St.ReducedMotion.REDUCE;
```

Utilisez ce réglage pour éviter les animations non essentielles lorsque l'utilisateur demande une réduction du mouvement.

Le réglage peut changer pendant la session. Si l'extension conserve un état calculé, connectez-vous au signal approprié de l'objet de paramètres et déconnectez ce signal dans `disable()`. Consultez les définitions de la version cible pour confirmer le nom du signal et la propriété exposée avant de les utiliser.

Ne désactivez pas les retours visuels nécessaires à la compréhension d'une action. Réduire le mouvement signifie proposer une transition moins animée, pas supprimer l'information.

## 5. Mettre à jour le style du widget QR

Le guide de portage 51 signale le nom de classe CSS `qr-code` pour le widget concerné par le changement `St.ButtonMask`.

Si une extension personnalise ce composant, recherchez les anciennes règles et comparez-les au code St de GNOME Shell 51 :

```sh
grep -RIn --include='*.css' --include='*.scss' \
    'button-mask\|qr-code' .
```

Adaptez uniquement les sélecteurs effectivement utilisés. N'ajoutez pas de règle globale qui affecterait les autres composants QR ou les applications GTK.

Testez l'état normal, le survol, le focus clavier, l'état désactivé et les variantes de contraste lorsque le widget les expose.

## 6. Ne pas confondre API internes et API publiques

Les modules de GNOME Shell sont accessibles par des URI GResource, par exemple :

```js
import {Extension} from
    'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from
    'resource:///org/gnome/shell/ui/main.js';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
```

Les chemins et symboles de `resource:///org/gnome/shell/ui/` correspondent à des modules internes du Shell. Leur présence dans le système ne garantit pas une stabilité entre versions.

Pour chaque import :

- identifier la fonction réellement utilisée ;
- vérifier son existence dans la version cible ;
- contrôler les paramètres, valeurs de retour et signaux ;
- limiter les imports au strict nécessaire ;
- éviter les accès à des champs privés préfixés par `_` ;
- isoler les adaptations de version seulement lorsqu'elles sont nécessaires et testables.

Privilégiez les API GObject documentées et les classes d'extension prévues pour les développeurs. N'introduisez pas de couche de compatibilité générale pour un seul changement ponctuel.

## 7. Séparer le processus Shell et les préférences

Le code de l'extension et son interface de préférences ne s'exécutent pas dans le même processus.

Le processus Shell utilise St, Clutter et les modules internes du Shell. Les préférences utilisent GTK 4 et Libadwaita ; elles ne peuvent pas importer les modules Shell comme `Main`, `St` ou `Meta`.

Partagez les réglages via GSettings et conservez les modules propres à chaque processus dans leurs fichiers respectifs. Le schéma doit être installé et compilé avant que les deux processus puissent utiliser les mêmes clés.

Une préférence modifiée dans la fenêtre GTK peut déclencher une réaction du code Shell via le signal GSettings correspondant. Déconnectez ce signal à la désactivation.

## 8. Vérifier métadonnées et imports

Même si GNOME Shell 51 n'introduit pas de changement spécifique à `metadata.json`, vérifiez les invariants de l'extension :

- UUID identique au nom du répertoire d'installation ;
- `shell-version` ne contient que les versions réellement testées ;
- domaine gettext cohérent avec les catalogues ;
- identifiant de schéma GSettings cohérent avec le schéma compilé ;
- modules importés présents dans l'archive ;
- classe par défaut exportée depuis `extension.js` ;
- méthodes de cycle de vie conformes aux attentes de la version cible.

Exemple de structure minimale :

```text
example@domain/
├── metadata.json
├── extension.js
├── prefs.js
├── stylesheet.css
├── schemas/
│   └── org.gnome.shell.extensions.example.gschema.xml
└── po/
    └── fr.po
```

N'ajoutez pas les fichiers facultatifs si l'extension n'en a pas besoin. La structure doit refléter les fonctionnalités réelles.

## 9. Procédure de portage reproductible

Pour une mise à niveau vers GNOME Shell 51 :

1. créer une branche de travail ;
2. relever les versions GNOME réellement disponibles pour les tests ;
3. lire le guide de portage 51 ;
4. rechercher les usages de `vertical`, les animations et les classes CSS concernées ;
5. vérifier les imports et appels aux modules internes ;
6. contrôler que `disable()` est synchrone et libère toutes les ressources ;
7. lancer les tests unitaires et statiques ;
8. construire l'archive depuis un répertoire propre ;
9. installer l'archive dans une session GNOME 51 isolée ;
10. tester activation, désactivation, préférences, raccourcis et retour de session ;
11. examiner les journaux du Shell ;
12. n'ajouter la version 51 aux métadonnées qu'après validation.

Conservez le commit testé, la version exacte de GNOME Shell et le résultat des scénarios dans les notes de livraison.

## 10. Contrôles automatisables

La CI peut repérer certaines régressions simples :

```sh
set -euo pipefail

if grep -RIn --include='*.js' \
    'async[[:space:]]\+disable[[:space:]]*(' src; then
    echo "disable() ne doit pas être async" >&2
    exit 1
fi

if grep -RIn --include='*.js' \
    '\.vertical[[:space:]]*=' src; then
    echo "Vérifier les anciennes propriétés St vertical" >&2
    exit 1
fi
```

Adaptez le répertoire `src` à la structure réelle du projet. Ces recherches sont des garde-fous, pas une analyse syntaxique : elles peuvent manquer des constructions indirectes ou signaler une propriété sans rapport avec St.

Ajoutez des tests ciblés pour le mouvement réduit et les sélecteurs CSS si l'extension utilise ces fonctions. La vérification finale doit toujours s'effectuer dans GNOME Shell 51.

## 11. Points à ne pas importer depuis le code de GDM

Le guide 51 mentionne aussi des modules d'authentification GDM, notamment pour les méthodes de connexion et les jetons FIDO2. Ces composants appartiennent au fonctionnement de l'écran de connexion et ne constituent pas une API générale à importer dans une extension de session utilisateur.

Ne réutilisez pas les mécanismes d'authentification du GDM pour ajouter une fonctionnalité ordinaire au Shell. Une extension doit respecter les frontières de sécurité et les responsabilités de chaque composant.

## 12. Checklist de portage GNOME Shell 51

- [ ] Le guide officiel GNOME Shell 51 a été consulté.
- [ ] `disable()` est synchrone.
- [ ] Les opérations asynchrones en cours sont annulées ou neutralisées.
- [ ] Les anciennes utilisations de la propriété St `vertical` ont été examinées.
- [ ] Les animations respectent le réglage de mouvement réduit.
- [ ] Les sélecteurs du widget QR ont été vérifiés.
- [ ] Les imports internes ont été contrôlés sur la version 51.
- [ ] Les préférences restent indépendantes du processus Shell.
- [ ] Les métadonnées et le schéma GSettings sont cohérents.
- [ ] L'archive est construite et testée dans une session isolée.
- [ ] Les journaux ne contiennent aucune erreur liée à l'extension.
- [ ] La version 51 n'est déclarée compatible qu'après les tests.

## 13. Références officielles

- [Guide de portage GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Imports et modules GJS](https://gjs.guide/extensions/overview/imports-and-modules.html)
- [Architecture des extensions](https://gjs.guide/extensions/overview/architecture.html)
- [Création et test d'une extension](https://gjs.guide/extensions/development/creating.html)
- [Préférences des extensions](https://gjs.guide/extensions/development/preferences.html)
- [Documentation API St](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/)
- [Sources GNOME Shell 51](https://gitlab.gnome.org/GNOME/gnome-shell/-/tree/gnome-51)

Le guide de portage officiel reste la référence pour les changements propres à une version. Les modules internes doivent être inspectés dans les sources correspondant exactement à la version testée.
