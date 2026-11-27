# GNOME Shell 51 : modes de session et écran verrouillé

Ce chapitre explique comment une extension doit se comporter lorsque GNOME Shell passe du bureau utilisateur à l'écran de verrouillage. Le point essentiel est de distinguer le mode de session, qui détermine le contexte dans lequel l'extension fonctionne, des modes d'action utilisés par les raccourcis et les contrôleurs d'événements.

## 1. Comprendre les modes de session

GNOME Shell utilise des modes pour représenter l'environnement courant. Le mode habituel d'une session ouverte est `user`. Lorsque l'écran est verrouillé, Shell peut passer à `unlock-dialog`.

Une extension ne doit déclarer que les modes dont elle a réellement besoin. Dans la grande majorité des cas, le mode `user` suffit : ne renseignez pas `session-modes` uniquement pour observer l'écran verrouillé.

Le mode de session est différent de l'état de verrouillage visuel. Il constitue le contexte d'exécution de Shell et peut provoquer l'activation ou la désactivation d'une extension.

## 2. Déclarer les modes pris en charge

Le champ `session-modes` de `metadata.json` permet de déclarer les modes dans lesquels l'extension est autorisée à fonctionner :

```json
{
    "uuid": "example@extensions.local",
    "name": "Example",
    "description": "Example extension",
    "shell-version": ["51"],
    "session-modes": ["user", "unlock-dialog"]
}
```

N'ajoutez `unlock-dialog` que si la fonctionnalité de l'extension doit réellement continuer à fonctionner lorsque l'écran est verrouillé. Les règles de revue GNOME sont strictes sur ce point.

Si l'extension ne déclare pas ce champ, elle utilise le mode utilisateur par défaut. Ne copiez pas systématiquement la déclaration à deux modes d'un exemple pédagogique.

## 3. Anticiper enable() et disable()

Lors d'un changement entre `user` et `unlock-dialog`, GNOME Shell peut appeler `disable()`, puis `enable()`. L'extension doit donc supporter ces appels à tout moment, sans supposer que le changement de mode ne fait que masquer un acteur.

Les conséquences pratiques sont importantes :

- `disable()` doit retirer les acteurs et arrêter les sources de temporisation ;
- `enable()` doit recréer uniquement les ressources nécessaires au mode courant ;
- les références doivent être remises à `null` après destruction ;
- le nettoyage doit rester idempotent ;
- aucune opération ne doit dépendre d'un ordre d'appel non garanti.

La méthode `disable()` reste synchrone dans GNOME Shell 51.

## 4. Observer le changement de mode

Le contrôleur de session est accessible via `Main.sessionMode`. Le signal `updated` permet de réagir à une transition. Il faut également traiter immédiatement le mode déjà actif à l'activation de l'extension.

```js
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

export default class ExampleExtension extends Extension {
    enable() {
        this._sessionModeId = Main.sessionMode.connect(
            'updated',
            this._onSessionModeChanged.bind(this)
        );

        this._onSessionModeChanged(Main.sessionMode);
    }

    _onSessionModeChanged(session) {
        const mode = session.currentMode;

        if (mode === 'unlock-dialog') {
            this._removeDesktopUi();
            return;
        }

        if (mode === 'user' || session.parentMode === 'user')
            this._showDesktopUi();
        else
            this._removeDesktopUi();
    }

    disable() {
        if (this._sessionModeId) {
            Main.sessionMode.disconnect(this._sessionModeId);
            this._sessionModeId = 0;
        }

        this._removeDesktopUi();
    }
}
```

Cet exemple illustre la structure générale. Les méthodes `_showDesktopUi()` et `_removeDesktopUi()` doivent gérer leurs propres ressources et ne doivent pas créer de doublons.

Le contrôle de `parentMode` est important : Shell peut utiliser des modes utilisateur personnalisés dont le parent est `user`. Ne supposez pas que toutes les sessions normales ont exactement la chaîne `user` comme mode courant.

## 5. Séparer logique de fond et interface

Une extension peut parfois avoir besoin de poursuivre une tâche en arrière-plan alors que son interface ne doit plus être visible. Dans ce cas, séparez clairement :

- le service logique qui suit une opération ;
- les acteurs graphiques visibles dans le bureau ;
- les actions accessibles à l'utilisateur ;
- les signaux et sources qui doivent être arrêtés au verrouillage.

Ne laissez pas un indicateur, un menu ou un raccourci destiné au bureau rester accessible sur l'écran de verrouillage. Si la tâche n'a pas besoin de continuer, arrêtez-la également.

La solution la plus simple reste souvent de ne pas prendre en charge `unlock-dialog` et de laisser Shell désactiver l'extension pendant ce mode.

