# 55. GTK 4.23 et Libadwaita 1.10 : nouveautés utiles à la thématisation

Ce chapitre complète les références CSS des chapitres 42, 48 et 50. Il présente les changements de la plateforme livrée avec GNOME 51 qui ont un effet concret sur le rendu, l'accessibilité et les tests d'un thème.

La cible est précise : GTK 4.23 et Libadwaita 1.10. Ces versions ne doivent pas être confondues avec GTK 3.24, ni avec le moteur St de GNOME Shell. Un sélecteur GTK ne devient pas un sélecteur Shell parce que les deux moteurs acceptent une syntaxe CSS proche.

## 1. Vérifier les versions réellement installées

GNOME 51 intègre GTK 4.23 et Libadwaita 1.10. Les distributions peuvent toutefois livrer des révisions différentes ou conserver plusieurs versions de bibliothèques.

Commencez par relever les versions des paquets et des outils disponibles :

```sh
pkg-config --modversion gtk4
pkg-config --modversion libadwaita-1
gnome-shell --version
```

Si `pkg-config` ne trouve pas un module, cela ne prouve pas que la bibliothèque est absente : les fichiers de développement peuvent ne pas être installés. Pour identifier les paquets sur Debian et Ubuntu :

```sh
dpkg-query -W -f='${Package} ${Version}\n' libgtk-4-1 libadwaita-1 2>/dev/null
```

Consignez ces versions dans vos rapports de test. Une capture d'écran sans version de GTK, de Libadwaita et du thème actif est difficile à reproduire.

## 2. Les requêtes de média deviennent un outil de compatibilité

GTK 4.20 a introduit les préférences de schéma de couleurs et de contraste dans `Gtk.CssProvider`. GTK 4.22 a ajouté la préférence de réduction des animations. GTK 4.23 poursuit ces évolutions et améliore notamment le rendu SVG.

Pour un thème, les requêtes de média permettent d'adapter le rendu à une préférence système sans multiplier les feuilles de style arbitraires.

### Schéma clair et sombre

```css
/* Style commun : ne pas dupliquer toute la feuille de style. */
.theme-preview {
  border-radius: 12px;
  padding: 12px;
  background-color: var(--window-bg-color);
  color: var(--window-fg-color);
}

@media (prefers-color-scheme: dark) {
  .theme-preview {
    border-color: alpha(currentColor, 0.18);
  }
}
```

Les variables CSS de Libadwaita doivent être privilégiées lorsqu'elles représentent le rôle visuel recherché. Les couleurs codées en dur rendent plus difficile le maintien d'un contraste cohérent lorsque l'utilisateur change de style.

### Contraste renforcé

```css
@media (prefers-contrast: more) {
  .theme-preview {
    border-width: 2px;
    border-color: currentColor;
  }

  .theme-preview .secondary {
    opacity: 1;
  }
}
```

Le contraste renforcé n'est pas simplement un thème sombre plus contrasté. Il s'agit d'une préférence indépendante. Ne basez pas les règles de contraste sur la seule présence de `prefers-color-scheme: dark`.

### Réduction des animations

```css
.preview-spinner {
  opacity: 1;
  transition: opacity 180ms ease;
}

@media (prefers-reduced-motion: reduce) {
  .preview-spinner {
    transition: none;
  }
}
```

Cette règle réduit une transition décorative. Elle ne remplace pas la logique applicative : une animation pilotée par une horloge ou un `Gtk.Revealer` doit aussi respecter la préférence dans son comportement. Pour une interface réelle, fournissez une présentation compréhensible sans mouvement et évitez les clignotements.

La préférence est disponible dans GTK 4.22 et versions ultérieures. Ne copiez pas cette règle dans une feuille GTK 3.24 en supposant qu'elle sera interprétée de la même façon.

## 3. GtkSvgWidget et les ressources SVG

GTK 4.22 a apporté un rendu SVG natif, que GTK 4.23 continue d'améliorer. `GtkSvgWidget` permet d'afficher un document SVG dans un widget GTK. Le moteur SVG prend en charge des éléments interactifs tels que les liens `<a>` et les vues `<view>`. L'API `gtk_svg_set_stylesheet()` permet d'appliquer une feuille de style aux éléments `<style>` du document SVG intégré.

