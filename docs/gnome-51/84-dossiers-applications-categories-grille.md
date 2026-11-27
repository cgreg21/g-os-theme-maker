# GNOME Shell 51 : dossiers d’applications, catégories et organisation de la grille

Ce chapitre décrit l’organisation de la grille des applications : dossiers, catégories, listes explicites et ordre des icônes. Il complète le chapitre 81 sur le catalogue `Shell.App` et le chapitre 83 sur le Dash et les favoris.

## 1. Distinguer favoris, dossiers et disposition

GNOME Shell utilise plusieurs réglages indépendants :

- `org.gnome.shell favorite-apps` définit les applications favorites du Dash ;
- `org.gnome.desktop.app-folders folder-children` déclare les dossiers de la grille ;
- le schéma relocalisable `org.gnome.desktop.app-folders.folder` décrit chaque dossier ;
- `org.gnome.shell app-picker-layout` conserve des informations de disposition de la grille.

Un dossier de la grille n'est pas un favori et ne correspond pas à un répertoire du système de fichiers. Il s'agit d'une organisation logique des applications dans la vue Activités.

Avant de modifier ces réglages, sauvegardez leur état. Une modification de la grille ne doit pas écraser les favoris du Dash.

## 2. Sauvegarder la configuration

Exporter la configuration des dossiers :

```sh
dconf dump /org/gnome/desktop/app-folders/ > app-folders-backup.ini
```

Exporter la disposition de la grille :

```sh
gsettings get org.gnome.shell app-picker-layout
```

La commande précédente permet de conserver une copie textuelle de la valeur. Pour restaurer les dossiers depuis le fichier exporté :

```sh
dconf load /org/gnome/desktop/app-folders/ < app-folders-backup.ini
```

Conservez la sauvegarde en dehors du répertoire temporaire et vérifiez son contenu avant toute restauration. Une restauration remplace les valeurs du chemin concerné.

## 3. Inventorier les dossiers existants

La clé `folder-children` contient les identifiants des dossiers :

```sh
gsettings get org.gnome.desktop.app-folders folder-children
```

Les informations propres à un dossier sont stockées dans un schéma relocalisable. Pour le dossier `Utilities`, son chemin est :

```text
/org/gnome/desktop/app-folders/folders/Utilities/
```

Lister les clés du dossier :

```sh
gsettings list-keys org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Utilities/
```

Les clés usuelles sont :

- `name` : nom affiché ;
- `translate` : indique si le nom doit être recherché dans les traductions de fichiers `.directory` ;
- `categories` : catégories desktop utilisées pour peupler le dossier ;
- `apps` : identifiants desktop ajoutés explicitement ;
- `excluded-apps` : identifiants exclus des correspondances par catégorie.

Le nom du schéma et son chemin sont deux éléments différents. Le schéma relocalisable est le même pour tous les dossiers ; le chemin change selon l'identifiant.

## 4. Créer un dossier basé sur une catégorie

L'exemple suivant crée un dossier `Games` qui regroupe les applications de catégorie desktop `Game`.

Commencez par ajouter l'identifiant à la liste racine :

```sh
gsettings set org.gnome.desktop.app-folders folder-children "['Utilities', 'Sundry', 'Games']"
```

Cette commande est un exemple complet pour une configuration dont les dossiers existants sont précisément `Utilities` et `Sundry`. Ne la copiez pas telle quelle si votre liste est différente : elle remplacerait la liste entière.

Définissez ensuite le nom et la catégorie :

```sh
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Games/ name 'Games'
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Games/ translate false
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Games/ categories "['Game']"
```

Les applications dont le fichier desktop déclare la catégorie correspondante peuvent alors être regroupées dans ce dossier. La catégorie est une valeur de la clé `Categories` du fichier desktop, pas le nom traduit affiché dans l'interface.

Les catégories sont définies par la spécification Desktop Entry et les menus freedesktop. Vérifiez les fichiers réellement installés : tous les lanceurs ne déclarent pas les catégories attendues.

## 5. Créer un dossier avec une liste explicite

Pour maîtriser précisément le contenu, utilisez `apps` au lieu d'une règle de catégorie :

```sh
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Media/ name 'Multimédia'
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Media/ translate false
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Media/ apps "['org.gnome.Loupe.desktop', 'org.gnome.Showtime.desktop']"
```

L'identifiant attendu est le nom du fichier desktop, suffixe `.desktop` compris, sans son chemin complet. Il peut différer du nom du paquet ou de la commande de lancement.

Pour ajouter ce dossier, ajoutez également `Media` à `folder-children`, en préservant tous les identifiants déjà présents. La liste racine doit être mise à jour sans supprimer les dossiers de l'utilisateur.

## 6. Exclure une application d'une catégorie

Une application peut appartenir à une catégorie mais ne pas être souhaitée dans le dossier. Utilisez `excluded-apps` :

```sh
gsettings set org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Games/ excluded-apps "['org.example.Game.desktop']"
```

Cette exclusion concerne le classement automatique par catégorie. Pour un dossier construit uniquement avec `apps`, gérez plutôt la liste explicite.

Évitez de placer le même lanceur dans plusieurs dossiers : cela rend l'organisation difficile à comprendre et peut produire des résultats inattendus selon la configuration et la version du Shell.

