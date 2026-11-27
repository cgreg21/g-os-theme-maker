# Roadmap de traduction exhaustive de la documentation GNOME

## Objectif

Construire une documentation française de référence à partir des documentations officielles GNOME, bibliothèque par bibliothèque et page par page. Le projet couvre les guides, tutoriels, concepts, spécifications et références API, sans confondre traduction, synthèse et documentation originale.

Cette roadmap définit la méthode et les critères de progression. Elle ne prétend pas que les pages non encore inventoriées ou traduites le sont déjà.

## État initial

Les chapitres 90 à 101 du manuel existant constituent un socle documentaire hétérogène : cadrage, guides techniques, synthèses et traductions de sections précises. Ils restent utiles, mais **ne sont pas comptabilisés comme une traduction intégrale des documentations des bibliothèques**.

Au démarrage de cette roadmap :

- GLib, GObject, GIO et GModule disposent de plusieurs chapitres français ciblés.
- GTK 3, GTK 4, GDK, GSK, Pango, Cairo et libadwaita disposent de contenus de thématisation ou d'explications, mais pas d'une traduction exhaustive page par page.
- GNOME Shell 51 dispose d'un manuel technique de personnalisation et d'extension ; cela ne constitue pas la traduction complète de sa documentation développeur.
- L'inventaire exhaustif des pages sources, leur version, leur licence et leur état de traduction reste à établir.

## Périmètre documentaire

Le périmètre est organisé en ensembles cohérents. Les dépendances sont documentées, mais chaque projet conserve sa propre version et sa propre licence.

### Fondations GLib

- GLib : utilitaires, structures de données, chaînes, mémoire, Unicode, fichiers, processus, threads, boucles d'événements et tests.
- GObject : système de types, objets, classes, interfaces, propriétés, valeurs, signaux, closures, références et introspection.
- GIO : fichiers, flux, VFS, applications, paramètres, réseau, D-Bus, tâches asynchrones et sécurité.
- GModule : chargement dynamique et modules.
- GObject Introspection : annotations, métadonnées et génération des bindings.

### Interface graphique

- GTK 4 : concepts, démarrage, widgets, modèles, rendu, CSS, accessibilité, impression, événements, migration et API.
- GTK 3 : documentation et API conservées dans une section de compatibilité séparée.
- GDK et GSK : fenêtres, surfaces, événements, rendu, nœuds, pipelines et backend.
- libadwaita : conventions adaptatives, fenêtres, dialogues, widgets, styles, animations et API.

### Texte, dessin et rendu

- Pango : mise en forme, polices, langues, scripts, mise en page et API.
- Cairo : surfaces, contextes, chemins, motifs, transformations et formats.
- Graphene : vecteurs, matrices, rectangles, volumes et géométrie.
- Graphene et les autres dépendances graphiques sont suivies séparément lorsqu'elles possèdent leur propre documentation.

### Shell et plateforme GNOME

- GNOME Shell 51 : architecture, composants, extensions, API, services et conventions.
- Mutter : compositeur, gestion des fenêtres, affichage, Wayland, X11 et API.
- GNOME Settings Daemon, services de session et interfaces D-Bus documentées.
- GNOME Human Interface Guidelines : principes, composants et recommandations d'interface.
- Applications et bibliothèques GNOME complémentaires, ajoutées après inventaire de leurs sources officielles.

### Bibliothèques complémentaires

L'inventaire évaluera notamment libsoup, JSON-GLib, libsecret, GStreamer, Tracker, libxml2 et les bibliothèques utilisées par les applications GNOME. Une bibliothèque n'est intégrée au périmètre de traduction qu'après vérification de sa documentation officielle, de sa version et de ses conditions de redistribution.

## Phases de réalisation

### Phase 1 — Inventaire exhaustif des sources

Pour chaque projet :

1. Identifier le dépôt officiel et le site de documentation.
2. Fixer la version cible réellement utilisée par GNOME 51, sans mélanger les versions.
3. Recenser toutes les pages de guides, tutoriels, concepts, spécifications et API.
4. Relever les pages obsolètes, dépréciées, supprimées ou spécifiques à une plateforme.
5. Vérifier la licence de la documentation et les conditions applicables aux exemples et images.
6. Attribuer à chaque page un identifiant stable et une URL source.

Livrable : un inventaire maintenu dans le dépôt, avec une entrée par page source. Aucun pourcentage global ne sera annoncé avant l'existence de cet inventaire.

### Phase 2 — Structure française

Créer une arborescence par bibliothèque, par exemple :

