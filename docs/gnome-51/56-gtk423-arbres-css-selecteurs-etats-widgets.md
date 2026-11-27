# 56. GTK 4.23 : arbres CSS, sélecteurs et états des widgets

Ce chapitre approfondit la référence CSS du chapitre 48. Il explique comment GTK construit l'arbre de nœuds CSS, comment les pseudo-classes correspondent aux états GTK et comment diagnostiquer une règle qui ne cible pas le composant attendu.

La référence vise GTK 4.23. Les exemples concernent les feuilles GTK 4 ; ils ne sont pas destinés à GNOME Shell (St), ni à GTK 3.24.

## 1. Le principe fondamental : styliser un arbre de nœuds

GTK ne construit pas le CSS à partir du nom des classes C. Chaque widget expose un ou plusieurs nœuds CSS. Un nœud possède un nom, des classes de style éventuelles et un état. Les enfants sont ordonnés et peuvent être ciblés par des sélecteurs structurels.

Conséquence : le nom d'une classe API et le nom du nœud CSS ne sont pas nécessairement identiques.

Exemple : un `GtkButton` expose généralement un nœud nommé `button`. Le sélecteur courant est donc :

```css
button {
  padding: 6px 12px;
}
```

Pas :

```css
GtkButton {
  padding: 6px 12px;
}
```

Un widget peut également exposer des nœuds internes. Styliser le bouton parent ne revient pas à styliser automatiquement chacun de ses descendants.

## 2. Lire un arbre CSS réel

La documentation des widgets GTK décrit leur arbre CSS. Par exemple, un `GtkScale` expose une structure de ce type :

```text
scale
├── marks.top
│   └── mark
├── trough
│   ├── slider
│   ├── highlight
│   └── fill
└── marks.bottom
    └── mark
```

Les noms ci-dessus sont des nœuds CSS, pas des widgets indépendants que l'application doit nécessairement instancier elle-même.

Pour modifier la poignée d'un curseur :

```css
scale trough slider {
  min-width: 18px;
  min-height: 18px;
  border-radius: 999px;
}
```

Pour modifier la piste :

```css
scale trough {
  min-height: 6px;
  border-radius: 999px;
}
```

Ne copiez pas ces règles sans inspecter le widget réel. Une sous-classe peut ajouter des classes, changer l'arbre ou dessiner une partie du composant autrement.

## 3. Syntaxe des sélecteurs

GTK 4.23 prend en charge les familles suivantes, décrites dans le chapitre 48. Voici leur rôle pratique.

### Sélecteur de type

```css
button { }
entry { }
headerbar { }
```

Il cible les nœuds portant le nom indiqué. C'est utile pour les composants standards, mais une règle trop générale peut toucher des boutons intégrés à des menus, boîtes de dialogue ou barres d'outils.

### Classe de style

```css
button.suggested-action { }
button.destructive-action { }
```

La classe est précédée d'un point. Les classes de style GTK sont souvent ajoutées par le widget ou l'application. Elles ne sont pas des classes HTML arbitraires.

### Nom de widget

```css
#main-search-entry { }
```

Le nom est défini par l'application avec l'API de nommage du widget. Il ne faut pas confondre ce nom avec une classe CSS. Les caractères de ponctuation utilisés par la syntaxe des sélecteurs doivent être évités dans les noms.

Pour un thème réutilisable, préférez généralement les nœuds et classes documentés aux identifiants propres à une application.

### Combinateurs

```css
headerbar button { }
listview > row { }
button + button { }
```

- L'espace cible un descendant, quel que soit le niveau.
- `>` cible un enfant direct.
- `+` cible le frère adjacent.
- `~` cible les frères suivants correspondants.

Un combinateur descendant peut toucher plusieurs niveaux de l'arbre. Utilisez l'enfant direct lorsque la structure documentée le justifie, mais ne rendez pas votre thème dépendant d'un détail interne non stable.

### Sélecteurs structurels

```css
row:first-child { }
row:last-child { }
row:only-child { }
row:nth-child(2) { }
row:nth-last-child(2) { }
```

Ils dépendent de la position des nœuds parmi leurs frères. Ils peuvent être utiles pour ajuster les coins d'une liste ou les séparateurs, mais ils sont fragiles si l'application insère des lignes dynamiques, des séparateurs ou des éléments auxiliaires.

Ne supposez pas que le deuxième enfant reste toujours le deuxième élément visuellement présenté.

## 4. États GTK et pseudo-classes CSS

Les pseudo-classes GTK correspondent aux indicateurs d'état du widget. Leur signification est liée à GTK, pas à une page Web.

