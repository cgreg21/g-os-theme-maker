# GNOME Shell 51 : icônes d’applications, emblèmes et badges

Les icônes d’applications affichées dans la grille et le Dash sont construites à partir des informations de l’application, puis intégrées dans des acteurs St. Les indicateurs visuels qui les accompagnent — état d’exécution, sélection ou badge propre à une extension — ne font pas tous partie de l’image de l’icône.

Ce chapitre décrit ces responsabilités séparément afin de personnaliser le rendu sans confondre les métadonnées du lanceur, le thème d’icônes et les acteurs superposés.

## 1. D’où vient l’icône d’une application ?

Pour une application installée, GNOME Shell s’appuie sur les informations d’application fournies par GLib et le fichier desktop associé. Le champ `Icon=` du fichier `.desktop` désigne généralement un nom d’icône du thème ; il peut aussi désigner une ressource selon le format pris en charge.

Dans le Shell 51, `Shell.App` expose notamment :

- `get_id()` : identifiant de l’application, généralement le nom du fichier desktop ;
- `get_name()` : nom affiché ;
- `get_icon()` : objet `GIcon` représentant l’icône ;
- `create_icon_texture(size)` : crée un acteur d’icône St à la taille demandée ;
- `get_state()` : état général de l’application.

La méthode `create_icon_texture()` construit un `St.Icon`, définit sa taille et configure un repli vers `application-x-executable`, puis lie l’icône de l’application à la propriété `gicon`. Le thème d’icônes et St se chargent ensuite de résoudre et d’afficher la ressource.

Pour une application sans association desktop exploitable, Shell peut fournir une icône de repli. Une icône manquante ne doit donc pas être corrigée en modifiant le CSS avant d’avoir vérifié le fichier desktop et le nom de ressource.

## 2. La structure de l’icône dans la grille

Dans `js/ui/appDisplay.js` de GNOME Shell 51, `AppIcon` représente une application dans la vue des applications. La structure utile à retenir est :

- un acteur principal de type bouton, portant la classe `overview-tile` ;
- un conteneur St utilisant `Clutter.BinLayout` ;
- un `IconGrid.BaseIcon` qui gère l’icône et son libellé ;
- un acteur distinct pour le point signalant l’exécution, de classe `app-grid-running-dot`.

Le point d’exécution est ajouté comme enfant du même conteneur que l’icône. Il ne fait pas partie du fichier SVG ou PNG de l’application. Le Shell l’affiche ou le masque lorsque l’état de `Shell.App` change.

Cette séparation explique pourquoi un thème peut modifier la forme et la position du point sans toucher à l’icône de l’application.

## 3. Grille et Dash : deux contextes

La grille des applications et le Dash réutilisent la logique de représentation des applications, mais ne sont pas le même composant.

Dans le code de GNOME Shell 51 :

- la grille construit les éléments `AppIcon` dans `AppDisplay` ;
- le Dash utilise `DashIcon`, une spécialisation de `AppDisplay.AppIcon` ;
- le Dash place cet élément dans un `DashItemContainer`, qui gère notamment les animations, le libellé au survol et la taille ;
- la classe de style du point d’exécution dans la grille est `app-grid-running-dot` ; ne présumez pas qu’un sélecteur visuel de la grille s’applique sans changement au Dash.

Le Dash peut redimensionner ses icônes selon l’espace disponible. Une personnalisation qui impose une taille fixe ou une marge importante peut donc perturber le calcul de taille et le placement de l’ensemble du dock.

## 4. Icône, indicateur et badge : trois couches

Il faut distinguer trois types de rendu :

**Icône de l’application**

C’est le contenu visuel fourni par le thème d’icônes et référencé par l’application. Il peut être une icône couleur ou symbolique selon la ressource choisie. Sa résolution relève du mécanisme décrit dans les chapitres 86 et 87.

**Indicateur d’état du Shell**

Le point d’exécution, l’état de survol, la sélection ou la mise en évidence sont des éléments d’interface séparés. Ils sont pilotés par les acteurs et états du Shell, puis stylés par les feuilles de style.

**Badge ou emblème additionnel**

Un badge de notification, un compteur ou un petit pictogramme superposé n’est pas automatiquement fourni par le champ `Icon=` du fichier desktop. St.Icon n’est pas un système universel de badges. Pour une extension, il faut créer un acteur supplémentaire, le placer dans un conteneur adapté et gérer explicitement son cycle de vie, sa visibilité et son accessibilité.

Ne modifiez pas le fichier d’icône de l’application pour y incruster un compteur ou un état temporaire : cela mélange identité visuelle et état dynamique.

