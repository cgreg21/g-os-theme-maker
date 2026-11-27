# GNOME Shell 51 : fichiers desktop, visibilité et découverte des applications

Ce chapitre explique pourquoi un lanceur apparaît ou non dans la grille GNOME Shell. Il complète le chapitre 81 sur le catalogue `Shell.App`, le chapitre 82 sur les actions desktop et le chapitre 84 sur les dossiers d'applications.

## 1. Le fichier desktop est la fiche de référence

Un lanceur d'application est généralement décrit par un fichier `.desktop`. Les emplacements habituels comprennent :

- `/usr/share/applications/` pour les entrées installées par le système ;
- `~/.local/share/applications/` pour les entrées propres à l'utilisateur ;
- les répertoires d'applications exportés par les environnements Flatpak.

Le nom du fichier sert d'identifiant desktop. Par exemple, `org.gnome.Nautilus.desktop` est différent du nom du paquet, de la commande `nautilus` et du nom traduit affiché dans l'interface.

Pour examiner un lanceur :

```sh
grep -E '^(Name|Exec|TryExec|Icon|NoDisplay|Hidden|OnlyShowIn|NotShowIn)=' \
    /usr/share/applications/org.gnome.Nautilus.desktop
```

Le chemin exact dépend de l'installation. Vérifiez le fichier réellement utilisé plutôt que de supposer qu'un paquet fournit toujours le même identifiant.

## 2. Comprendre les clés qui contrôlent la visibilité

Les clés suivantes ont des significations différentes :

- `NoDisplay=true` indique que l'entrée ne doit pas être présentée dans les menus. Elle peut rester utile pour une association MIME ou une activation indirecte.
- `Hidden=true` représente une suppression au niveau de l'utilisateur. L'entrée est considérée comme inexistante pour cet utilisateur ; ce n'est pas simplement un masquage visuel.
- `OnlyShowIn` limite l'affichage aux environnements de bureau indiqués.
- `NotShowIn` exclut certains environnements de bureau.
- `TryExec` permet de vérifier qu'un exécutable existe avant d'utiliser l'entrée.

Ne confondez donc pas masquer, supprimer et filtrer selon l'environnement. Pour un lanceur qui doit rester utilisable par une association de fichiers sans apparaître dans la grille, `NoDisplay` est généralement le réglage pertinent. Pour neutraliser une entrée système au niveau utilisateur, `Hidden` répond à une autre intention.

## 3. Examiner l'environnement de bureau

Les valeurs `OnlyShowIn` et `NotShowIn` sont comparées à l'environnement courant. Consultez la variable de session :

```sh
printf '%s\n' "$XDG_CURRENT_DESKTOP"
```

Elle peut contenir plusieurs noms séparés par des deux-points. Les valeurs d'un fichier desktop utilisent une liste séparée par des points-virgules :

```ini
[Desktop Entry]
Type=Application
Name=Example Tool
Exec=example-tool
Icon=utilities-terminal
OnlyShowIn=GNOME;
```

Une entrée avec `OnlyShowIn` ne doit pas être supposée visible dans un autre environnement. Évitez de modifier ces clés pour résoudre un problème qui provient en réalité d'un identifiant incorrect ou d'un exécutable absent.

## 4. Vérifier les fichiers desktop

L'outil `desktop-file-validate` vérifie la conformité syntaxique d'un fichier :

```sh
desktop-file-validate ~/.local/share/applications/example.desktop
```

Inspectez ensuite les clés qui influencent la découverte :

```sh
grep -E '^(Type|Name|Exec|TryExec|NoDisplay|Hidden|OnlyShowIn|NotShowIn)=' \
    ~/.local/share/applications/example.desktop
```

Une entrée de type application doit notamment fournir les informations nécessaires au lancement. Si `DBusActivatable=true` est déclaré, la spécification demande tout de même de conserver `Exec` pour la compatibilité avec les implémentations qui ne prennent pas en charge l'activation D-Bus.

## 5. Priorité des entrées utilisateur et système

Un fichier installé dans le répertoire utilisateur peut remplacer une entrée système de même identifiant. C'est utile pour personnaliser localement un lanceur, mais cela peut aussi expliquer une application devenue invisible après une ancienne modification.

Pour rechercher les doublons :

```sh
find ~/.local/share/applications /usr/share/applications \
    -maxdepth 1 -type f -name '*.desktop' -printf '%f\n' 2>/dev/null \
    | sort
```

Si une copie utilisateur masque une entrée système, inspectez-la avant de la supprimer ou de la modifier. Ne supprimez pas directement le fichier système pour corriger une préférence individuelle.

## 6. Observer le catalogue depuis GNOME Shell 51

Le Shell expose `Shell.AppSystem` pour retrouver les applications connues et obtenir une liste des applications installées :

```js
import Shell from 'gi://Shell';

function inspectInstalledApplications() {
    const appSystem = Shell.AppSystem.get_default();
    const applications = appSystem.get_installed();

    for (const appInfo of applications) {
        log(appInfo.get_id() ?? '(identifiant absent)');
    }
}
```