### Survol : `:hover`

GTK associe `:hover` à l'état de pointeur au-dessus du widget.

```css
button:hover {
  background-color: alpha(currentColor, 0.10);
}
```

Le survol ne doit pas être le seul moyen de signaler une action : les écrans tactiles et la navigation clavier ne disposent pas nécessairement de cet état.

### Activation : `:active`

```css
button:active {
  background-color: alpha(currentColor, 0.18);
}
```

L'état actif correspond à l'état GTK d'activation. Il ne signifie pas automatiquement que le bouton est sélectionné de façon persistante. Pour un état persistant, inspectez plutôt `:checked` ou une classe de style du composant.

### Focus : `:focus`

```css
entry:focus {
  border-color: var(--gostm-accent);
}
```

Il indique que le widget possède le focus. Gardez un indicateur visuel suffisamment contrasté et visible.

### Focus étendu : `:focus-within`

GTK applique `:focus-within` au widget ayant le focus et à ses ancêtres. Cette portée est explicitement décrite par GTK et diffère de la définition Web habituelle.

```css
.search-box:focus-within {
  outline: 2px solid var(--gostm-accent);
  outline-offset: 2px;
}
```

Cette règle peut souligner un conteneur lorsqu'un champ enfant reçoit le focus.

### Focus visible : `:focus-visible`

GTK applique également `:focus-visible` au widget focalisé et à ses ancêtres. Ne supposez donc pas que cette pseudo-classe ne marque que le descendant qui détient le focus.

```css
button:focus-visible {
  outline: 2px solid currentColor;
  outline-offset: 3px;
}
```

Testez au clavier et à la souris : la politique de visibilité du focus dépend de l'interaction et du comportement GTK.

### Désactivé : `:disabled`

```css
button:disabled {
  opacity: 0.55;
}
```

GTK associe `:disabled` à l'état insensible. Ne rendez pas un contrôle désactivé illisible : son libellé doit rester identifiable.

### Coché : `:checked`

```css
checkbutton:checked {
  color: var(--gostm-accent);
}
```

Cet état concerne les widgets qui exposent réellement un état coché. Un simple bouton qui ressemble à un bouton bascule n'est pas nécessairement marqué de la même façon : vérifiez son type et son arbre.

### Indéterminé : `:indeterminate`

```css
checkbutton:indeterminate {
  color: var(--gostm-accent);
}
```

Cet état correspond à l'état GTK incohérent, notamment utile pour représenter une sélection partielle. Ne le confondez pas avec `:checked`.

### Sélectionné : `:selected`

```css
row:selected {
  background-color: alpha(var(--gostm-accent), 0.20);
}
```

Il correspond à l'état sélectionné GTK. Selon le widget, une sélection peut être portée par un nœud interne plutôt que par le nœud parent visible.

### Arrière-plan : `:backdrop`

```css
window:backdrop {
  /* Style lorsque la fenêtre n'est pas la fenêtre active. */
}
```

Cet état correspond au drapeau GTK de fenêtre en arrière-plan. Il est utile pour différencier une fenêtre active d'une fenêtre inactive, sans simuler cet état avec une classe personnalisée.

### Liens : `:link` et `:visited`

```css
label:link { }
label:visited { }
```

Ces pseudo-classes correspondent aux états de lien GTK. Elles ne s'appliquent pas à n'importe quel texte ressemblant visuellement à un lien.

### Direction : `:dir(ltr)` et `:dir(rtl)`

```css
row:dir(rtl) {
  /* Ajustements strictement nécessaires au sens de lecture. */
}
```

GTK expose la direction du widget. Préférez les propriétés et comportements qui s'adaptent naturellement à RTL plutôt que de dupliquer tout le thème.

### Dépôt : `:drop(active)`

```css
drop-target:drop(active) {
  outline: 2px solid var(--gostm-accent);
}
```

Cette pseudo-classe indique un état de cible de glisser-déposer actif. Le sélecteur doit correspondre au nœud qui porte effectivement cet état dans le widget ciblé.

### Négation : `:not()`

```css
button:not(:disabled) {
  /* Règles réservées aux boutons activables. */
}
```

La négation est pratique pour éviter une règle positive trop large. Elle ne permet pas de contourner un nœud absent ni une propriété non prise en charge.

### Racine : `:root`

```css
:root {
  --gostm-accent: #3584e4;
}
```

Dans GTK 4, `:root` sert notamment de point de définition pour les propriétés personnalisées. Ne transposez pas cet usage à GTK 3.24 ou St sans vérifier leur prise en charge.