Il faut distinguer trois niveaux de style :

- **Le widget GTK** : dimensions, marges, opacité, disposition et classes CSS du widget qui contient le SVG.
- **Le document SVG** : formes, textes, groupes et styles internes au document.
- **Le thème GTK** : règles CSS appliquées aux widgets GTK, qui ne remplacent pas automatiquement les règles internes du SVG.

Un thème GTK ne doit donc pas supposer qu'un sélecteur visant un widget peut recolorer arbitrairement chaque chemin d'un SVG. Si vous contrôlez le document SVG, définissez des classes ou des variables de couleur dans le document et utilisez le mécanisme de feuille de style SVG prévu par l'application.

Pour les icônes symboliques standard, continuez à utiliser le système d'icônes et les conventions de couleurs symboliques. Ne transformez pas toutes les icônes en images bitmap pour contourner une difficulté de recoloration.

### Contrôler une ressource SVG

Vérifiez d'abord le fichier source et son intégration :

```sh
file chemin/vers/illustration.svg
xmllint --noout chemin/vers/illustration.svg
```

`xmllint` vérifie la structure XML ; il ne valide pas à lui seul les fonctionnalités SVG prises en charge par le moteur GTK. Le rendu doit être testé dans l'application GTK 4.23 ciblée.

## 4. Mise à l'échelle fractionnaire et netteté

GTK 4.23 améliore l'alignement sur les pixels physiques lors de la mise à l'échelle fractionnaire. Cette évolution réduit certains artefacts de positionnement et de rendu, mais ne rend pas automatiquement chaque dessin personnalisé net.

Lors de la validation :

- testez au facteur 100 %, puis à un facteur fractionnaire réellement utilisé ;
- vérifiez les bordures fines, séparateurs, icônes et textes ;
- évitez de coder des dimensions qui supposent qu'un pixel logique correspond toujours à un pixel physique ;
- vérifiez les captures sur chaque facteur d'échelle annoncé.

Les images matricielles doivent disposer d'une résolution adaptée. Les SVG restent intéressants pour les ressources vectorielles, mais leur netteté dépend également du contenu, du moteur et de la mise en page.

## 5. Rendu, animations et livraison des images

GTK 4.23 apporte plusieurs améliorations internes : formats d'image 10 bits dans le moteur GSK, réorganisation du cache d'allocation et réduction de certaines passes hors écran. GTK respecte également davantage la préférence de réduction du mouvement dans des widgets comme `GtkSpinner`, `GtkStack` et `GtkRevealer`.

Ces changements concernent le rendu et le comportement des widgets. Ils ne constituent pas de nouvelles propriétés CSS universelles.

Pour un thème, retenez les conséquences pratiques :

- ne supposez pas qu'un effet coûteux devient gratuit grâce à une amélioration du moteur ;
- testez les transitions et animations avec la préférence de réduction du mouvement activée ;
- vérifiez les images, icônes et captures à plusieurs facteurs d'échelle ;
- distinguez un défaut de rendu GSK d'une erreur de syntaxe CSS ;
- comparez le même composant avec et sans règle personnalisée pour isoler la régression.

## 6. Nouveautés Libadwaita 1.10 à connaître

Libadwaita 1.10 ajoute notamment `AdwCssClassBinding`, qui applique des classes CSS à un widget selon la valeur d'une propriété GObject. Les barres latérales `AdwSidebar` et `AdwViewSwitcherSidebar` disposent de propriétés `prefix` et `suffix`. GTK 4.23 fournit désormais `GtkEnumList`, utilisé à la place de l'ancien `AdwEnumListModel`, déprécié.

Ces nouveautés ont des conséquences sur l'observation du rendu :

- une classe CSS peut apparaître ou disparaître à la suite d'un changement d'état applicatif ;
- le contenu d'une barre latérale peut inclure des éléments avant ou après sa liste principale ;
- le modèle de données d'un sélecteur ne doit pas être confondu avec son apparence CSS.

Un thème ne doit pas tenter de piloter un état applicatif en ajoutant une classe CSS au hasard. La classe est un résultat du comportement du widget ou de l'application ; le thème se contente de définir son apparence.

### Classes conditionnelles : méthode de diagnostic