## 7. Ordre des dossiers et des icônes

La clé `app-picker-layout` de `org.gnome.shell` décrit la disposition de la grille. Sa valeur est une structure GVariant imbriquée, et non une simple liste de noms desktop.

Consulter la valeur :

```sh
gsettings get org.gnome.shell app-picker-layout
```

Il est préférable de modifier l'ordre par glisser-déposer dans la grille GNOME. Le Shell met alors à jour la configuration cohérente avec les dossiers et les icônes. Évitez de fabriquer manuellement une valeur `aa{sv}` : une structure mal formée ou une référence de dossier obsolète peut désorganiser la grille.

Une remise à zéro de `app-picker-layout` peut faire recalculer la disposition, mais elle ne doit pas être présentée comme une opération sans perte. Sauvegardez la valeur avant de la réinitialiser et vérifiez le résultat dans une session de test.

## 8. Utiliser les catégories desktop correctement

Les catégories proviennent des fichiers `.desktop` et suivent la spécification freedesktop. Exemples fréquents :

- `Utility` pour les utilitaires ;
- `System` pour les outils système ;
- `Game` pour les jeux ;
- `Graphics` pour les applications graphiques ;
- `AudioVideo` pour les applications audio et vidéo ;
- `Development` pour les outils de développement.

Une application peut déclarer plusieurs catégories. Le dossier ne doit pas supposer qu'un lanceur appartient à une seule famille. Vérifiez le champ `Categories` dans le fichier desktop installé, en tenant compte des lanceurs fournis par les paquets natifs et les applications Flatpak.

La présence d'une catégorie dans un dossier ne garantit pas qu'une application sera affichée : l'entrée desktop doit être visible, valide et connue du catalogue du Shell.

## 9. Administration et extensions

Pour un parc administré, les paramètres dconf peuvent fournir une disposition par défaut et éventuellement verrouiller certaines clés. Le verrouillage est une politique système, pas une technique à employer dans une extension destinée aux utilisateurs.

Une extension devrait :

- gérer uniquement les identifiants de dossiers qui lui appartiennent ;
- préserver les autres dossiers et les listes déjà présentes ;
- sauvegarder les valeurs avant toute réorganisation ;
- ne pas réécrire les réglages à chaque activation ;
- ne pas modifier `app-picker-layout` sans nécessité explicite ;
- proposer une action de restauration si elle réorganise la grille ;
- éviter les classes internes de `AppDisplay` pour une simple opération de configuration.

Le schéma GSettings est une interface de configuration plus stable que les objets internes qui dessinent la grille. Les détails d'implémentation du Shell doivent être vérifiés dans la version 51 ciblée.

## 10. Vérifications pratiques

Dans une session de test GNOME Shell 51 :

1. Sauvegardez `/org/gnome/desktop/app-folders/` et `app-picker-layout`.
2. Relevez les identifiants présents dans `folder-children`.
3. Créez un dossier de test avec une catégorie connue.
4. Vérifiez que les applications attendues apparaissent.
5. Ajoutez une exclusion et vérifiez son effet.
6. Créez un dossier à liste explicite avec deux lanceurs installés.
7. Réorganisez un dossier depuis la grille et relisez les réglages.
8. Fermez puis rouvrez la vue Activités.
9. Restaurez la sauvegarde et vérifiez que les dossiers d'origine sont revenus.
10. Vérifiez que `favorite-apps` n'a pas été modifiée.

## 11. Checklist

- [ ] Les dossiers sont distingués des favoris du Dash.
- [ ] La configuration initiale est sauvegardée.
- [ ] Les identifiants de dossiers sont conservés.
- [ ] Le chemin relocalisable est correct pour chaque dossier.
- [ ] Les catégories correspondent aux champs `Categories` des fichiers desktop.
- [ ] Les identifiants de `apps` et `excluded-apps` sont des noms de fichiers desktop.
- [ ] L'ordre de la grille est modifié depuis l'interface lorsque c'est possible.
- [ ] Les extensions préservent les réglages qu'elles ne gèrent pas.
- [ ] La restauration a été testée.

## 12. Sources et limites

- [GNOME Wiki : App Folders](https://wiki.gnome.org/HowDoI/AppFolders) — schémas, chemins relocalisables et exemples GSettings ;
- [GNOME : vue d'ensemble du bureau et de la grille](https://help.gnome.org/gnome-help/shell-introduction.html) ;
- [GNOME : administration et gestion des réglages avec dconf](https://help.gnome.org/system-admin-guide/dconf.html) ;
- [freedesktop.org : Desktop Entry Specification](https://specifications.freedesktop.org/desktop-entry/latest/) — fichiers desktop et catégories ;
- [GNOME Shell 51 : Shell.AppSystem.lookup_app](https://gnome.pages.gitlab.gnome.org/gnome-shell/shell/method.AppSystem.lookup_app.html).

La documentation de configuration des dossiers est décrite par GNOME Wiki et GSettings. Les vues de la grille, leur ordre interne et leurs acteurs visuels ne sont pas une API publique stable. Les tests doivent être réalisés sur la version exacte du Shell prise en charge.