## 5. Combiner les états sans créer de cascade illisible

Les états peuvent être combinés avec les classes et les nœuds :

```css
button.suggested-action:hover {
  background-color: color-mix(in oklab, var(--gostm-accent), white 12%);
}

button.suggested-action:active {
  background-color: color-mix(in oklab, var(--gostm-accent), black 12%);
}

button.suggested-action:disabled {
  opacity: 0.55;
}

button.suggested-action:focus-visible {
  outline: 2px solid currentColor;
  outline-offset: 3px;
}
```

Organisez les règles dans un ordre lisible : état normal, survol, activation, focus, puis désactivation. L'ordre seul ne remplace pas la spécificité CSS, mais il facilite la maintenance.

Évitez les sélecteurs excessivement longs. Une règle ciblée et documentée est plus facile à diagnostiquer qu'une chaîne de descendants dépendant de toute la hiérarchie interne.

## 6. Spécificité et conflits de cascade

GTK utilise une cascade de providers. Une règle peut être valide mais perdre face à une règle plus spécifique ou à un provider de priorité supérieure.

Exemple :

```css
button {
  color: white;
}

button.suggested-action {
  color: white;
}

button.suggested-action:disabled {
  color: alpha(white, 0.65);
}
```

Ne résolvez pas systématiquement les conflits avec des sélecteurs toujours plus spécifiques. Identifiez plutôt :

1. le nœud exact ;
2. les classes présentes ;
3. l'état actif ;
4. la règle qui gagne ;
5. le provider qui apporte cette règle ;
6. la priorité de ce provider.

Les providers utilisateur, application et thème n'ont pas tous la même priorité. Un thème ne peut pas garantir qu'il écrasera un style applicatif volontairement prioritaire.

## 7. Classes publiques, classes privées et stabilité

Les classes de style documentées par GTK et Libadwaita sont préférables aux classes internes d'une application.

Une classe commençant par un nom spécifique à une application peut changer sans garantie de compatibilité. Avant de l'utiliser :

- vérifiez qu'elle apparaît dans l'inspecteur ;
- cherchez sa documentation dans le widget ;
- vérifiez si elle est ajoutée par GTK, Libadwaita ou l'application ;
- testez sur la version minimale annoncée ;
- consignez les dépendances privées dans les limites du thème.

Ne considérez pas un sélecteur observé dans une capture ou un fichier CSS embarqué comme une API stable.

## 8. Inspecter le widget avec GTK Inspector

GTK Inspector permet d'examiner les widgets d'une application GTK en cours d'exécution. Selon la distribution et la configuration, il peut être activé avec le raccourci de débogage prévu par GTK ou lancé via les options de l'application.

Pour l'inspection :

1. ouvrez l'application cible ;
2. lancez GTK Inspector ;
3. sélectionnez le widget à examiner ;
4. parcourez sa hiérarchie ;
5. relevez les noms de nœuds et classes CSS ;
6. observez les états en changeant le focus, le survol ou la sélection ;
7. identifiez les providers et les règles appliquées ;
8. modifiez temporairement une propriété pour vérifier son effet.

La hiérarchie des widgets et l'arbre CSS ne sont pas synonymes : un widget peut exposer plusieurs nœuds CSS, et un nœud peut être interne à son implémentation.

## 9. Signaler les erreurs de parsing dans une application

Pour une application dont vous contrôlez le code, connectez le signal `GtkCssProvider::parsing-error`. Il permet de recevoir les erreurs de parsing associées à une section CSS.

Exemple en C :

```c
static void
on_css_parsing_error (GtkCssProvider *provider,
                      GtkCssSection  *section,
                      const GError   *error,
                      gpointer        user_data)
{
  g_warning ("Erreur CSS : %s", error->message);
}

static void
load_theme_css (GtkCssProvider *provider,
                const char     *path)
{
  g_signal_connect (provider,
                    "parsing-error",
                    G_CALLBACK (on_css_parsing_error),
                    NULL);

  gtk_css_provider_load_from_path (provider, path);
}
```

Cet exemple est un extrait d'instrumentation applicative, pas un programme complet. Il doit être intégré dans une application GTK et compilé avec les dépendances GTK 4 appropriées.

Un parseur sans erreur ne garantit pas qu'un sélecteur corresponde à un nœud ni que le widget dessine la propriété demandée.

## 10. Cas pratique : rendre une ligne sélectionnable lisible

Objectif : styliser une ligne de liste avec un état normal, survolé, sélectionné et désactivé.

