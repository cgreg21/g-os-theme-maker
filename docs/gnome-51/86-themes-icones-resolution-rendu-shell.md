# GNOME Shell 51 : thèmes d’icônes, résolution et rendu dans le Shell

Ce chapitre décrit la chaîne qui relie le nom d'une icône à son fichier puis à son rendu dans GNOME Shell. Il complète les chapitres 32 et 33 sur les thèmes Freedesktop et Xcursor, ainsi que les chapitres 81 à 85 sur les applications et leurs lanceurs.

## 1. Distinguer icône, nom et fichier

Une application peut déclarer une icône dans son fichier `.desktop` :

```ini
[Desktop Entry]
Type=Application
Name=Example
Exec=example
Icon=org.example.App
```

La valeur de `Icon` est généralement un nom logique, pas un chemin absolu. Le système de thèmes résout ce nom vers une ressource disponible dans le thème actif, ses thèmes parents ou le thème de repli `hicolor`.

Un chemin absolu peut exister dans certains fichiers desktop, mais il contourne une partie de la résolution par thème. Pour une application distribuée, préférez installer une icône nommée dans un thème conforme à la spécification.

## 2. Organisation d'un thème d'icônes

Un thème est installé sous un répertoire de base, par exemple :

```text
~/.local/share/icons/MonTheme/
├── index.theme
├── 16x16/
│   └── apps/
├── 48x48/
│   └── apps/
└── scalable/
    └── apps/
```

Le fichier `index.theme` décrit les répertoires, leurs tailles, leur échelle, leur contexte et les thèmes parents. Exemple minimal :

```ini
[Icon Theme]
Name=MonTheme
Comment=Thème d'icônes de test
Inherits=Adwaita,hicolor
Directories=48x48/apps,scalable/apps

[48x48/apps]
Size=48
Type=Fixed
Context=Applications

[scalable/apps]
Size=48
Type=Scalable
MinSize=16
MaxSize=256
Context=Applications
```

Les valeurs de `Directories` doivent correspondre à des sections de même nom. Les listes de cette spécification sont séparées par des virgules. Le nom interne du thème est le nom du répertoire, sensible à la casse.

## 3. Héritage et thème hicolor

La résolution commence dans le thème actif. Si le nom n'y est pas trouvé, les thèmes déclarés dans `Inherits` sont parcourus récursivement. Le thème `hicolor` doit rester disponible comme base de repli.

Déclarez explicitement les thèmes parents nécessaires. Un thème incomplet qui n'hérite pas correctement de ses dépendances peut provoquer des icônes manquantes dans des applications qui ne font pas partie de votre thème.

Ne recopiez pas l'ensemble d'un thème parent dans votre thème. Ajoutez uniquement les icônes que vous remplacez ou fournissez, puis laissez la chaîne d'héritage faire le reste.

## 4. Tailles, échelles et formats

Les sections de `index.theme` décrivent le mode de dimensionnement :

- `Fixed` correspond à une taille nominale ;
- `Scalable` autorise une plage définie par `MinSize` et `MaxSize` ;
- `Threshold` accepte une petite marge autour de la taille nominale.

La clé `Scale` décrit l'échelle cible. Un répertoire de taille 48 avec une échelle 2 contient des ressources prévues pour un affichage haute densité, sans modifier la taille logique demandée.

La spécification reconnaît PNG et XPM, et SVG lorsque l'implémentation le prend en charge. Pour un nouveau thème, privilégiez PNG pour les tailles fixes et SVG pour les ressources réellement vectorielles. Ne supposez pas que tous les consommateurs prennent en charge SVG de la même façon.

## 5. Contexte des icônes

Le champ `Context` classe les icônes par usage : `Applications`, `Actions`, `Devices`, `MimeTypes`, `Places`, `Status`, entre autres.

