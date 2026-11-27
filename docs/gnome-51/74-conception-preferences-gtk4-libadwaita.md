# GNOME Shell 51 : conception des préférences GTK 4 et Libadwaita

Ce chapitre approfondit la conception de `prefs.js` pour une extension GNOME Shell 51. Il se concentre sur la structure des pages, la liaison GSettings, les contrôles adaptés, la validation des valeurs et les tests de l'interface.

Le chapitre 29 présente la création d'une extension complète. Le chapitre 69 traite l'accessibilité et l'internationalisation. Ici, l'objectif est de construire une fenêtre de préférences claire, cohérente et facile à maintenir.

## 1. Respecter la séparation des processus

Le module `extension.js` s'exécute dans le processus GNOME Shell. Le module `prefs.js` s'exécute dans un processus GJS distinct, avec GTK 4 et Libadwaita.

Cette séparation impose des frontières nettes :

- `extension.js` utilise les API Shell, St, Clutter et Meta nécessaires au comportement du bureau ;
- `prefs.js` utilise GTK 4, Libadwaita, Gio et les API GNOME compatibles avec GTK ;
- les deux processus partagent les valeurs persistantes par GSettings ;
- les préférences ne doivent pas importer `St`, `Shell`, `Meta` ou `Clutter` ;
- le processus Shell ne doit pas importer `Gtk`, `Gdk` ou `Adw`.

Ne tentez pas de partager directement une instance JavaScript entre les deux processus. GSettings est le canal normal pour transmettre un réglage persistant. Pour une communication ponctuelle plus riche, choisissez un mécanisme explicite comme D-Bus et justifiez sa complexité.

## 2. Définir les réglages avant l'interface

Commencez par identifier les options réellement utiles. Chaque clé doit avoir un nom stable, un type précis, une valeur par défaut et une signification compréhensible.

Exemple de schéma :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<schemalist>
  <schema id="org.gnome.shell.extensions.example"
          path="/org/gnome/shell/extensions/example/">
    <key name="show-indicator" type="b">
      <default>true</default>
      <summary>Afficher l'indicateur</summary>
      <description>Afficher ou masquer le bouton du panneau.</description>
    </key>
    <key name="label" type="s">
      <default>'Exemple'</default>
      <summary>Libellé personnalisé</summary>
    </key>
    <key name="refresh-interval" type="i">
      <default>30</default>
      <range min="5" max="600"/>
      <summary>Intervalle d'actualisation</summary>
    </key>
  </schema>
</schemalist>
```

Déclarez le schéma dans `metadata.json` avec `settings-schema`. Pour les extensions modernes, le système d'installation compile automatiquement les schémas dans les flux habituels. Le script de développement local peut appeler `glib-compile-schemas` pour valider le XML et préparer les essais.

Principes de conception :

- utilisez un booléen pour une option réellement binaire ;
- utilisez une chaîne pour un texte libre avec une limite métier claire ;
- utilisez un entier ou un réel pour une quantité numérique ;
- utilisez une énumération documentée pour un choix fermé ;
- fixez les bornes dans le schéma lorsque le type le permet ;
- ne stockez pas une valeur calculable à partir d'autres réglages ;
- ne créez pas une clé pour une option qui n'a aucun effet réel.

Une clé GSettings est une donnée persistante, pas un détail temporaire de l'interface. Renommer ou supprimer une clé nécessite une stratégie de migration compatible avec les versions précédentes.

## 3. Construire une fenêtre simple

Sur GNOME Shell 51, utilisez `ExtensionPreferences` et implémentez `fillPreferencesWindow(window)`. La fenêtre fournie est une `Adw.PreferencesWindow`.

Exemple minimal :

```js
import Gio from 'gi://Gio';
import Adw from 'gi://Adw';

import {
    ExtensionPreferences,
    gettext as _,
} from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';

