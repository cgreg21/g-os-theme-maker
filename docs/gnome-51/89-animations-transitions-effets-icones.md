# GNOME Shell 51 : animations, transitions et effets visuels des icônes

Les icônes de la grille et du Dash sont des acteurs de la scène Clutter. Leur apparence peut évoluer dans le temps : opacité, position, échelle ou rotation. Il faut distinguer ces animations des règles CSS qui définissent leur style et des effets graphiques qui modifient leur rendu.

Ce chapitre présente les mécanismes utiles pour comprendre et personnaliser les mouvements autour des icônes sans remplacer inutilement les animations natives du Shell.

## 1. Les trois couches à distinguer

**Style St et CSS**

Les feuilles de style définissent les couleurs, bordures, espacements, dimensions minimales et classes visuelles. Ajouter ou retirer une classe CSS change l'apparence calculée par St ; cela ne constitue pas, à lui seul, une animation temporelle générique de l'acteur.

**Animation de l'acteur Clutter**

Clutter anime des propriétés d'un acteur, par exemple `opacity`, `scale-x`, `scale-y`, `translation-x` ou `rotation-angle-z`. Le moteur interpole les valeurs sur une durée avec une fonction d'accélération.

**Effet de rendu**

Un `ClutterEffect` ou un shader peut modifier la façon dont un acteur est dessiné. Ce mécanisme est différent d'une transition de propriété : un effet ne doit être ajouté que si une transformation visuelle du rendu est réellement nécessaire.

Pour une icône qui apparaît, disparaît ou change légèrement d'échelle, commencez par une animation simple de propriété.

## 2. Le modèle d'animation Clutter

Dans Mutter et GNOME Shell 51, `Clutter.Actor` expose les méthodes de gestion des états d'accélération et des transitions. Les animations implicites s'appuient sur un état temporaire :

1. sauvegarder l'état d'accélération courant ;
2. définir la durée et le mode d'accélération ;
3. modifier une ou plusieurs propriétés animables ;
4. restaurer l'état précédent.

Le changement de propriété déclenche alors une transition. La documentation Clutter 51 indique une durée par défaut de 250 ms et un mode `EASE_OUT_CUBIC` lorsque l'état par défaut est utilisé.

Exemple GJS pour un acteur déjà présent dans la scène :

```js
import Clutter from 'gi://Clutter';

function showIcon(actor) {
    actor.opacity = 0;
    actor.scale_x = 0.92;
    actor.scale_y = 0.92;

    actor.save_easing_state();
    actor.set_easing_duration(180);
    actor.set_easing_mode(Clutter.AnimationMode.EASE_OUT_CUBIC);
    actor.opacity = 255;
    actor.scale_x = 1;
    actor.scale_y = 1;
    actor.restore_easing_state();
}
```

L'exemple anime trois propriétés du même acteur. Il ne crée pas une nouvelle icône et ne modifie pas son fichier image. L'acteur doit être correctement inséré dans son conteneur et avoir une géométrie valide.

Dans une extension, adaptez les propriétés à la classe d'acteur réellement utilisée. Ne supposez pas que toutes les icônes exposent les mêmes propriétés personnalisées.

## 3. Durée et fonction d'accélération

La durée se règle en millisecondes avec `set_easing_duration()`. Le mode se règle avec `set_easing_mode()`. Quelques modes courants :

- `LINEAR` : vitesse constante, utile pour certains indicateurs continus ;
- `EASE_OUT_CUBIC` : départ rapide puis ralentissement, adapté à une apparition ;
- `EASE_IN_CUBIC` : accélération progressive, parfois adaptée à une disparition ;
- `EASE_IN_OUT_CUBIC` : mouvement plus doux aux deux extrémités.

Pour une micro-interaction d'icône, une durée courte et cohérente est généralement préférable à un effet spectaculaire. Évitez les rebonds ou les oscillations qui attirent l'attention à chaque rafraîchissement d'état.

Les modes disponibles sont définis par `Clutter.AnimationMode`. Vérifiez la disponibilité exacte dans l'API Mutter/Clutter 51 ciblée.

## 4. Transitions explicites et suivi

Les transitions implicites suffisent pour la majorité des changements ponctuels. Une transition explicite est utile lorsqu'il faut contrôler précisément les valeurs de départ et d'arrivée, répéter un mouvement ou le faire revenir automatiquement.

Le modèle natif repose sur `Clutter.PropertyTransition` ou une classe dérivée. Une transition doit être ajoutée à l'acteur avec `add_transition(name, transition)` pour démarrer. Le nom est unique pour cet acteur.