Le contexte ne crée pas un espace de noms. Il décrit l'usage attendu et aide les outils à organiser les ressources. Deux icônes de même nom ne deviennent pas distinctes simplement parce qu'elles sont placées dans deux contextes différents.

Pour les lanceurs, utilisez le contexte `Applications`. Pour les types de fichiers, utilisez `MimeTypes`. Respectez les noms d'icônes Freedesktop afin de maximiser la compatibilité entre environnements.

## 6. Vérifier la configuration active

Le thème d'icônes configuré pour la session est généralement exposé par GSettings :

```sh
gsettings get org.gnome.desktop.interface icon-theme
```

Inspectez les emplacements habituels :

```sh
printf 'XDG_DATA_HOME=%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}"
printf 'XDG_DATA_DIRS=%s\n' "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
find "${XDG_DATA_HOME:-$HOME/.local/share}/icons" \
    /usr/share/icons -maxdepth 2 -name index.theme -print 2>/dev/null
```

Les répertoires utilisateur peuvent compléter ou remplacer des ressources système selon les règles de recherche. Vérifiez le fichier `index.theme` réellement sélectionné et les parents déclarés avant de conclure à un défaut du Shell.

## 7. Résolution dans GNOME Shell : API St

GNOME Shell utilise St pour ses acteurs et ses icônes. L'API St 51 fournit `St.IconTheme` avec des méthodes de recherche par nom ou par `GIcon` :

- `lookup_icon()` recherche un nom d'icône ;
- `lookup_by_gicon()` recherche à partir d'un objet `Gio.Icon` ;
- les variantes `*_for_scale()` permettent de préciser l'échelle ;
- `get_search_path()` expose les chemins de recherche ;
- `list_icons()` permet d'inspecter les noms disponibles dans un contexte.

Le résultat d'une recherche est un `St.IconInfo`. Il peut fournir des informations sur le fichier et charger l'icône. La recherche peut échouer : le code doit toujours prévoir un résultat nul et afficher une ressource de remplacement adaptée.

Exemple de principe pour un composant d'extension utilisant un nom d'icône avec `St.Icon` :

```js
import St from 'gi://St';

function createApplicationIcon(iconName, size) {
    const icon = new St.Icon({
        icon_name: iconName,
        icon_size: size,
        style_class: 'system-status-icon',
    });

    return icon;
}
```

L'acteur `St.Icon` délègue la résolution au système d'icônes St. Ne chargez pas manuellement un fichier depuis un chemin supposé lorsque le nom logique et le thème actif suffisent.

## 8. Distinguer St et GTK

GTK et St ne sont pas le même moteur d'interface. Une application GTK utilise `Gtk.IconTheme` associé à son affichage. GNOME Shell utilise St et son propre contexte de rendu.

Un thème correctement résolu par GTK n'est donc pas une preuve absolue que le Shell utilisera le même fichier dans toutes les situations. Vérifiez le thème actif, les chemins de recherche et l'échelle dans le contexte concerné.

Ne copiez pas des API GTK dans une extension Shell. Les exemples de ce chapitre utilisent les objets St accessibles au Shell, tandis que les applications GTK doivent suivre leur propre API.

## 9. Échelle et netteté

Sur un écran à facteur d'échelle supérieur à 1, une icône doit être choisie pour la taille logique et l'échelle cible. St fournit des méthodes `lookup_icon_for_scale()` et `lookup_by_gicon_for_scale()` pour cette raison.

Ne multipliez pas arbitrairement la taille demandée par le facteur d'échelle puis ne passez pas ce résultat comme taille logique à une méthode qui gère déjà l'échelle. Cela peut conduire à des ressources trop grandes ou à un double redimensionnement.

Préparez des ressources adaptées aux tailles courantes et fournissez une version scalable lorsque cela a du sens. Vérifiez le rendu sur un écran à facteur 1 et sur un écran à facteur 2.

## 10. Cache et actualisation

