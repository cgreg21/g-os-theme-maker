# GNOME Shell 51 : fournisseurs de recherche et intégration de la vue Activités

Ce chapitre explique comment ajouter un fournisseur de recherche à une extension GNOME Shell 51. Il couvre son cycle de vie, les méthodes attendues par la vue Activités, l'annulation des recherches et la qualité des résultats.

Un fournisseur d'extension s'enregistre directement auprès du contrôleur de recherche du Shell. Il ne faut pas confondre ce mécanisme avec le service D-Bus `org.gnome.Shell.SearchProvider2`, utilisé par les applications. Pour ce dernier, consultez la documentation GNOME dédiée aux fournisseurs de recherche d'applications.

## 1. Choisir le bon mécanisme

Utilisez un fournisseur intégré à une extension lorsque les résultats proviennent de l'état de cette extension ou d'une ressource qu'elle gère déjà.

Exemples adaptés :

- rechercher les éléments d'un catalogue local géré par l'extension ;
- retrouver une commande ou une action propre à l'extension ;
- ouvrir directement un réglage ou une ressource déjà connue.

Un fournisseur n'est pas nécessaire pour ajouter un simple bouton, un menu ou une action accessible depuis les réglages rapides.

Pour une recherche fournie par une application indépendante, préférez le protocole D-Bus standard. Il permet au système de gérer le fournisseur sans dépendre du cycle de vie d'une extension Shell.

## 2. Comprendre le contrat du fournisseur

Le fournisseur d'extension expose principalement les opérations suivantes :

- `getInitialResultSet(terms, cancellable)` démarre une recherche et retourne des identifiants uniques ;
- `getSubsearchResultSet(previousResults, terms, cancellable)` affine une recherche existante ;
- `getResultMetas(results, cancellable)` transforme les identifiants en métadonnées affichables ;
- `activateResult(result, terms)` traite l'activation d'un résultat ;
- `filterResults(results, maxResults)` limite le nombre de résultats ;
- `createResultObject(meta)` permet de personnaliser l'acteur affiché.

Le Shell peut demander les métadonnées après avoir reçu les identifiants. Il faut donc conserver une correspondance fiable entre chaque identifiant et la ressource correspondante.

Un identifiant doit être stable pendant la durée de la recherche, unique dans le fournisseur et indépendant du libellé visible. Ne construisez pas un identifiant à partir d'un index de tableau susceptible de changer.

## 3. Implémenter une recherche minimale

L'exemple suivant montre la structure générale. Il suppose que l'extension dispose déjà d'une fonction locale `findItems(terms)` et d'une fonction `openItem(id)`. Adaptez ces deux fonctions à vos données.

```js
import St from 'gi://St';

import {Extension} from
    'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

class SearchProvider {
    constructor(extension) {
        this._extension = extension;
    }

    get appInfo() {
        return null;
    }

    get canLaunchSearch() {
        return false;
    }

    get id() {
        return this._extension.uuid;
    }

    async getInitialResultSet(terms, cancellable) {
        if (cancellable.is_cancelled())
            return [];

        const items = await this._extension.findItems(terms);

        if (cancellable.is_cancelled())
            return [];

        return items.map(item => item.id);
    }

    async getSubsearchResultSet(results, terms, cancellable) {
        if (cancellable.is_cancelled())
            return [];

        const items = await this._extension.findItems(terms);
        const previous = new Set(results);

        return items
            .filter(item => previous.has(item.id))
            .map(item => item.id);
    }

    async getResultMetas(results, cancellable) {
        const metas = [];

        for (const id of results) {
            if (cancellable.is_cancelled())
                return [];

            const item = this._extension.getItem(id);
            if (!item)
                continue;

            metas.push({
                id,
                name: item.name,
                description: item.description ?? '',
                createIcon: size => new St.Icon({
                    icon_name: 'text-x-generic-symbolic',
                    icon_size: size,
                }),
            });
        }

        return metas;
    }

    activateResult(id) {
        this._extension.openItem(id);
    }

    filterResults(results, maxResults) {
        return results.slice(0, maxResults);
    }
}

export default class ExampleExtension extends Extension {
    enable() {
        this._provider = new SearchProvider(this);
        Main.overview.searchController.addProvider(this._provider);
    }

    disable() {
        if (this._provider) {
            Main.overview.searchController.removeProvider(this._provider);
            this._provider = null;
        }
    }
}
```

Cet exemple est volontairement réduit. Les méthodes `findItems`, `getItem` et `openItem` représentent la logique métier de l'extension ; elles ne sont pas des méthodes fournies par GNOME.

Vérifiez les signatures et les types attendus dans la documentation GJS correspondant à la version cible avant de reprendre un exemple dans une extension publiée.

## 4. Gérer les recherches asynchrones

La saisie déclenche rapidement plusieurs recherches successives. Une requête peut donc être remplacée avant que son résultat soit prêt.

Règles à respecter :

- vérifier `cancellable.is_cancelled()` avant de démarrer un travail coûteux ;
- vérifier à nouveau après chaque attente asynchrone ;
- ne pas publier les résultats d'une requête annulée ;
- libérer les ressources temporaires même en cas d'annulation ;
- éviter les opérations synchrones longues dans le processus Shell.

Si la source de données possède sa propre API d'annulation, reliez-la au `Gio.Cancellable` reçu. Ne créez pas une seconde couche d'annulation si l'opération est déjà rapide et locale.

Les erreurs d'annulation ne doivent pas être présentées comme des erreurs utilisateur. En revanche, les erreurs réelles doivent être journalisées avec assez de contexte pour être diagnostiquées, sans exposer le contenu privé des recherches.

