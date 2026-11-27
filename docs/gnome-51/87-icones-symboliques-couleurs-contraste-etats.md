# GNOME Shell 51 : icônes symboliques, couleurs, contraste et états visuels

Les icônes symboliques sont les pictogrammes monochromes adaptés aux petites tailles et aux couleurs du thème. Dans GNOME Shell, elles permettent de conserver une apparence cohérente entre thèmes clairs, sombres et contrastés. Ce chapitre complète le chapitre 86 : celui-ci décrit la découverte et la résolution des thèmes d’icônes ; celui-ci traite de la sémantique visuelle et de la coloration.

## 1. Choisir le bon style d’icône

Une icône symbolique convient aux commandes, indicateurs, états et actions d’interface. Une icône en couleur convient plutôt à une identité visuelle ou à une illustration qui doit conserver ses couleurs propres, par exemple une icône d’application dans la grille.

Dans GNOME, les noms symboliques suivent généralement la convention `nom-symbolic`. Ils sont conçus pour être recolorés selon le contexte. Évitez de fabriquer une version monochrome en désaturant arbitrairement une image couleur : utilisez une véritable ressource symbolique conçue pour rester lisible à petite taille.

Repères de conception :

- privilégier des formes simples et reconnaissables ;
- concevoir la silhouette pour une grille de 16 × 16 unités ;
- vérifier le rendu aux tailles réellement utilisées ;
- éviter les détails fins, les contours trop légers et les espaces négatifs trop étroits ;
- ne pas coder une information uniquement par la couleur.

## 2. Résolution symbolique dans St

GNOME Shell utilise St, et non GTK, pour ses acteurs d’interface. Il ne faut donc pas transposer automatiquement les propriétés CSS GTK comme `-gtk-icon-palette` dans une feuille de style Shell.

L’API St 51 expose notamment :

- `St.IconTheme.lookup_icon()` et les variantes tenant compte de l’échelle pour rechercher une ressource ;
- `St.IconInfo.is_symbolic()` pour déterminer si la ressource trouvée est symbolique ;
- `St.IconInfo.load_symbolic()` pour charger une icône symbolique en lui fournissant les couleurs ;
- `St.IconColors`, qui regroupe les couleurs de premier plan, de succès, d’avertissement et d’erreur ;
- `St.IconStyle`, qui permet de demander le style indiqué par le nom, de privilégier les ressources régulières ou de privilégier les ressources symboliques.

`St.IconInfo.load_symbolic()` recolore l’icône avec les couleurs fournies. Si la ressource n’est pas symbolique, la méthode retombe sur le chargement ordinaire. Pour un composant Shell, préférez les mécanismes St déjà utilisés par le composant plutôt qu’un chargement manuel ajouté sans nécessité.

## 3. Couleurs sémantiques

Une icône symbolique utilise généralement la couleur de premier plan héritée du contexte. Certaines parties peuvent porter une signification sémantique distincte :

- **foreground** : forme principale et contenu neutre ;
- **success** : opération réussie ou état positif ;
- **warning** : attention nécessaire, sans indiquer nécessairement une erreur ;
- **error** : échec ou situation nécessitant une intervention.

Dans St, ces quatre rôles sont représentés par les champs de `St.IconColors`. La palette est fournie au chargement ; elle ne doit pas être confondue avec une propriété GTK.

Ne recolorez pas chaque icône avec une couleur arbitraire. Une couleur sémantique doit exprimer le même sens dans toute l’interface. Une icône décorative ou neutre doit rester liée à la couleur de premier plan.

## 4. Concevoir les SVG symboliques

Une ressource symbolique doit être préparée pour une recoloration dynamique. Les fichiers SVG symboliques Adwaita utilisent un conteneur et une feuille de style qui remplacent les couleurs au moment du rendu.

Pour les icônes qui nécessitent une partie colorée, les formes concernées peuvent utiliser les classes sémantiques reconnues par l’écosystème GTK : `success`, `warning` et `error`. Ces classes ne constituent pas une palette libre. La couleur est résolue à l’exécution.

Points de vigilance :