Les implémentations de thèmes d'icônes peuvent mettre en cache les index et les résultats de recherche. Après installation ou remplacement d'icônes, une application déjà ouverte peut conserver des informations anciennes.

La spécification prévoit une vérification des répertoires de premier niveau pour permettre aux changements d'être détectés malgré le cache. En pratique, validez d'abord les fichiers et les horodatages, puis relancez l'application ou la session de test si nécessaire.

Évitez de multiplier les commandes de suppression de caches sans avoir identifié le cache concerné. Le problème peut simplement provenir d'un mauvais nom, d'une mauvaise section `Directories` ou d'un thème parent absent.

## 11. Diagnostic des icônes manquantes

Procédez méthodiquement :

1. Relevez le nom d'icône demandé dans le fichier desktop ou dans le composant.
2. Vérifiez que le fichier existe dans le thème actif.
3. Vérifiez que son répertoire figure dans `Directories` ou `ScaledDirectories`.
4. Contrôlez `Size`, `Scale`, `Type`, `MinSize` et `MaxSize`.
5. Vérifiez la chaîne `Inherits`, notamment la présence de `hicolor`.
6. Vérifiez le contexte et la casse du nom de fichier.
7. Testez le même nom avec un composant GTK puis dans le Shell pour isoler le moteur concerné.
8. Testez une autre taille et un autre facteur d'échelle.

Ne remplacez pas immédiatement une icône manquante par un chemin absolu. Corrigez d'abord la structure du thème afin de conserver la résolution et l'héritage.

## 12. Bonnes pratiques pour un thème GNOME

- Conservez les noms d'icônes standard lorsqu'ils existent.
- Déclarez les répertoires dans `index.theme` et gardez les sections cohérentes.
- Héritez de thèmes installés et de `hicolor`.
- Fournissez les tailles utiles et les variantes haute densité.
- Utilisez des SVG propres pour les icônes scalables et des PNG optimisés pour les tailles fixes.
- Évitez les chemins absolus dans les lanceurs et les extensions.
- Vérifiez séparément le rendu GTK et le rendu St.
- Testez les changements de thème, de taille et de facteur d'échelle.

## 13. Checklist de validation

- [ ] Le thème possède un fichier `index.theme` valide.
- [ ] Toutes les entrées de `Directories` ont une section correspondante.
- [ ] Les tailles et facteurs d'échelle sont cohérents.
- [ ] La chaîne d'héritage se termine par `hicolor`.
- [ ] Les icônes d'applications utilisent des noms standard.
- [ ] Les ressources PNG/SVG sont adaptées à leur usage.
- [ ] Le thème est testé dans GTK et dans GNOME Shell 51.
- [ ] Les échelles 1x et 2x sont vérifiées.
- [ ] Les icônes manquantes disposent d'un repli approprié.

## 14. Sources et limites

- [Spécification freedesktop Icon Theme](https://specifications.freedesktop.org/icon-theme/latest/) — structure de `index.theme`, héritage, tailles, échelles et algorithme de résolution ;
- [St.IconTheme.lookup_icon — API 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.IconTheme.lookup_icon.html) — recherche par nom ;
- [St.IconTheme.lookup_by_gicon — API 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.IconTheme.lookup_by_gicon.html) — recherche par `GIcon` ;
- [St.IconTheme.lookup_icon_for_scale — API 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.IconTheme.lookup_icon_for_scale.html) — résolution avec facteur d'échelle ;
- [St.IconInfo.load_icon — API 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.IconInfo.load_icon.html) — chargement du résultat ;
- [Gtk.IconTheme — GTK 3](https://gnome.pages.gitlab.gnome.org/gtk/gtk3/class.IconTheme.html) — comparaison avec le mécanisme GTK.

Les API internes de St et les détails de résolution du Shell peuvent évoluer. Les exemples décrivent les API documentées pour GNOME Shell 51 ; testez toujours dans la version réellement ciblée.