La liste renvoyée par `get_installed()` est une collection de `GAppInfo`. Ne supposez pas que chaque élément est nécessairement un `Shell.App`. Pour retrouver un objet Shell à partir d'un identifiant desktop connu, utilisez `lookup_app()` et gérez le cas où aucun objet n'est retourné :

```js
import Shell from 'gi://Shell';

function lookupShellApplication(desktopId) {
    const appSystem = Shell.AppSystem.get_default();
    const app = appSystem.lookup_app(desktopId);

    if (!app)
        return null;

    return app;
}
```

La découverte du catalogue et le filtrage visuel de la grille sont deux étapes distinctes. Ne déduisez pas qu'une entrée absente de la grille est absente du système : elle peut être masquée par ses clés desktop, remplacée par une entrée utilisateur ou exclue par les règles de l'environnement.

## 7. Diagnostiquer une application absente de la grille

Procédez dans cet ordre :

1. Vérifiez que le fichier `.desktop` existe dans un emplacement d'applications.
2. Confirmez son identifiant et recherchez une éventuelle copie utilisateur.
3. Vérifiez `Hidden`, `NoDisplay`, `OnlyShowIn` et `NotShowIn`.
4. Vérifiez que `TryExec`, s'il est présent, désigne un exécutable disponible.
5. Contrôlez la syntaxe avec `desktop-file-validate`.
6. Vérifiez les clés `Categories` si l'application doit rejoindre un dossier du chapitre 84.
7. Relancez la session de test ou attendez la mise à jour du catalogue avant de conclure à un défaut du Shell.

Une application peut aussi être lancée par un autre composant sans disposer d'une entrée destinée à la grille. C'est un comportement prévu par la spécification, pas nécessairement une anomalie.

## 8. Bonnes pratiques pour les extensions et les thèmes

Une extension qui présente des applications devrait :

- utiliser les identifiants desktop plutôt que les noms traduits ;
- respecter les règles de visibilité du système ;
- éviter de réécrire les fichiers desktop fournis par les paquets ;
- ne pas transformer `Hidden` en simple option d'affichage ;
- traiter les entrées manquantes et les applications Flatpak sans hypothèse sur leur chemin ;
- préférer `Shell.AppSystem` aux recherches manuelles dans des répertoires pour obtenir le catalogue du Shell ;
- ne pas modifier les vues internes de la grille pour contourner un filtre de visibilité.

Un thème CSS ne peut pas faire réapparaître proprement une entrée exclue du catalogue : la visibilité du lanceur relève des métadonnées desktop et du modèle d'applications, pas du style visuel.

## 9. Vérifications pratiques

Dans une session GNOME Shell 51 de test :

1. Choisissez un lanceur dont vous connaissez le fichier desktop.
2. Vérifiez son identifiant et son emplacement.
3. Relevez les valeurs de `NoDisplay`, `Hidden`, `OnlyShowIn`, `NotShowIn` et `TryExec`.
4. Validez le fichier avec `desktop-file-validate`.
5. Comparez le résultat avec `Shell.AppSystem.lookup_app()`.
6. Testez une entrée utilisateur qui remplace une entrée système, puis restaurez l'état initial.
7. Vérifiez que les dossiers du chapitre 84 ne contiennent que les applications attendues.
8. Confirmez que les favoris du Dash ne sont pas modifiés.

## 10. Checklist

- [ ] L'identifiant desktop est distinct du nom de paquet et de l'exécutable.
- [ ] Les clés de visibilité sont interprétées selon leur sémantique.
- [ ] Les entrées utilisateur et système sont distinguées.
- [ ] `TryExec` et la syntaxe du fichier sont vérifiés.
- [ ] Les listes de catégories sont cohérentes avec les dossiers.
- [ ] Les extensions respectent les règles du catalogue.
- [ ] Aucun sélecteur CSS n'est utilisé pour contourner un filtre de découverte.

## 11. Sources et limites

- [freedesktop.org : clés reconnues des fichiers desktop](https://specifications.freedesktop.org/desktop-entry/latest/recognized-keys.html) — `NoDisplay`, `Hidden`, `OnlyShowIn`, `NotShowIn` et `TryExec` ;
- [freedesktop.org : spécification complète Desktop Entry](https://specifications.freedesktop.org/desktop-entry/latest-single/) — règles de visibilité et d'activation ;
- [GNOME Shell 51 : Shell.AppSystem.lookup_app](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.AppSystem.lookup_app.html) ;
- [GNOME Shell 51 : Shell.AppSystem](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/class.AppSystem.html) — catalogue et signaux ;
- [Sources GNOME Shell 51.0 : Shell.AppSystem](https://sources.debian.org/src/gnome-shell/51.0-4/src/shell-app-system.c) — implémentation de la liste des applications installées.

La spécification freedesktop définit les métadonnées des lanceurs. GNOME Shell applique ces règles dans son propre catalogue ; les détails de filtrage internes ne constituent pas une API d'extension stable. Validez les résultats sur GNOME Shell 51.0.