- donner un remplissage ou un contour explicite aux formes ;
- convertir les contours complexes en chemins lorsque la chaîne de rendu l’exige ;
- ne pas compter sur une couleur inscrite en dur dans le SVG pour survivre à la recoloration ;
- tester le SVG dans le moteur réellement utilisé ;
- conserver les ressources symboliques dans la structure du thème d’icônes, avec le nom et le suffixe attendus.

Une image chargée directement depuis un chemin arbitraire n’est pas nécessairement traitée comme une icône symbolique de thème. La découverte par le thème et le chargement symbolique font partie du mécanisme de recoloration.

## 5. Contraste et états visuels

La couleur ne doit jamais être le seul signal d’un état. Associez-la à une forme, un libellé, une position ou un indicateur supplémentaire.

Pour chaque état, vérifiez :

- que la silhouette reste reconnaissable ;
- que le contraste avec le fond est suffisant ;
- que l’icône reste lisible en mode clair et sombre ;
- que le sens reste compréhensible sans distinguer les couleurs ;
- que les états désactivés ne ressemblent pas à des erreurs ;
- que les états de survol, d’appui et de sélection ne dégradent pas la lisibilité.

Ne réduisez pas systématiquement l’opacité pour représenter un état désactivé : sur certains fonds, le résultat devient illisible. Préférez les couleurs et règles de style prévues par le composant et vérifiez le rendu réel.

## 6. Exemples CSS pour le Shell

Les exemples suivants illustrent l’organisation du style d’un acteur St. Les classes doivent correspondre à des acteurs réellement présents dans le Shell ou dans l’extension ; elles ne créent pas à elles seules un état fonctionnel.

```css
/* Icône neutre : elle suit la couleur du contexte. */
.my-status-icon {
  color: inherit;
}

/* États explicites : conserver aussi un libellé ou un autre signal. */
.my-status-icon.warning {
  color: #e5a50a;
}

.my-status-icon.error {
  color: #c01c28;
}

.my-status-icon.success {
  color: #2ec27e;
}
```

Ces valeurs sont des exemples fixes, pas une palette universelle. Dans un thème maintenable, centralisez les couleurs dans les variables du thème et vérifiez leur contraste sur les fonds réellement utilisés. Ne supposez pas que les variables GTK ou Libadwaita sont disponibles dans St.

## 7. Diagnostic

Lorsqu’une icône apparaît en couleur, reste monochrome ou ne se recolore pas comme prévu :

1. vérifier le nom demandé et la présence du suffixe `-symbolic` ;
2. vérifier que la ressource résolue est bien symbolique ;
3. vérifier qu’elle provient du thème d’icônes et non d’un chemin de fichier isolé ;
4. vérifier que le chargement utilise le mécanisme symbolique St approprié ;
5. vérifier les couleurs transmises dans `St.IconColors` ;
6. vérifier les styles CSS appliqués à l’acteur et les couleurs héritées ;
7. tester sur un fond clair, un fond sombre et un fond de contraste élevé.

Pour isoler le problème, comparez le même nom d’icône dans un outil GTK et dans GNOME Shell : les deux environnements n’utilisent pas nécessairement le même moteur ni les mêmes règles de style.

## 8. Bonnes pratiques

- Utiliser des icônes symboliques pour les contrôles et indicateurs de petite taille.
- Réserver les icônes couleur aux identités et illustrations qui en ont besoin.
- Conserver une sémantique stable pour succès, avertissement et erreur.
- Ne pas détourner une couleur d’état pour créer une décoration.
- Ne pas supposer que les propriétés CSS GTK s’appliquent à St.
- Vérifier le contraste, les tailles et les états dans l’interface réelle.
- Préférer les composants natifs du Shell lorsque leur comportement répond déjà au besoin.

## 9. Checklist de validation

- [ ] Le pictogramme est identifiable à sa taille d’affichage.
- [ ] Le suffixe et le fichier symbolique sont cohérents.
- [ ] Le chargement passe par le thème d’icônes.
- [ ] La recoloration utilise le mécanisme du moteur concerné.
- [ ] Les couleurs sémantiques ont un sens constant.
- [ ] Les états ne reposent pas uniquement sur la couleur.
- [ ] Le rendu reste lisible en clair, sombre et contraste élevé.
- [ ] Aucun sélecteur GTK n’est supposé fonctionner dans St.