Pour inspecter une animation implicite, `get_transition(propertyName)` permet de retrouver la transition associée à une propriété animable. Le signal `transition-stopped` permet de suivre la fin d'une transition nommée ; `transitions-completed` signale la fin de toutes les transitions en cours.

Ne conservez pas de références à des acteurs détruits. À la désactivation d'une extension, déconnectez les signaux et retirez les transitions ou acteurs créés par cette extension.

## 5. Icônes de la grille et du Dash

Les icônes de la grille et du Dash appartiennent à des hiérarchies de composants différentes, même si le Dash réutilise la représentation d'application de la grille. Les animations de déplacement, d'insertion, de suppression ou de redimensionnement sont pilotées par le code du Shell et par les conteneurs concernés.

Une surcharge CSS peut modifier la taille ou les marges et perturber indirectement une animation en changeant la géométrie calculée. Avant de modifier une transition :

- identifier l'acteur animé, pas seulement le sélecteur CSS visible ;
- vérifier son parent et le gestionnaire de disposition ;
- déterminer si le déplacement est piloté par Clutter, par une contrainte ou par le conteneur ;
- tester séparément la grille, le Dash et les changements de taille du Dash.

Évitez d'animer simultanément la position d'un acteur contrôlé par un gestionnaire de disposition. Le gestionnaire peut recalculer cette position pendant la transition et produire un mouvement instable.

## 6. CSS et classes d'état

Utilisez les classes CSS pour les états durables : survol, sélection, focus, état désactivé et style du point d'exécution. Utilisez Clutter lorsque le besoin porte sur une évolution temporelle d'une propriété de l'acteur.

Un changement de classe peut modifier la couleur ou la bordure sans animer la géométrie. Inversement, animer l'opacité ne doit pas servir à simuler un état désactivé si l'acteur reste interactif.

Une règle CSS ne remplace pas le cycle de vie JavaScript. Le code doit toujours décider quand l'acteur est ajouté, masqué, rendu réactif ou détruit.

## 7. Performances et qualité d'usage

Les animations d'icônes sont petites, mais elles peuvent être déclenchées en grand nombre lors de l'ouverture de la vue Activités ou du changement de page de la grille.

Bonnes pratiques :

- animer uniquement les propriétés nécessaires ;
- éviter les boucles et répétitions permanentes pour un état statique ;
- ne pas créer un acteur ou une timeline à chaque image ;
- éviter les effets shader coûteux pour une simple transition d'opacité ;
- interrompre ou nettoyer les transitions lorsque l'acteur quitte la scène ;
- ne pas animer chaque icône avec un décalage artificiel si cela ralentit l'accès aux applications ;
- préserver la réactivité des zones de clic et la navigation clavier ;
- tester sur une grille remplie et sur une machine aux performances modestes.

Une animation décorative ne doit jamais retarder une action utilisateur ni masquer une information d'état.

## 8. Diagnostic

Lorsqu'une animation ne fonctionne pas ou produit un résultat incohérent :

1. vérifier que l'acteur est encore vivant et attaché à la scène ;
2. vérifier que la propriété ciblée est animable ;
3. confirmer que la sauvegarde et la restauration de l'état d'accélération sont équilibrées ;
4. rechercher une autre transition portant sur la même propriété ;
5. vérifier si un gestionnaire de disposition ou une contrainte réécrit la géométrie ;
6. contrôler l'opacité, la visibilité, le clipping et l'ordre des acteurs ;
7. tester sans surcharge CSS ni effet graphique ;
8. comparer la grille et le Dash.

Les animations Clutter sont des transitions de propriétés d'acteurs. Une icône absente, mal résolue ou mal dimensionnée doit d'abord être diagnostiquée avec les mécanismes des chapitres 86 à 88.

## 9. Checklist de validation

- [ ] Le besoin relève bien d'une animation d'acteur et non d'une simple règle CSS.
- [ ] L'acteur ciblé est identifié dans le composant réel.
- [ ] Les propriétés animées sont disponibles et adaptées.
- [ ] La durée et le mode d'accélération restent sobres.
- [ ] Les états d'accélération sont sauvegardés puis restaurés.
- [ ] Les transitions explicites ont un nom stable et unique par acteur.
- [ ] Les transitions et signaux sont nettoyés au cycle de vie de l'extension.
- [ ] La grille et le Dash sont testés séparément.
- [ ] La disposition et les zones interactives restent correctes.
- [ ] Les performances restent acceptables avec de nombreuses icônes.