## 5. Optimiser les résultats

Une recherche Shell doit rester réactive et concise.

- Préférez un filtrage local sur des données déjà chargées.
- Limitez les résultats au strict nécessaire.
- Évitez de lire récursivement tout le disque à chaque caractère saisi.
- Mettez en cache uniquement les données dont la fraîcheur est maîtrisée.
- Ne bloquez jamais le thread principal avec un accès réseau ou disque.
- Retournez des identifiants, puis construisez les métadonnées demandées par le Shell.
- Fournissez un nom compréhensible et une description utile, sans répéter le nom.
- Utilisez une icône symbolique cohérente avec le type de résultat.

Le sous-recherche peut optimiser le filtrage en réutilisant l'ensemble précédent. Cette optimisation n'est correcte que si les nouveaux termes représentent bien un affinage de la requête initiale. Si la sémantique de la source ne le garantit pas, relancez une recherche complète.

## 6. Activer un résultat sans effet de bord

L'activation doit effectuer une action explicite et prévisible : ouvrir une ressource, afficher une page de préférences ou déclencher une commande documentée.

Ne déclenchez pas automatiquement une action destructive. Pour une opération sensible, ouvrez une interface de confirmation ou déléguez à une action existante qui applique déjà les contrôles nécessaires.

Validez l'identifiant reçu avant de l'utiliser. Un identifiant périmé peut correspondre à un élément supprimé depuis la recherche : dans ce cas, ne faites rien et signalez éventuellement l'état dans les journaux de diagnostic.

Ne placez pas de contenu privé dans `clipboardText` par défaut. Cette propriété copie son contenu lorsque le résultat est activé ; son usage doit être explicite et pertinent.

## 7. Respecter la confidentialité

Les termes de recherche peuvent révéler des documents, des noms ou des habitudes. Un fournisseur doit :

- ne transmettre les termes à aucun service distant sans nécessité et information claire ;
- éviter de journaliser les requêtes complètes ;
- ne pas inclure de données sensibles dans les descriptions visibles ;
- ne pas exposer des ressources auxquelles l'utilisateur n'a pas accès ;
- respecter les paramètres de confidentialité et les limites de session.

La recherche doit rester désactivable avec l'extension. Le retrait du fournisseur dans `disable()` est obligatoire pour éviter qu'il conserve des références après la désactivation.

## 8. Tester l'intégration

Effectuez les vérifications dans une session GNOME Shell 51 de test :

1. Activer l'extension et ouvrir la vue Activités.
2. Saisir un terme qui doit produire un résultat.
3. Vérifier le nom, la description et l'icône.
4. Activer le résultat et vérifier l'action attendue.
5. Affiner rapidement la recherche avec plusieurs saisies successives.
6. Vérifier qu'une recherche annulée ne remplace pas les résultats récents.
7. Tester une recherche sans résultat et un identifiant devenu invalide.
8. Désactiver l'extension, puis vérifier que le fournisseur n'apparaît plus.
9. Réactiver l'extension et vérifier qu'un seul fournisseur est enregistré.
10. Examiner les journaux pour détecter les erreurs et les traitements trop lents.

Répétez les tests après un redémarrage du Shell et après une mise à jour de l'extension. Contrôlez également le comportement dans les modes de session réellement pris en charge.

## 9. Diagnostic

Pour isoler un problème, vérifiez dans cet ordre :

- le fournisseur est-il enregistré dans `enable()` ?
- son identifiant est-il stable et unique ?
- `getInitialResultSet()` retourne-t-il des identifiants valides ?
- chaque identifiant possède-t-il une métadonnée correspondante ?
- les opérations asynchrones vérifient-elles l'annulation ?
- `activateResult()` reçoit-il un identifiant encore valide ?
- `disable()` retire-t-il le fournisseur sans laisser de référence ?

Consultez les journaux de la session avec `journalctl --user -f` et utilisez Looking Glass pour examiner les erreurs JavaScript du Shell.

## 10. Checklist de livraison

- [ ] Le mécanisme choisi correspond à une extension ou à une application.
- [ ] Le fournisseur est enregistré uniquement pendant l'activation.
- [ ] Il est retiré pendant la désactivation.
- [ ] Les identifiants sont stables et uniques.
- [ ] Les métadonnées sont disponibles pour chaque résultat.
- [ ] Les recherches asynchrones respectent l'annulation.
- [ ] Aucun traitement long ne bloque le Shell.
- [ ] Les résultats sont limités et compréhensibles.
- [ ] L'activation vérifie les identifiants et évite les effets de bord dangereux.
- [ ] Les données privées ne sont pas journalisées ni copiées implicitement.
- [ ] Les tests couvrent les recherches successives, l'annulation et le cycle de vie.

## 11. Sources et limites

La documentation GJS décrit l'interface des fournisseurs intégrés aux extensions et leur enregistrement via le contrôleur de recherche du Shell. La documentation GNOME des applications décrit un autre mécanisme, fondé sur D-Bus et `org.gnome.Shell.SearchProvider2`.

Le contrôleur de recherche et plusieurs points d'intégration du Shell sont des API internes. Leur présence dans un guide pratique ne constitue pas une garantie de stabilité. Vérifiez le code et la documentation de GNOME Shell 51.0, puis testez chaque version de Shell annoncée dans les métadonnées de l'extension.

Sources :

- [GJS : Search Provider pour les extensions GNOME Shell](https://gjs.guide/extensions/topics/search-provider.html)
- [GNOME Developer Documentation : Writing a Search Provider pour les applications](https://developer.gnome.org/documentation/tutorials/search-provider.html)
- [GJS : documentation générale des extensions](https://gjs.guide/extensions/)