```css
listview row {
  padding: 8px 10px;
  border-radius: 8px;
}

listview row:hover {
  background-color: alpha(currentColor, 0.06);
}

listview row:selected {
  background-color: alpha(var(--gostm-accent), 0.20);
  color: var(--window-fg-color);
}

listview row:disabled {
  opacity: 0.55;
}
```

Cette feuille est un exemple de principe. Les widgets de liste et leurs lignes peuvent exposer des classes ou états supplémentaires. Vérifiez que `:selected` et `:disabled` sont portés par le nœud ciblé dans l'application réelle.

Testez également le focus clavier : une ligne sélectionnée et une ligne focalisée sont deux états différents. Ne les représentez pas avec une seule couleur si cela rend leur distinction impossible.

## 11. Cas pratique : un champ avec conteneur de focus

```css
.search-frame {
  border: 1px solid alpha(currentColor, 0.22);
  border-radius: 10px;
  padding: 4px 8px;
}

.search-frame:focus-within {
  border-color: var(--gostm-accent);
  outline: 2px solid alpha(var(--gostm-accent), 0.25);
  outline-offset: 1px;
}

.search-frame entry {
  border: none;
  box-shadow: none;
}
```

La classe `.search-frame` doit être ajoutée par l'application au widget conteneur. Le champ enfant doit réellement être descendant du conteneur dans l'arbre CSS. `:focus-within` n'est pas un substitut à une hiérarchie correcte.

## 12. Erreurs fréquentes

### Utiliser le nom de classe C

`GtkButton` n'est généralement pas le nom du nœud CSS. Inspectez la documentation CSS du widget et utilisez le nœud exposé.

### Supposer qu'une classe existe partout

Une classe observée dans une application peut être privée à cette application. Une règle générique basée dessus peut ne rien faire ailleurs.

### Confondre `:active` et `:checked`

L'état actif est transitoire et dépend de l'interaction. L'état coché représente une valeur persistante du contrôle.

### Utiliser `:focus` comme unique état clavier

Préférez vérifier `:focus-visible` et testez la navigation réelle. Le focus doit rester perceptible.

### Confondre arbre de widgets et arbre CSS

Un widget peut exposer plusieurs nœuds CSS internes. Un sélecteur visant le parent n'atteint pas automatiquement chaque nœud.

### Ajouter `!important` partout

Cela masque la cause d'un conflit de providers et rend les surcharges ultérieures plus difficiles. Identifiez la priorité et la spécificité avant d'ajouter une exception.

### Transposer les règles vers St

St possède son propre arbre d'acteurs et son propre moteur CSS. Une pseudo-classe ou un sélecteur GTK ne doit pas être présumé identique dans GNOME Shell.

## 13. Checklist de validation

- [ ] Le nom du nœud est confirmé dans GTK Inspector ou dans la documentation du widget.
- [ ] Les classes ciblées sont réellement présentes.
- [ ] Les états sont observés pendant une interaction réelle.
- [ ] Les sélecteurs structurels sont testés avec du contenu dynamique.
- [ ] Le focus clavier est visible.
- [ ] Les états désactivés restent lisibles.
- [ ] La sélection ne dépend pas du survol.
- [ ] Le rendu est vérifié en LTR et RTL.
- [ ] Les conflits de cascade sont diagnostiqués par provider.
- [ ] Aucune classe privée n'est présentée comme une API stable.
- [ ] Les règles GTK ne sont pas copiées dans la feuille GNOME Shell.

## 14. Références officielles GTK 4

- [CSS dans GTK : arbres CSS et sélecteurs](https://docs.gtk.org/gtk4/css-overview.html)
- [GtkStateFlags : états des widgets](https://docs.gtk.org/gtk4/flags.StateFlags.html)
- [GtkCssProvider : chargement et erreurs de parsing](https://docs.gtk.org/gtk4/class.CssProvider.html)
- [GtkWidget.set_name : nommage CSS d'un widget](https://docs.gtk.org/gtk4/method.Widget.set_name.html)
- [GtkWindow : exemple d'arbre CSS documenté](https://docs.gtk.org/gtk4/class.Window.html)
- [Migration GTK 3 vers GTK 4](https://docs.gtk.org/gtk4/migrating-3to4.html)
- [GTK 4.23.1 — CSS Overview, source épinglée](https://github.com/GNOME/gtk/blob/4.23.1/docs/reference/gtk/css-overview.md)

La documentation d'API en ligne peut évoluer après GTK 4.23. Pour une garantie de compatibilité stricte, consultez la source épinglée sur la version 4.23.1 et testez le binaire réellement distribué.