- `docs/traductions/glib/`
- `docs/traductions/gobject/`
- `docs/traductions/gio/`
- `docs/traductions/gtk4/`
- `docs/traductions/gtk3/`
- `docs/traductions/gdk/`
- `docs/traductions/gsk/`
- `docs/traductions/libadwaita/`
- `docs/traductions/pango/`
- `docs/traductions/cairo/`
- `docs/traductions/gnome-shell/`

Chaque ensemble possède son index, son inventaire et ses pages traduites. Les chapitres pédagogiques existants restent dans le manuel actuel et sont clairement distingués des traductions.

### Phase 3 — Traduction page par page

Pour chaque page source :

1. Traduire tout le contenu éditorial, y compris les avertissements, notes, paramètres, exemples et légendes.
2. Conserver à l'identique les noms de symboles API, signatures, constantes, commandes, noms de fichiers et identifiants.
3. Adapter la prose et les explications en français sans modifier le comportement décrit.
4. Préserver les liens internes et les références croisées.
5. Indiquer l'URL source, la version, la date de synchronisation et la licence.
6. Marquer explicitement les parties volontairement omises ou non redistribuables.

Une page ne passe à l'état « traduite » qu'après comparaison avec l'intégralité de la page source. Une page partielle porte l'état « en cours » et précise les sections restantes.

### Phase 4 — Révision technique et linguistique

- Vérifier les signatures API et les noms de symboles.
- Comparer les exemples avec la version documentée.
- Vérifier les liens, ancres, images et références.
- Contrôler les termes techniques avec un glossaire commun.
- Relire les traductions pour éviter les contresens et les faux amis.
- Faire une passe KISS sur les scripts et l'organisation documentaire.

### Phase 5 — Automatisation et publication

Ajouter progressivement des contrôles automatiques pour :

- détecter les pages inventoriées sans fichier français ;
- détecter les traductions déclarées terminées sans source ni version ;
- vérifier les liens locaux, les ancres et les fichiers médias ;
- vérifier la cohérence des index et des exports ;
- produire les PDF et EPUB par bibliothèque, puis un recueil global ;
- publier les formats uniquement après validation complète.

Les contrôles automatiques complètent la comparaison éditoriale ; ils ne prétendent pas mesurer seuls la fidélité d'une traduction.

## États de suivi

Chaque page de l'inventaire utilise un seul état :

- **À inventorier** : la page source n'a pas encore été décrite.
- **Inventoriée** : URL, version et licence vérifiées.
- **À traduire** : périmètre validé, traduction non commencée.
- **En cours** : traduction partielle, sections restantes identifiées.
- **À relire** : traduction complète, vérification technique ou linguistique restante.
- **Traduit** : page complète comparée à sa source et contrôlée.
- **Bloqué** : licence, source inaccessible ou difficulté technique documentée.
- **Obsolète** : page remplacée ou retirée ; historique conservé.

Les synthèses et tutoriels sont étiquetés comme tels et ne font pas progresser le compteur de traductions intégrales.

## Règles de version et de licence

- Ne jamais fusionner silencieusement le contenu de plusieurs versions.
- Enregistrer la version exacte de chaque source.
- Vérifier les fichiers de licence et les notices de copyright au niveau du projet et, si nécessaire, du fichier.
- Ne redistribuer une traduction complète que lorsque la licence l'autorise et que les obligations de conservation des notices sont respectées.
- Lorsqu'une redistribution intégrale n'est pas autorisée, fournir un résumé original en français et un lien vers la source, sans présenter ce résumé comme une traduction.
- Respecter les licences distinctes des images, captures et exemples.

## Ordre de priorité

1. Terminer l'inventaire GLib, GObject, GIO et GModule, déjà amorcé dans les chapitres existants.
2. Traduire les pages GLib fondamentales, puis les références GObject et GIO.
3. Inventorier et traduire GTK 4, GDK et GSK.
4. Traiter libadwaita, Pango, Cairo et Graphene.
5. Traiter GNOME Shell 51, Mutter et les services de session.
6. Ajouter GTK 3 comme corpus historique/compatibilité.
7. Étendre aux bibliothèques et guides GNOME complémentaires après audit des sources et licences.

## Critère d'achèvement

Le projet ne sera annoncé comme intégral que lorsque chaque page incluse dans le périmètre aura un état explicite, que toutes les pages redistribuables auront une traduction complète relue, que les pages bloquées ou non redistribuables seront signalées, et que les index et exports refléteront exactement cet état.

Le nombre de chapitres rédigés n'est pas un indicateur suffisant. La mesure de progression est le nombre de pages sources inventoriées et le nombre de pages entièrement traduites et vérifiées, rapportés au total de pages du périmètre fixé.
