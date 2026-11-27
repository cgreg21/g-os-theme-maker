# Documentation GNOME : périmètre et méthode de traduction intégrale

Ce chantier vise à constituer une documentation française complète de la plateforme GNOME. Il couvre les guides de développement, tutoriels, spécifications, références d'API et documentations propres aux bibliothèques et services. Il ne se limite donc pas à GNOME Shell, GTK et Libadwaita.

Cette page fixe le périmètre initial et la méthode de travail. Elle ne prétend pas remplacer les documentations amont ni constituer, à elle seule, leur traduction.

## Sources de référence

Les sources de travail sont les documentations publiées par les projets eux-mêmes :

- [Portail officiel GNOME Developer Documentation](https://developer.gnome.org/documentation/)
- [Vue d'ensemble des bibliothèques GNOME](https://developer.gnome.org/documentation/introduction/overview/libraries.html)
- [Composants de la plateforme GNOME](https://developer.gnome.org/components/)
- [Références API GTK et bibliothèques associées](https://docs.gtk.org/)
- [GNOME Human Interface Guidelines](https://developer.gnome.org/hig/)
- [GNOME Project Handbook](https://handbook.gnome.org/)

Le portail GNOME classe les contenus en présentation de la plateforme, recommandations, outils, tutoriels et spécifications. Les références API sont souvent publiées séparément par chaque projet. La traduction doit donc suivre les dépôts et versions amont, et pas seulement le portail central.

## Périmètre des bibliothèques

### Socle GLib

- **GLib** : types de données, collections, chaînes, fichiers, temps, processus, boucles principales et utilitaires.
- **GObject** : système de types, objets, interfaces, propriétés, signaux et mémoire.
- **GIO** : fichiers et flux, volumes, paramètres, réseau, D-Bus, tâches asynchrones et intégration système.
- **GModule** : chargement portable de modules dynamiques.
- **GIRepository et GObject Introspection** : métadonnées d'API et interopérabilité entre langages.

### Interface et rendu

- **GTK 4** et **GDK 4** : widgets, fenêtres, événements, entrées et intégration aux systèmes de fenêtrage.
- **GTK 3** et **GDK 3** : référence de compatibilité séparée, sans mélanger les API des deux générations.
- **GSK** : scène et rendu graphique de GTK.
- **Libadwaita** : composants et conventions d'interface GNOME.
- **Pango** et **PangoCairo** : mise en page, façonnage et rendu du texte.
- **Cairo** : dessin vectoriel 2D et surfaces de sortie.
- **Graphene** : types mathématiques utilisés pour la géométrie et le rendu.
- **GdkPixbuf**, **librsvg** et **Glycin** : chargement, décodage et rendu des images.

### Bibliothèques complémentaires

- **WebKitGTK** : intégration de contenu Web.
- **libsoup** : HTTP, sessions, cookies et communications réseau.
- **GStreamer** : audio, vidéo et pipelines multimédias.
- **JSON-GLib**, **libxml2** et **TinySPARQL** : formats de données, XML, JSON et données RDF.
- **libsecret** : stockage de secrets.
- **libportal** et les portails XDG : accès contrôlé aux fonctions du système depuis les applications sandboxées.
- **libpeas**, **libdex**, **libpanel**, **libspelling**, **libshumate**, **libgweather**, **libmanette**, **gtksourceview** et les autres composants répertoriés par GNOME Components.

### Bureau et services

- **GNOME Shell**, **Mutter** et **GJS** : environnement de bureau, compositeur, gestion des fenêtres et extensions JavaScript.
- Services GNOME : comptes, calendriers, contacts, notifications, recherche, secrets, paramètres et intégration système.
- Formats et interfaces interopérables : entrées desktop, thèmes d'icônes, répertoires XDG, D-Bus, GVariant, portails et protocoles associés.

### Langages et bindings

Les références C restent la base de nombreuses bibliothèques. Le chantier inclura aussi les documentations des bindings lorsqu'elles constituent une documentation amont distincte :

- **PyGObject** et les API Python ;
- **GJS** et les API JavaScript ;
- **gtkmm** et les interfaces C++ ;
- **Vala** et ses bindings ;
- bindings Rust et autres bindings maintenus par leurs projets respectifs.

Les exemples seront conservés dans leur langage d'origine. Les noms d'API, symboles, paramètres, propriétés, signaux, constantes et identifiants ne seront jamais traduits.

## Versions et compatibilité

La documentation de référence principale suit GNOME 51 pour le Shell et Mutter, GTK 4 pour les applications modernes et la version de Libadwaita explicitement indiquée dans chaque chapitre.

GTK 3 reste dans une partie de compatibilité dédiée. Les autres bibliothèques suivent une version stable identifiée au début de leur lot de traduction. Chaque page précisera la version amont, la date de consultation et, lorsque possible, le tag ou commit source.

Une API marquée obsolète ne sera pas présentée comme recommandée. Les changements entre versions seront signalés plutôt que fusionnés dans une référence artificiellement unique.

## Règles de traduction et de redistribution

La licence du code d'une bibliothèque ne suffit pas à déterminer celle de sa documentation. Les contenus peuvent avoir des licences distinctes, et les notices peuvent varier entre fichiers.

Avant de traduire un document, vérifier dans le dépôt amont :

1. le fichier `COPYING`, `LICENSE` ou les métadonnées SPDX du module ;
2. les notices de copyright et de licence propres aux fichiers documentaires ;
3. les règles de réutilisation des exemples de code, captures et illustrations ;
4. les obligations d'attribution, de conservation des notices et de partage à l'identique, lorsqu'elles s'appliquent.

Les licences et notices seront reproduites conformément à leurs conditions. Une traduction est une œuvre adaptée : elle ne sera pas publiée sous une licence supposée compatible sans vérification. Si la redistribution d'un texte n'est pas autorisée ou si sa licence reste incertaine, le contenu sera rédigé indépendamment à partir des API et faits techniques, sans reprendre la formulation protégée.

Chaque traduction conservera un lien vers la source amont, son auteur ou projet, sa version, sa licence et la date de traduction. Les modifications propres à cette documentation seront clairement distinguées du texte traduit.

## Méthode de traduction

Chaque lot suit le même cycle :

1. inventorier les pages amont et leurs liens internes ;
2. fixer une version et vérifier les licences ;
3. traduire toutes les sections, y compris avertissements, notes, paramètres, tableaux, exemples et références ;
4. conserver exactement les symboles et blocs de code ;
5. vérifier les liens, ancres, noms de fonctions et signatures ;
6. comparer le résultat avec la source pour repérer les sections omises ;
7. lancer les contrôles documentaires et publier les exports.

Les références API générées seront traitées comme un ensemble complet : types, classes, interfaces, structures, énumérations, champs, constantes, fonctions, méthodes, signaux et propriétés. La progression sera suivie par bibliothèque et par page, afin de ne pas confondre une introduction traduite avec une référence API intégrale.

## Ordre de réalisation

L'ordre retenu réduit les dépendances et permet de valider les bases avant les couches supérieures :

1. GLib, GObject, GIO, GModule et GObject Introspection ;
2. GTK 4, GDK, GSK, GTK 3 et ATK ;
3. Pango, Cairo, Graphene et bibliothèques d'images ;
4. Libadwaita et composants d'interface ;
5. Mutter, GNOME Shell et GJS ;
6. réseau, multimédia, stockage, sécurité et portails ;
7. bindings, outils, guides, spécifications et services GNOME ;
8. inventaire final des pages, liens et éléments restant à traduire.

Ce plan est évolutif : les composants officiels supplémentaires découverts dans le catalogue GNOME seront ajoutés à l'inventaire au lieu d'être ignorés.

## Suivi de complétude

Une bibliothèque ne sera déclarée intégralement traduite qu'après vérification de toutes les pages de sa documentation officielle pour la version ciblée. Le suivi distinguera les états suivants : inventorié, licence vérifiée, traduction en cours, traduction terminée, contrôle effectué.

La présence d'un lien vers une documentation amont ne vaut pas traduction. Les pages qui restent volontairement en anglais, les contenus tiers et les éléments impossibles à redistribuer seront identifiés explicitement.