export default class ExamplePreferences extends ExtensionPreferences {
    fillPreferencesWindow(window) {
        const settings = this.getSettings();

        const page = new Adw.PreferencesPage({
            title: _('General'),
            icon_name: 'preferences-system-symbolic',
        });

        const group = new Adw.PreferencesGroup({
            title: _('Behavior'),
            description: _('Configure the extension behavior'),
        });

        const row = new Adw.SwitchRow({
            title: _('Show indicator'),
            subtitle: _('Display the button in the top panel'),
        });

        settings.bind(
            'show-indicator',
            row,
            'active',
            Gio.SettingsBindFlags.DEFAULT
        );

        group.add(row);
        page.add(group);
        window.add(page);
    }
}
```

L'exemple suppose que la clé `show-indicator` existe dans le schéma. La liaison met à jour le contrôle lorsque la valeur change et écrit la nouvelle valeur lorsque l'utilisateur modifie le contrôle.

N'ajoutez pas de pages vides pour donner une impression de richesse. Une seule page et quelques groupes bien nommés sont préférables à une navigation artificielle.

## 4. Organiser pages, groupes et lignes

Utilisez les composants Libadwaita selon leur rôle :

- `Adw.PreferencesPage` regroupe une famille de réglages ;
- `Adw.PreferencesGroup` rassemble des options liées ;
- `Adw.SwitchRow` convient à un état activé/désactivé ;
- `Adw.ActionRow` présente une action ou une information avec un contrôle associé ;
- `Adw.EntryRow` convient à une courte valeur textuelle ;
- `Adw.ComboRow` convient à une sélection dans une liste finie lorsque son modèle est bien défini.

Répartissez les options selon le vocabulaire de l'utilisateur, pas selon les noms internes des modules. Par exemple, « Apparence », « Comportement » et « Raccourcis » sont plus utiles que « Module A » et « Module B ».

Une ligne doit expliquer le résultat du réglage. Évitez les descriptions qui répètent simplement le titre. Si une option dépend d'une autre, rendez la dépendance visible et désactivez le contrôle lorsqu'il n'a pas d'effet.

Activez la recherche intégrée de la fenêtre uniquement si le nombre de lignes et de pages la rend utile. Les titres et sous-titres des lignes doivent alors contenir les termes que l'utilisateur cherchera.

## 5. Lier les contrôles à GSettings

La liaison directe est la solution la plus simple pour les propriétés compatibles :

```js
settings.bind(
    'show-indicator',
    switchRow,
    'active',
    Gio.SettingsBindFlags.DEFAULT
);