Lorsqu'un composant change d'apparence selon une valeur :

1. observez l'état initial ;
2. déclenchez l'action qui change la propriété ;
3. inspectez les classes CSS avant et après ;
4. identifiez la règle responsable ;
5. testez les états clair, sombre et contraste renforcé.

Cette méthode évite de confondre une classe conditionnelle avec un pseudo-état CSS comme `:hover` ou `:checked`.

## 7. Ne pas mélanger GTK, Libadwaita et GNOME Shell

Les moteurs partagent des concepts CSS, mais pas le même environnement d'exécution.

- GTK utilise `GtkCssProvider` et les nœuds CSS des widgets GTK.
- Libadwaita ajoute des widgets, des classes et des variables à GTK.
- GNOME Shell utilise St, Clutter et sa propre cascade CSS.
- Mutter gère la composition et les fenêtres ; il ne transforme pas les règles GTK en règles Shell.

Une requête de média documentée dans GTK doit être vérifiée séparément dans St avant de l'utiliser dans `gnome-shell.css`. De même, une variable Libadwaita n'existe pas automatiquement dans GNOME Shell.

Conservez des fichiers séparés dans vos exports :

```text
theme/
├── gnome-shell/
│   └── gnome-shell.css
├── gtk-3.0/
│   └── gtk.css
├── gtk-4.0/
│   └── gtk.css
└── libadwaita/
    └── gtk-4.16.css
```

La présence de ces fichiers ne garantit pas que toutes les applications les chargeront : une application peut embarquer ses ressources ou fournir sa propre feuille de style.

## 8. Procédure de validation

Utilisez une matrice de test simple. Chaque état doit être vérifié dans une application GTK 4.23 et, lorsque le thème l'annonce, dans une application Libadwaita 1.10.

- Style clair.
- Style sombre.
- Contraste renforcé.
- Réduction des animations.
- Échelle d'affichage standard.
- Échelle fractionnaire.
- Fenêtre étroite et fenêtre large.
- Ressources SVG et icônes symboliques.
- Widgets avec états actifs, désactivés et survolés.

Pour identifier les erreurs de chargement CSS, activez les journaux GTK et inspectez les messages de parsing :

```sh
GTK_DEBUG=interactive application-cible
```

Cette variable lance l'inspecteur GTK lorsqu'il est disponible et que l'application utilise GTK. Elle n'est pas un validateur universel de fichiers CSS et ne fonctionne pas sur GNOME Shell.

Pour diagnostiquer le parseur dans une application, l'application peut aussi connecter le signal `Gtk.CssProvider::parsing-error`. Le signal fournit la section CSS et l'erreur associée. Un thème utilisateur ne peut pas ajouter cette instrumentation à une application tierce sans modifier son code ou son environnement de lancement.

## 9. Checklist de livraison

Avant de déclarer la prise en charge de GNOME 51 :

- [ ] les fichiers GTK 3.24, GTK 4.23 et Shell sont séparés ;
- [ ] les règles de couleur sombre utilisent les mécanismes adaptés au moteur ciblé ;
- [ ] le contraste renforcé reste lisible ;
- [ ] la réduction du mouvement ne laisse pas une interface incompréhensible ;
- [ ] les ressources SVG sont testées dans le moteur qui les affiche ;
- [ ] les facteurs d'échelle fractionnaires ont été contrôlés ;
- [ ] les classes conditionnelles ont été observées dans les états réels du widget ;
- [ ] les journaux ne signalent pas d'erreur de parsing ;
- [ ] les versions exactes des bibliothèques sont consignées.

## 10. Références officielles

- [Nouveautés développeurs GNOME 51](https://release.gnome.org/51/developers/)
- [Gtk.CssProvider — API GTK](https://gnome.pages.gitlab.gnome.org/gtk/gtk4/class.CssProvider.html)
- [Styles et apparence — Libadwaita](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.10/styles-and-appearance.html)
- [Documentation API GTK 4](https://docs.gtk.org/gtk4/)
- [Documentation API Libadwaita](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.10/)

Les notes de version décrivent les changements de la plateforme ; les pages d'API décrivent les signatures et les contraintes. Pour une propriété ou une fonction, vérifiez toujours la version de documentation qui correspond à la bibliothèque réellement installée.
