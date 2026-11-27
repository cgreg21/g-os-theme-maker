# GTK 4.23 : inventaire des widgets et de leurs arbres CSS

Ce chapitre complète le chapitre 56. Il sert de catalogue de départ pour retrouver le bon nœud CSS lors de la personnalisation d'une interface GTK 4. Les arbres peuvent contenir des nœuds conditionnels, des enfants fournis par l'application et des widgets internes. Ils doivent être vérifiés sur la version réellement utilisée.

> **Règle essentielle :** le nom du type GObject, le nom du widget dans l'arbre CSS et le nom d'un nœud enfant sont trois notions différentes. Utilisez la section « CSS nodes » de la documentation du widget exact, puis confirmez dans GTK Inspector.

## 1. Méthode de lecture

GTK applique les feuilles de style en faisant correspondre les sélecteurs à un arbre de nœuds ordonné. Chaque nœud possède un nom, un état et éventuellement des classes de style. Le nom du type C n'est pas nécessairement le nom du nœud.

Exemple :

\`\`\`text
button.text-button
\`\`\`

- \`button\` est le nom du nœud CSS.
- \`.text-button\` est une classe de style.
- \`#action-save\` cible un nom de widget GTK défini explicitement, pas le type de classe.

### Procédure fiable

1. Identifier la version GTK réellement utilisée par l'application.
2. Ouvrir la page API de la classe exacte dans la documentation GTK correspondante.
3. Lire sa section **CSS nodes** et, si nécessaire, celle de sa classe parente.
4. Reproduire l'état qui fait apparaître le nœud (icône, sélection, menu ouvert, texte pré-édité, etc.).
5. Inspecter l'arbre réel avec GTK Inspector.
6. Écrire un sélecteur étroit et vérifier qu'il ne modifie pas les widgets voisins.

La documentation en ligne peut afficher une version de bibliothèque plus récente que GTK 4.23. Les structures présentées ci-dessous sont celles explicitement documentées dans les pages citées ; vérifiez toute différence de version avant de l'attribuer à GTK 4.23.

## 2. Boutons et contrôles à état

### GtkButton

Nœud principal : \`button\`.

Classes documentées selon le contenu ou le rôle :
- \`.text-button\` lorsque le contenu est un libellé seul ;
- \`.image-button\` lorsque le contenu est une image seule ;
- \`.flat\` lorsque le bouton est sans cadre ;
- \`.keyboard-activating\` pendant certaines activations clavier ;
- \`.suggested-action\`, \`.destructive-action\` et \`.circular\` dans les usages correspondants.

Un bouton peut contenir presque n'importe quel widget. Ne supposez donc pas que son contenu sera toujours un label ou une image.

\`\`\`css
button.text-button { padding: 6px 12px; }
button.suggested-action { font-weight: 700; }
\`\`\`

Évitez de redéfinir tous les boutons par un sélecteur global si l'application distingue actions principales, destructives et boutons plats.

### GtkToggleButton et GtkCheckButton

\`GtkToggleButton\` réutilise le nœud \`button\` et ajoute la classe \`.toggle\`. Pour son état actif, vérifiez l'état exposé dans GTK Inspector et la documentation de la version cible avant de dépendre d'un sélecteur particulier.

\`GtkCheckButton\` expose un nœud principal \`checkbutton\` et un indicateur interne. La structure détaillée doit être lue dans sa page API et confirmée dans l'inspecteur ; ne ciblez pas un nom d'enfant deviné.

### GtkSwitch

Structure documentée :

\`\`\`text
switch
├── image
├── image
╰── slider
\`\`\`

Le nœud principal est \`switch\`, les deux nœuds \`image\` représentent les images on/off et \`slider\` représente le curseur. La documentation indique qu'aucun de ces nœuds n'utilise de classe de style dans cette structure.

Ne confondez pas \`active\` (position demandée par l'utilisateur) et \`state\` (état sous-jacent) : un changement différé peut les faire diverger.

## 3. Champs de saisie et texte

### GtkEntry

Structure documentée :

\`\`\`text
entry[.flat][.warning][.error]
├── text[.readonly]
├── image.left
├── image.right
╰── [progress[.pulse]]
\`\`\`

Le nœud racine est \`entry\`. Le texte est rendu dans \`text\`. Les icônes latérales apparaissent comme des nœuds \`image.left\` et \`image.right\`. Le nœud \`progress\` n'existe que lorsqu'une progression est affichée ; \`.pulse\` indique son mode pulsé.

Les classes \`.warning\` et \`.error\` sont des états sémantiques visuels : ne les appliquez pas uniquement pour obtenir une couleur.

\`\`\`css
entry { min-height: 2.4em; }
entry.error { border-color: @error_color; }
entry image.left,
entry image.right { color: alpha(currentColor, 0.75); }
\`\`\`

### GtkPasswordEntry et GtkSearchEntry

Ce sont des widgets spécialisés de saisie. Ils héritent de comportements de saisie, mais leur structure peut ajouter des contrôles ou icônes propres à leur fonction. Commencez par leur propre page API, et non par une copie aveugle du CSS de GtkEntry.

Pour GtkSearchEntry, inspectez les boutons de recherche et d'effacement dans les états où ils sont visibles. Pour GtkPasswordEntry, vérifiez le contrôle de visibilité du mot de passe.

### GtkTextView

Structure documentée :

\`\`\`text
textview.view
├── border.top
├── border.left
├── text
│   ├── [preedit ...]
│   ╰── [selection]
├── border.right
├── border.bottom
╰── [window.popup]
\`\`\`

Le nœud racine porte \`.view\`. Les quatre nœuds \`border\` identifient les côtés. Le texte, la sélection et la pré-édition sont représentés par des nœuds distincts. Un menu contextuel peut ajouter un nœud popup.

Ne confondez pas la sélection du texte et la sélection d'une ligne de liste : elles ne sont pas rendues par les mêmes widgets.

## 4. Curseurs, barres et progression

### GtkScale

Structure simplifiée :

\`\`\`text
scale[.fine-tune][.marks-before][.marks-after]
├── [value]
├── marks.top
│   ╰── mark
├── marks.bottom
│   ╰── mark
╰── trough
    ├── [fill]
    ├── [highlight]
    ╰── slider
\`\`\`

Le nœud racine est \`scale\`. Le rail est \`trough\`, le curseur est \`slider\`. \`fill\` et \`highlight\` sont conditionnels. Les repères utilisent des nœuds \`marks\` et \`mark\`, avec des classes de position comme \`.top\` ou \`.bottom\`.

\`\`\`css
scale trough { min-height: 6px; border-radius: 999px; }
scale slider { min-width: 16px; min-height: 16px; }
\`\`\`

Le sens de l'orientation et la position des repères doivent être testés en horizontal et vertical.

### GtkScrollbar, GtkProgressBar et GtkSpinner

Le nœud principal de GtkScrollbar est \`scrollbar\`. Les classes de position (\`.left\`, \`.right\`, \`.top\`, \`.bottom\`) et les classes liées au défilement superposé (\`.overlay-indicator\`, \`.dragging\`, \`.hovering\`) sont importantes pour les états de présentation. Confirmez la structure exacte dans la page API de la version cible.

GtkProgressBar distingue la zone de fond et la zone de progression. GtkSpinner possède une structure spécialisée : ne supposez pas que chaque image animée est un nœud CSS distinct. Les détails d'implémentation et les classes de mode doivent être lus dans les pages API.

## 5. Listes et vues de données

### GtkListView

Structure documentée :

\`\`\`text
listview[.separators][.rich-list][.navigation-sidebar][.data-table]
├── row[.activatable]
├── row[.activatable]
╰── [rubberband]
\`\`\`

Le nœud principal est \`listview\`. Chaque élément visible est représenté par un nœud \`row\`. La classe \`.separators\` dépend de la propriété \`show-separators\`. La classe \`.activatable\` dépend du caractère activable de l'élément. Le nœud \`rubberband\` est lié à la sélection par rectangle.

Les classes \`.rich-list\`, \`.navigation-sidebar\` et \`.data-table\` distinguent des styles de présentation. Elles ne doivent pas être ajoutées arbitrairement à une liste sans respecter son rôle.

### GtkGridView, GtkColumnView, GtkListBox et GtkTreeExpander

Ces widgets ne sont pas interchangeables :
- GtkGridView présente des éléments dans une grille ;
- GtkColumnView présente des colonnes et des en-têtes ;
- GtkListBox organise des widgets enfants et n'a pas le même modèle de virtualisation que GtkListView ;
- GtkTreeExpander ajoute une affordance d'expansion à une ligne d'arbre.

Pour les vues modernes, le contenu est produit à partir de factories et peut être recréé lors du défilement. Inspectez les nœuds des éléments réellement visibles plutôt que de coder un chemin CSS supposé stable.

## 6. En-têtes, fenêtres et menus contextuels

### GtkHeaderBar

Structure documentée :

\`\`\`text
headerbar
╰── windowhandle
    ╰── box
        ├── box.start
        │   ├── windowcontrols.start
        │   ╰── [children]
        ├── [title widget]
        ╰── box.end
            ├── [children]
            ╰── windowcontrols.end
\`\`\`

Le nœud principal est \`headerbar\`. Les zones de début et de fin sont des nœuds \`box.start\` et \`box.end\`. Les contrôles de fenêtre sont gérés par \`windowcontrols\`. Le titre peut être un widget fourni par l'application.

Un sélecteur tel que \`headerbar button\` est large : il peut toucher tous les boutons de la barre. Préférez une classe de style ou un nom explicite fourni par l'application.

### GtkWindow

Le nœud principal est \`window.background\`. Des classes peuvent indiquer le type de décoration (\`.csd\`, \`.solid-csd\`, \`.ssd\`) et l'état de la fenêtre (\`.maximized\`, \`.fullscreen\`, \`.tiled\`, ainsi que les variantes directionnelles prises en charge).

Le contenu principal et le widget de barre de titre sont des enfants distincts. Les décorations côté client et côté serveur ne sont pas contrôlées de la même façon : ne supposez pas qu'un thème GTK puisse redessiner les décorations serveur.

### GtkPopover

Structure documentée :

\`\`\`text
popover.background[.menu]
├── arrow
╰── contents
    ╰── child
\`\`\`

Le nœud \`popover\` porte toujours \`.background\`. La classe \`.menu\` est utilisée pour les popovers de type menu. La partie visible est généralement dessinée par \`contents\` ; l'ombre et le fond doivent être étudiés à ce niveau.

La flèche est dessinée avec des contraintes spécifiques : ses possibilités de bordure et d'ombre sont limitées. Évitez de traiter \`arrow\` comme un élément CSS ordinaire.

### GtkMenuButton et GtkDropDown

Ces widgets associent une interaction de bouton à un contenu popup ou à une sélection. Le bouton visible et le contenu popup peuvent appartenir à des sous-arbres distincts, parfois créés seulement à l'ouverture. Inspectez les deux états. Ne supposez pas qu'un popup soit un descendant permanent visible du bouton.

## 7. Conteneurs et widgets de composition

Les conteneurs GTK 4 structurent souvent le layout sans exposer de nœuds décoratifs complexes :
- GtkBox : disposition linéaire des enfants ;
- GtkGrid : disposition en grille ;
- GtkOverlay : superposition d'un enfant principal et d'enfants superposés ;
- GtkStack : une page visible parmi plusieurs ;
- GtkScrolledWindow : zone de défilement et barres associées ;
- GtkFrame : cadre et enfant ;
- GtkSeparator : séparateur.

Ne créez pas de sélecteurs sur des enfants supposés tels que \`box > label\` sans avoir inspecté l'arbre réel. Un conteneur peut recevoir des widgets arbitraires et leur hiérarchie est souvent contrôlée par l'application.

### GtkScrolledWindow : cas important

Le nœud principal est \`scrolledwindow\`. Il reçoit \`.frame\` lorsque \`has-frame\` est activé. Les nœuds \`overshoot\` et \`undershoot\` indiquent les effets de dépassement aux bords ; leurs classes positionnelles précisent le côté. Les barres de défilement peuvent porter des classes telles que \`.overlay-indicator\`, \`.dragging\` et \`.hovering\`. Un nœud \`junction\` peut apparaître à l'intersection de deux barres visibles.

## 8. Matrice de repérage rapide

| Famille | Nœud à rechercher en premier | Attention |
|---|---|---|
| Bouton | \`button\` | Classes de rôle et de contenu |
| Bouton bascule | \`button.toggle\` | État actif distinct du rôle |
| Interrupteur | \`switch\` | Images et slider enfants |
| Champ texte | \`entry\` | Icônes et progression conditionnelles |
| Vue texte | \`textview.view\` | Sélection et pré-édition |
| Curseur | \`scale\` | Trough, slider, fill, marks |
| Liste virtuelle | \`listview\` | Lignes créées par factory |
| Barre d'en-tête | \`headerbar\` | Zones start/end et titre |
| Fenêtre | \`window.background\` | CSD/SSD et états de fenêtre |
| Popover | \`popover.background\` | Contenu et flèche spécifiques |
| Zone défilante | \`scrolledwindow\` | Barres et états overlay |

Cette matrice est un index de départ, pas une spécification complète de chaque widget.

## 9. Exemples de sélecteurs prudents

\`\`\`css
button.suggested-action { font-weight: 700; }
scale trough { min-height: 6px; }
popover contents { border-radius: 12px; }
listview.separators row {
  border-bottom: 1px solid alpha(currentColor, 0.12);
}
\`\`\`

Ces exemples illustrent la forme des sélecteurs. Les propriétés, couleurs et valeurs doivent être adaptées au thème et aux capacités du moteur GTK utilisé.

## 10. Vérification avec GTK Inspector

Pour chaque composant personnalisé :

1. Ouvrir l'application avec GTK Inspector activé.
2. Sélectionner le widget à l'écran.
3. Parcourir ses ancêtres et ses descendants CSS.
4. Relever le nom du nœud, les classes présentes et les états.
5. Refaire l'inspection en focus, survol, désactivation, sélection et popup ouvert.
6. Ajouter une règle temporaire très visible pour confirmer la cible.
7. Réduire ensuite le sélecteur au plus petit périmètre utile.

Ne conservez pas de règles de diagnostic dans le thème final.

## 11. Pièges fréquents

- Utiliser le nom de classe C (GtkButton) comme nom de nœud CSS.
- Confondre le nom du nœud \`button\` et la classe \`.text-button\`.
- Copier un arbre GTK 3 dans un thème GTK 4.
- Supposer que tous les enfants d'une liste existent en permanence.
- Cibler un nœud de popup sans ouvrir le popup pendant l'inspection.
- Dépendre d'une classe interne non documentée comme si elle était une API stable.
- Modifier globalement les widgets enfants d'une barre d'en-tête ou d'un popover.
- Attribuer à GTK 4.23 une structure issue d'une documentation plus récente sans comparaison.

## 12. Checklist avant publication

- [ ] Version GTK de l'application identifiée.
- [ ] Page API de chaque widget consultée.
- [ ] Arbre CSS vérifié dans GTK Inspector.
- [ ] États conditionnels inspectés.
- [ ] Sélecteurs limités au composant voulu.
- [ ] GTK 3, GTK 4 et Libadwaita testés séparément.
- [ ] Aucun sélecteur privé non vérifié n'est présenté comme stable.
- [ ] Le rendu clavier, focus, contraste et accessibilité reste lisible.

## 13. Références officielles

- [GTK 4 — CSS in GTK](https://docs.gtk.org/gtk4/css-overview.html)
- [GtkButton](https://docs.gtk.org/gtk4/class.Button.html)
- [GtkToggleButton](https://docs.gtk.org/gtk4/class.ToggleButton.html)
- [GtkEntry](https://docs.gtk.org/gtk4/class.Entry.html)
- [GtkTextView](https://docs.gtk.org/gtk4/class.TextView.html)
- [GtkScale](https://docs.gtk.org/gtk4/class.Scale.html)
- [GtkListView](https://docs.gtk.org/gtk4/class.ListView.html)
- [GtkHeaderBar](https://docs.gtk.org/gtk4/class.HeaderBar.html)
- [GtkPopover](https://docs.gtk.org/gtk4/class.Popover.html)
- [GtkScrolledWindow](https://docs.gtk.org/gtk4/class.ScrolledWindow.html)
- [GtkWindow](https://docs.gtk.org/gtk4/class.Window.html)
- [Migration GTK 3 vers GTK 4](https://docs.gtk.org/gtk4/migrating-3to4.html)