settings.bind(
    'label',
    entryRow,
    'text',
    Gio.SettingsBindFlags.DEFAULT
);
```

La propriété cible doit être compatible avec le type de la clé. Ne liez pas arbitrairement un entier à une propriété textuelle ou un booléen à un état qui a une autre signification.

Pour un contrôle qui nécessite une conversion, utilisez un signal et mettez à jour la clé explicitement :

```js
comboRow.connect('notify::selected', () => {
    settings.set_int('display-mode', comboRow.selected);
});
```

Ce fragment suppose que les indices du modèle correspondent exactement aux valeurs définies par le schéma. Si les valeurs sont différentes, utilisez une correspondance explicite plutôt qu'une conversion implicite fragile.

Ne combinez pas une liaison automatique et un gestionnaire manuel qui écrivent tous deux la même clé sans raison. Cela complique les mises à jour et peut produire des boucles ou des états difficiles à comprendre.

## 6. Valider les entrées utilisateur

La validation doit exister à deux niveaux :

1. le schéma limite les valeurs persistées lorsque c'est possible ;
2. l'interface explique les contraintes et empêche les saisies manifestement invalides.

Pour un texte libre, définissez une longueur maximale raisonnable et précisez le format attendu. Pour une valeur numérique, indiquez l'unité et les bornes. Ne vous contentez pas de rejeter silencieusement une valeur.

Une préférence ne doit pas permettre d'écrire un chemin arbitraire, une commande Shell ou une URL qui serait ensuite exécutée sans validation. Si un réglage accepte un chemin, traitez-le comme une donnée non fiable et contrôlez son usage au moment où le fichier est ouvert.

Les valeurs peuvent aussi être modifiées en dehors de la fenêtre, par une commande `gsettings`, `dconf` ou une autre interface. Le code de l'extension doit donc rester robuste même si une valeur ne correspond pas à l'état attendu par l'interface.

## 7. Séparer présentation et comportement

Le fichier `prefs.js` doit principalement construire l'interface et écrire les réglages. Il ne doit pas dupliquer toute la logique de l'extension.

Pour une petite extension, un seul module de préférences suffit. Pour une interface réellement volumineuse, séparez uniquement les pages ou composants qui ont une responsabilité distincte.

Évitez :

- un système générique de construction de formulaires pour quelques lignes ;
- une couche de stockage supplémentaire au-dessus de GSettings ;
- des classes intermédiaires qui ne font que transmettre les appels ;
- une copie en mémoire de toutes les valeurs sans nécessité ;
- des imports du processus Shell dans le processus de préférences.

Si une action doit modifier le bureau, écrivez un réglage ou envoyez une commande via un canal explicite. Ne tentez pas d'appeler directement une fonction de `extension.js` depuis `prefs.js`.

## 8. Gérer les actions et les erreurs

Une ligne d'action peut ouvrir une page d'aide, réinitialiser une préférence ou demander une opération explicite. Le libellé doit décrire précisément l'action.

Pour une réinitialisation, utilisez `settings.reset('key')` sur les clés concernées. N'effacez pas tout le schéma si l'utilisateur ne demande que la remise à zéro d'une option.

Pour une opération susceptible d'échouer :

- présentez une erreur compréhensible ;
- conservez la valeur précédente si l'opération n'a pas abouti ;
- ne laissez pas une exception asynchrone sans gestion ;
- n'affichez pas de message de succès avant la confirmation réelle ;
- n'enregistrez pas les contenus privés dans les journaux.

Les préférences ne doivent pas lancer de commande construite par concaténation de chaînes. Utilisez les API Gio adaptées et validez les paramètres.

## 9. Tester l'interface de préférences

Ouvrez les préférences avec :

```sh
gnome-extensions prefs example@example.org
```

Vérifiez au minimum :

1. la fenêtre s'ouvre sans erreur dans le processus GJS ;
2. chaque page et chaque groupe possède un titre utile ;
3. chaque contrôle reflète la valeur initiale de GSettings ;
4. une modification est immédiatement persistée ;
5. la fermeture et la réouverture conservent les valeurs ;
6. une modification externe de GSettings est correctement reflétée ;
7. les valeurs hors bornes sont rejetées ou ramenées à une valeur sûre ;
8. les longues chaînes et les grandes tailles de texte ne coupent pas le contenu ;
9. la fenêtre fonctionne en thème clair et sombre ;
10. les actions et liens affichent un retour correct en cas d'échec.

Les journaux des préférences sont dans le processus GJS, pas dans le processus principal de GNOME Shell. Pour observer les changements de configuration, utilisez `dconf watch` sur le chemin du schéma pendant les essais.

## 10. Vérifier la compatibilité GNOME 51

Le guide de portage GNOME Shell 51 ne signale pas de changement spécifique à `prefs.js`. Cela ne dispense pas de tester avec la version de GTK 4 et de Libadwaita réellement livrée par la distribution.

Ne déduisez pas la disponibilité d'une propriété d'un exemple trouvé pour la branche de développement la plus récente de Libadwaita. Vérifiez la version minimale requise et les API documentées pour la cible de déploiement.

Si plusieurs versions GNOME sont prises en charge, définissez clairement la matrice de compatibilité. Ne multipliez pas les branches conditionnelles tant qu'une API commune répond au besoin.

## 11. Checklist de conception

- [ ] `prefs.js` utilise GTK 4 et Libadwaita uniquement.
- [ ] Le processus Shell ne charge aucune bibliothèque GTK.
- [ ] Les clés GSettings sont définies avant la création des contrôles.
- [ ] Chaque clé possède un type, une valeur par défaut et une sémantique stable.
- [ ] Les contrôles utilisent une liaison adaptée à leur type.
- [ ] Les pages et groupes suivent le vocabulaire utilisateur.
- [ ] Les dépendances entre options sont compréhensibles.
- [ ] Les valeurs externes restent validées par le code de l'extension.
- [ ] Les actions ont un résultat et une gestion d'erreur explicites.
- [ ] La fenêtre est testée après fermeture, réouverture et modification externe.
- [ ] La compatibilité est vérifiée avec les versions réellement annoncées.

## 12. Sources et périmètre

La documentation GJS décrit l'utilisation de `ExtensionPreferences`, `fillPreferencesWindow()`, GTK 4, Libadwaita et GSettings. Le guide de portage GNOME Shell 51 indique qu'aucun changement spécifique à `prefs.js` n'a été introduit dans cette version.

Les widgets et propriétés Libadwaita évoluent. Vérifiez toujours la documentation de la version installée, particulièrement si l'extension vise plusieurs distributions ou versions GNOME.

Sources :

- [GJS : Preferences](https://gjs.guide/extensions/development/preferences.html)
- [GJS : Anatomy of an Extension](https://gjs.guide/extensions/overview/anatomy.html)
- [GJS : Port Extensions to GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [GNOME Shell Extensions Review Guidelines](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