## 6. Protéger l'écran verrouillé

L'écran de verrouillage est un contexte de sécurité et de confidentialité. Une extension qui y fonctionne doit réduire sa surface d'interaction.

- Détruisez ou masquez les éléments d'interface qui exposent des informations personnelles.
- Ne laissez pas de raccourcis clavier actifs sans nécessité absolue.
- Déconnectez tous les signaux liés aux événements clavier en mode `unlock-dialog`.
- N'exposez aucune action permettant de contourner l'authentification.
- N'affichez pas de contenu privé ou de données de session.
- Ne considérez jamais le verrouillage comme une simple variante graphique du bureau.

Les directives de revue GNOME exigent que l'usage de `unlock-dialog` soit indispensable. Elles demandent également que les signaux liés au clavier soient déconnectés dans ce mode et que la méthode `disable()` explique explicitement la nécessité de ce support.

## 7. Distinguer SessionMode et Shell.ActionMode

Les modes d'action déterminent dans quels états de Shell une action clavier ou un geste peut être traité. Ils ne remplacent pas `Main.sessionMode`.

GNOME Shell 51 expose notamment les valeurs suivantes dans `Shell.ActionMode` :

- `NORMAL` : bureau avec une fenêtre active ;
- `OVERVIEW` : vue Activités ;
- `LOCK_SCREEN` : écran verrouillé ;
- `UNLOCK_SCREEN` : dialogue de déverrouillage ;
- `LOGIN_SCREEN` : écran de connexion ;
- `SYSTEM_MODAL` : dialogue système modal ;
- `POPUP` : menu Shell ouvert.

Ces drapeaux concernent le filtrage des actions. Une extension ne doit pas les utiliser pour tenter d'exécuter une action sur l'écran verrouillé si elle n'a pas déclaré et justifié le mode de session correspondant.

## 8. Raccourcis clavier et événements

Un raccourci enregistré pour le bureau ne doit pas rester actif pendant le déverrouillage. La première défense consiste à retirer les keybindings lorsque l'extension est désactivée lors du changement de mode.

Si l'extension est autorisée à rester active dans `unlock-dialog`, vérifiez explicitement qu'aucun contrôleur ou signal clavier n'est encore connecté. Ne vous contentez pas de masquer le widget qui recevait l'événement.

Les mêmes précautions s'appliquent aux contrôleurs de gestes et aux actions qui peuvent déclencher une opération sensible.

## 9. Tester les transitions

Effectuez les tests dans une session GNOME Shell 51 réelle, et non uniquement en appelant artificiellement le callback :

- démarrage de l'extension en mode `user` ;
- verrouillage de la session ;
- déverrouillage et retour au bureau ;
- désactivation manuelle pendant chaque mode ;
- changement de mode pendant une opération asynchrone ;
- absence d'acteurs du bureau sur l'écran verrouillé ;
- absence de raccourcis et signaux clavier dans `unlock-dialog` ;
- répétition de plusieurs cycles verrouillage/déverrouillage ;
- absence de sources GLib, connexions et acteurs résiduels.

Consultez les journaux de GNOME Shell et Looking Glass pour repérer les erreurs de cycle de vie ou les références conservées après destruction.

## 10. Checklist

- [ ] Le support de `unlock-dialog` répond à un besoin indispensable.
- [ ] Le champ `session-modes` ne contient que les modes nécessaires.
- [ ] Le changement de mode est observé via `Main.sessionMode`.
- [ ] L'état courant est traité dès `enable()`.
- [ ] Le code prend en compte `parentMode`.
- [ ] Les transitions peuvent appeler `disable()` et `enable()` à tout moment.
- [ ] Les acteurs de bureau sont retirés pendant le verrouillage.
- [ ] Les signaux clavier sont déconnectés en mode `unlock-dialog`.
- [ ] Les ressources sont nettoyées sans duplication.
- [ ] Les transitions réelles ont été testées sur GNOME Shell 51.

## 11. Sources et limites

Les modes de session et le champ `session-modes` sont documentés par le guide GJS. Les drapeaux `Shell.ActionMode` sont documentés dans la référence API de GNOME Shell 51.

Les modules d'interface de GNOME Shell restent des API internes pour les extensions. Vérifiez le comportement sur chaque version prise en charge et ne déduisez pas une stabilité inter-version de la seule présence d'une classe dans le code source.

- [GJS : Session Modes](https://gjs.guide/extensions/topics/session-modes.html)
- [GNOME Shell 51 : Shell.ActionMode](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/flags.ActionMode.html)
- [GNOME Shell Extensions Review Guidelines](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [GJS : anatomie d'une extension et metadata.json](https://gjs.guide/extensions/overview/anatomy.html)