## 5. Personnaliser les indicateurs natifs

Les classes du Shell sont des détails d’implémentation et peuvent évoluer. Sur GNOME Shell 51, le code de la grille utilise notamment `overview-tile` et `app-grid-running-dot`.

Exemple de personnalisation prudente du point d’exécution :

```css
/* Le point est un acteur distinct de l'icône de l'application. */
.overview-tile .app-grid-running-dot {
  min-width: 6px;
  min-height: 6px;
  border-radius: 999px;
  background-color: #3584e4;
}
```

La couleur et la taille sont des exemples. Vérifiez le style d’origine, les marges, le décalage vertical et le contraste avant de remplacer les règles du thème. Le point ne doit pas recouvrir le libellé ni masquer une partie importante de l’icône.

N’utilisez pas ce sélecteur comme une API stable d’extension. Il décrit le thème interne de GNOME Shell 51 et doit être revérifié lors d’une mise à niveau.

## 6. Créer un badge dans une extension

Un badge propre à une extension doit rester un acteur indépendant. Le schéma d’architecture est simple :

1. créer le conteneur de l’icône ;
2. ajouter l’icône principale ;
3. ajouter un petit acteur de badge dans le même conteneur ;
4. positionner le badge dans un coin sans modifier la taille de l’icône ;
5. mettre à jour son texte ou sa visibilité à partir de l’état métier ;
6. détruire ou déconnecter les ressources lors de la désactivation de l’extension.

Exemple de style pour un badge dont l’acteur est créé par l’extension :

```css
.my-app-badge {
  min-width: 16px;
  min-height: 16px;
  padding: 0 4px;
  border-radius: 999px;
  color: white;
  background-color: #c01c28;
  font-size: 10px;
  font-weight: bold;
}
```

La classe `.my-app-badge` est un nom privé à l’extension, pas une classe GNOME Shell. Le code JavaScript doit créer et positionner l’acteur ; CSS ne crée ni le badge, ni son contenu, ni son comportement.

Pour un compteur, prévoyez une largeur suffisante, une valeur maximale raisonnable et une représentation courte telle que `9+`. Pour un état binaire, un point ou un pictogramme est souvent plus lisible qu’un chiffre.

## 7. Accessibilité et lisibilité

Un badge visuel ne doit pas être le seul moyen de communiquer une information importante. Selon le contexte, ajoutez un nom accessible ou une description à l’acteur parent, et vérifiez que le libellé de l’application reste disponible.

Bonnes pratiques :

- garder le badge petit et secondaire par rapport à l’icône ;
- ne pas masquer le nom de l’application ;
- ne pas utiliser uniquement la couleur pour signaler une erreur ou une notification ;
- assurer un contraste suffisant avec l’icône et le fond ;
- éviter les compteurs qui changent trop fréquemment ;
- ne pas rendre un élément décoratif réactif s’il ne déclenche aucune action ;
- conserver la navigation clavier et les zones de clic du bouton principal.

## 8. Diagnostic

Si une icône d’application ou son badge ne s’affiche pas correctement, procédez dans cet ordre :

1. vérifier l’identifiant desktop et son champ `Icon=` ;
2. vérifier que l’icône existe dans le thème actif, y compris les thèmes hérités ;
3. vérifier le `GIcon` fourni par `Shell.App` ;
4. vérifier le mécanisme de repli `application-x-executable` ;
5. déterminer si le défaut concerne l’image, le conteneur, le point d’exécution ou un badge d’extension ;
6. inspecter l’acteur réel et ses classes avec les outils de diagnostic du Shell ;
7. vérifier la géométrie, le clipping, le z-order et les marges du conteneur ;
8. tester la grille et le Dash séparément.

Un badge absent ne se corrige pas en ajoutant un nom d’icône dans le thème si aucun acteur ne le demande. Inversement, un acteur présent mais invisible peut être masqué, transparent, hors de son conteneur ou recouvert.

## 9. Checklist de validation

- [ ] Le champ `Icon=` du lanceur désigne une ressource existante.
- [ ] L’icône est résolue via le thème et le `GIcon` de l’application.
- [ ] Le repli est cohérent lorsqu’une icône manque.
- [ ] L’indicateur d’exécution reste indépendant de l’image.
- [ ] La grille et le Dash sont testés séparément.
- [ ] Un badge d’extension est un acteur dédié et non une image modifiée.
- [ ] Le badge ne masque ni l’icône ni son libellé.
- [ ] Le contenu reste accessible au clavier et aux technologies d’assistance.
- [ ] Les sélecteurs privés sont revérifiés sur la version exacte du Shell.
