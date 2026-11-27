# Manuel de création et de personnalisation GNOME 51

Ce manuel accompagne un débutant depuis ses premières notions jusqu'à la création, la validation et la maintenance d'un thème GNOME. Il associe un parcours guidé, des ateliers, des références techniques, des exemples et des captures PNG locales.

Les cibles sont distinguées explicitement : GNOME Shell 51.0, GTK 3.24, GTK 4 et Libadwaita. Les applications Qt, Electron et Flatpak sont abordées pour expliquer les frontières de la thématisation. Les sélecteurs internes du Shell et les détails CSS des widgets peuvent changer : les sources de la version testée restent la référence.

## Documentation officielle de la plateforme GNOME

- [Inventaire initial GLib, GObject, GIO et GModule](inventaires/glib-gobject-gio-gmodule.md)
- [GI-DocGen : méthode d’inventaire exhaustif des API](102-gi-docgen-inventaire-api.md)
- [Compiler des applications GLib](103-glib-compilation-applications.md)
- [Écrire des applications avec GLib](104-glib-ecriture-applications.md)
- [Compiler GLib pour une autre architecture](105-glib-compilation-croisee.md)
- [Exécuter et déboguer des applications GLib](106-glib-execution-applications.md)
- [Compiler GLib](107-glib-compilation-bibliotheque.md)
- [Assistance et signalement des problèmes GLib](108-glib-support-bug-reports.md)
- [Chaînes de format GVariant](109-glib-gvariant-format-strings.md)
- [Format texte de GVariant](110-glib-gvariant-text-format.md)
- [Conversions de jeux de caractères dans GLib](111-glib-conversions-ensembles-caracteres.md)
- [Internationalisation de GLib](112-glib-internationalisation.md)

- [Roadmap de traduction exhaustive de la documentation GNOME](roadmap-traduction-integrale.md)
- [GLib 2.91 : boucle principale d’événements](91-glib-boucle-principale-evenements.md)
- [GLib : contextes principaux, threads et tâches asynchrones](92-glib-contextes-principaux-threads-taches.md)
- [GIO 2.91 : présentation générale](93-gio-presentation-generale.md)
- [GObject 2.91 : notions du système de types — première partie](94-gobject-systeme-types-partie-1.md)
- [GObject 2.91 : notions du système de types — deuxième partie](95-gobject-systeme-types-partie-2.md)
- [GObject 2.91 : classe de base, construction et gestion mémoire](96-gobject-classe-base-construction-gestion-memoire.md)
- [GObject 2.91 : propriétés, GParamSpec et notifications](97-gobject-proprietes-param-spec-notifications.md)
- [GObject 2.91 : closures et système de signaux](98-gobject-closures-systeme-signaux.md)
- [GObject 2.91 : API avancée des signaux et diagnostic](99-gobject-api-avancee-signaux-diagnostic.md)
- [GLib et GObject 2.91 : chargement dynamique avec GModule et GTypeModule](100-gmodule-chargement-dynamique-gtypemodule.md)
- [GLib 2.91 : structures de données et collections](101-glib-structures-donnees-collections.md)

- [Périmètre et méthode de traduction intégrale de la documentation GNOME](90-traduction-integrale-plateforme-gnome.md)

Ce chantier couvre les bibliothèques, services, bindings, guides, tutoriels, spécifications et références API de la plateforme. Les versions et licences sont vérifiées par projet avant chaque traduction.

## Comment lire ce manuel

Le manuel est organisé par objectifs plutôt que par une seule longue liste de chapitres.

- **Débuter** : comprendre les couches graphiques, installer un thème de test et apprendre les bases du CSS.
- **Pratiquer** : modifier un composant réel, observer son arbre CSS et valider le résultat.
- **Approfondir** : étudier les moteurs, les ressources, les extensions et les mécanismes système.
- **Consulter** : utiliser les inventaires et le glossaire comme références.

Les chapitres courts de synthèse introduisent un domaine. Lorsqu'un chapitre approfondi existe sur le même sujet, ce dernier contient les procédures détaillées et les exercices. Les chapitres de référence ne remplacent pas les ateliers.

### Comprendre la numérotation des fichiers

Les numéros présents dans les noms de fichiers sont des identifiants documentaires historiques, pas un ordre de lecture ni une numérotation continue. Plusieurs fichiers portant le même préfixe traitent de sujets distincts : par exemple, le chapitre `02-css-debutant` enseigne les bases du CSS, tandis que `02-gnome-shell` décrit l'architecture et les composants du Shell. Les numéros 35 et 36 ne correspondent actuellement à aucun chapitre ; leur absence ne signale pas un contenu manquant dans le parcours. Les liens et les rubriques de ce sommaire, et non les préfixes, définissent l'ordre de lecture.

Les chapitres 42 et 48 sont également complémentaires : le chapitre 42 traite des variables CSS, des requêtes de média et des variantes GTK 4.23 ; le chapitre 48 sert de référence comparative entre les propriétés CSS de GTK 4.23 et celles du moteur St de GNOME Shell.

## 1. Parcours débutant

1. [Bien démarrer](00-bien-demarrer.md)
2. [Architecture et périmètre de la personnalisation](01-architecture.md)
3. [Créer son premier thème complet](01-creer-premier-theme.md)
4. [Comprendre et écrire du CSS pour GNOME](02-css-debutant.md)
5. [Inspecter et diagnostiquer le CSS](12-inspection-et-diagnostic-css.md)
6. [Construire, installer et valider un thème](09-construction-validation.md)

Réalisez les exercices dans un dossier utilisateur de test. Ne remplacez pas les fichiers système et conservez toujours une méthode de retour arrière.

## 2. GNOME Shell : ateliers et composants

- [Atelier pratique : GNOME Shell 51](03-atelier-gnome-shell.md)
- [Panneau supérieur et indicateurs](13-panneau-superieur-shell.md)
- [Vue Activités, recherche et espaces de travail](14-vue-activites-overview.md)
- [Menus, réglages rapides, calendrier et notifications](15-menus-reglages-notifications.md)
- [Écran de verrouillage et GDM](16-ecran-verrouillage-gdm.md)
- [OSD, dialogues, Alt-Tab et capture d'écran](17-osd-dialogues-alt-tab-capture.md)
- [Clavier virtuel, IBus et accessibilité](18-clavier-ibus-accessibilite.md)
- [Composants Shell spécialisés](23-composants-shell-specialises.md)
- [Inventaire technique GNOME Shell 51](02-gnome-shell.md)
- [GNOME Shell 51.0 : inventaire pratique des sélecteurs du thème](43-inventaire-selecteurs-shell-51.md)
- [Catalogue pratique des composants](08-catalogue-pratique-composants.md)

Le Shell utilise St et Clutter, pas GTK. Pour un sélecteur, confirmez toujours le nœud et la classe dans GNOME Shell 51.0. Les noms internes ne sont pas une API stable.

## 3. GTK, Libadwaita et applications

- [Atelier pratique : GTK 3 et GTK 4](04-atelier-gtk.md)
- [Atelier pratique : Libadwaita](05-libadwaita.md)
- [Personnaliser les applications GNOME](11-applications-gnome.md)
- [GTK 3 en détail](19-gtk3-theming-detaille.md)
- [GTK 4 en détail](20-gtk4-theming-detaille.md)
- [Libadwaita en détail](21-libadwaita-theming-detaille.md)
- [CSS applicatif et ressources GResource](30-css-applications-gresource.md)
- [Applications Qt, Electron et environnements hybrides](38-applications-qt-electron.md)
- [Référence des widgets GTK et composants Libadwaita](03-gtk-libadwaita.md)
- [GTK 4.23 : variables CSS, requêtes de média et variantes d'interface](42-gtk-css-variables-requetes-media.md)
- [GTK 4.23 et Libadwaita 1.10 : nouveautés utiles à la thématisation](55-gtk423-libadwaita110-nouveautes-thematisation.md)
- [GTK 4.23 : arbres CSS, sélecteurs et états des widgets](56-gtk423-arbres-css-selecteurs-etats-widgets.md)
- [GTK 4.23 : inventaire des widgets et de leurs arbres CSS](57-gtk423-inventaire-widgets-arbres-css.md)
- [GTK Inspector : diagnostic CSS et tests visuels reproductibles](58-gtk-inspector-diagnostic-css-tests-visuels.md)
- [GTK 4.23 : automatisation des tests de thèmes](59-automatisation-tests-themes-gtk.md)
- [GNOME Shell 51 : tests automatisés du moteur CSS St](60-tests-automatises-theme-gnome-shell-st.md)
- [GNOME Shell 51 : tests de compatibilité des extensions et de leurs styles](61-tests-compatibilite-extensions-shell-51.md)
- [GNOME Shell 51 : tests de non-régression du cycle de vie des extensions](62-tests-non-regression-cycle-vie-extensions.md)
- [GNOME Shell 51 : tests de performance et de stabilité des extensions](63-tests-performance-stabilite-extensions.md)
- [GNOME Shell 51 : tests d’accessibilité et de qualité d’usage des extensions](64-tests-accessibilite-extensions-shell.md)
- [GNOME Shell 51 : sécurité et robustesse des extensions](65-securite-robustesse-extensions-shell.md)
- [GNOME Shell 51 : audit final et publication des extensions](66-audit-publication-extensions-shell.md)
- [GNOME Shell 51 : maintenance, migrations et gestion des versions des extensions](67-maintenance-migrations-versions-extensions.md)
- [GNOME Shell 51 : diagnostic, débogage et performances des extensions](68-diagnostic-debugging-performances-extensions.md)
- [GNOME Shell 51 : accessibilité, traductions et internationalisation des extensions](69-accessibilite-traductions-internationalisation.md)
- [GNOME Shell 51 : changements d'API et portage des extensions](70-api-changements-portage-extensions-shell-51.md)

GTK 3, GTK 4 et Libadwaita ne sont pas interchangeables. Une application peut charger ses propres styles ou dessiner certains composants sans exposer de sélecteur utilisable par un thème global.

## 4. Ressources visuelles et rendu

- [Premiers pas avec les icônes, curseurs, polices et fonds](06-icones-curseurs-polices-fonds.md)
- [Créer et organiser les ressources d'un thème](22-ressources-icones-curseurs-polices-fonds-sons.md)
- [Thèmes d'icônes Freedesktop](32-themes-icones-freedesktop-detail.md)
- [Thèmes de curseurs Xcursor](33-themes-curseurs-xcursor-detail.md)
- [Fontconfig et typographie](34-fontconfig-typographie-detail.md)
- [Couleurs, profils d'écran et fidélité du rendu](31-couleurs-profils-ecrans-rendu.md)
- [Référence des ressources visuelles](06-ressources-visuelles.md)

## 5. Configuration, extensions et session

- [Paramètres GNOME, GSettings et dconf](05-parametres-gnome.md)
- [Installation, paramètres et dépannage](07-parametres-installation-diagnostic.md)
- [Extensions, Mutter, GDM et session](07-extensions-mutter-gdm.md)
- [Mutter, fenêtres, décorations et écrans](24-mutter-fenetres-decorations-ecrans.md)
- [Mutter 51 : réglages, fenêtres et diagnostic avancé](44-mutter-reglages-fenetres-diagnostic.md)
- [Décorations CSD et SSD : Wayland, X11 et Xwayland](45-decorations-csd-ssd-wayland-x11.md)
- [Développer une extension GNOME Shell 51](29-developper-extension-shell.md)
- [Thématisation des extensions GNOME Shell](39-thematisation-extensions-shell.md)
- [GNOME Shell 51 : indicateurs, menus et réglages rapides des extensions](71-indicateurs-menus-reglages-rapides-extensions.md)
- [GNOME Shell 51 : D-Bus, services et communication interprocessus](72-dbus-services-communication-interprocessus-extensions.md)
- [GNOME Shell 51 : fournisseurs de recherche et intégration de la vue Activités](73-fournisseurs-recherche-vue-activites-extensions.md)
- [GNOME Shell 51 : conception des préférences GTK 4 et Libadwaita](74-conception-preferences-gtk4-libadwaita.md)
- [GNOME Shell 51 : raccourcis clavier et keybindings des extensions](75-raccourcis-clavier-keybindings-extensions.md)
- [GNOME Shell 51 : gestes, contrôleurs d'événements et interactions tactiles](76-gestes-controleurs-evenements-interactions-tactiles.md)
- [GNOME Shell 51 : gestion des fenêtres et espaces de travail dans les extensions](77-gestion-fenetres-espaces-travail-extensions.md)
- [GNOME Shell 51 : moniteurs, géométrie et changements d'affichage](78-moniteurs-geometrie-changements-affichage-extensions.md)
- [GNOME Shell 51 : notifications et intégration au centre de notifications](79-notifications-message-tray-centre-notifications-extensions.md)
- [GNOME Shell 51 : modes de session et écran verrouillé](80-modes-session-ecran-verrouille-extensions.md)
- [GNOME Shell 51 : catalogue des applications, activation et suivi des fenêtres](81-catalogue-applications-activation-suivi-fenetres.md)
- [GNOME Shell 51 : actions desktop, actions D-Bus et menus contextuels](82-actions-desktop-dbus-menus-contextuels-lanceurs.md)
- [GNOME Shell 51 : Dash, applications favorites et lanceurs dans la vue Activités](83-dash-favoris-lanceurs-vue-activites.md)
- [GNOME Shell 51 : dossiers d’applications, catégories et organisation de la grille](84-dossiers-applications-categories-grille.md)
- [GNOME Shell 51 : fichiers desktop, visibilité et découverte des applications](85-fichiers-desktop-visibilite-decouverte-applications.md)
- [GNOME Shell 51 : thèmes d’icônes, résolution et rendu dans le Shell](86-themes-icones-resolution-rendu-shell.md)
- [GNOME Shell 51 : icônes symboliques, couleurs, contraste et états visuels](87-icones-symboliques-couleurs-contraste-etats.md)
- [GNOME Shell 51 : icônes d’applications, emblèmes et badges](88-icones-applications-emblemes-badges.md)
- [GNOME Shell 51 : animations, transitions et effets visuels des icônes](89-animations-transitions-effets-icones.md)
- [Thèmes GNOME et applications Flatpak](37-flatpak-themes-sandbox.md)
- [Accessibilité, mouvement, langue et densité](08-accessibilite.md)

Les paramètres GSettings ne sont pas des propriétés CSS. Les extensions peuvent ajouter leurs propres acteurs et feuilles de style. GDM et les décorations système sont des cibles distinctes du thème utilisateur.

Pour les extensions, suivez un ordre progressif : le chapitre 07 présente leur rôle, leur cycle de vie et leur diagnostic ; le chapitre 29 détaille le développement d'une extension complète ; le chapitre 39 traite spécifiquement de la thématisation des extensions existantes. Les chapitres 61 à 64 complètent ce parcours par les tests de compatibilité, de cycle de vie, de performance, de stabilité et d’accessibilité.

## 6. Effets visuels avancés et rendu

- [Effets visuels avancés : flou, transparence, ombres et animations](51-effets-visuels-avances.md)
- [Architecture de rendu avancée : GSK, Clutter, shaders et GPU](52-architecture-rendu-shaders-gsk-clutter.md)
- [Atelier pratique : créer des effets GPU pour GNOME Shell 51](53-atelier-pratique-shaders-clutter.md)
- [Atelier avancé : verre dépoli, distorsion et rendu CRT](54-atelier-effets-verre-depoli-distortion-crt.md)

Ce chapitre distingue les effets CSS des effets de rendu Clutter et des fonctions du compositeur Mutter. Un effet disponible dans GTK n'est pas automatiquement disponible dans GNOME Shell.

## 7. Construire et maintenir un thème

- [Comprendre les moteurs CSS et leurs cascades](26-comprendre-moteurs-css-gnome.md)
- [Construire un thème Shell depuis les sources SCSS](27-construire-theme-shell-scss.md)
- [Moteur CSS St : cascade, sélecteurs et diagnostic](46-moteur-css-st-cascade-diagnostic.md)
- [Référence des propriétés CSS St 51](47-reference-proprietes-css-st-51.md)
- [Référence CSS GTK 4.23 et comparaison avec St](48-reference-css-gtk-423-comparaison-st.md)
- [Référence CSS GTK 3.24](49-reference-css-gtk3-324.md)
- [Référence Libadwaita 1.10 : variables et classes de style](50-reference-libadwaita-110.md)
- [Créer, installer et publier un thème](25-creer-installer-publier-theme.md)
- [Tests visuels, régressions et maintenance](28-tests-visuels-regression-maintenance.md)

Un thème doit être testé séparément sur chaque moteur qu'il annonce prendre en charge. Un CSS accepté par le parseur n'est pas une preuve que le sélecteur correspond ou que le rendu est correct.

## 8. Références techniques

- [Architecture et périmètre](01-architecture.md)
- [Inventaire GNOME Shell 51](02-gnome-shell.md)
- [GTK 3, GTK 4 et Libadwaita](03-gtk-libadwaita.md)
- [Référence CSS et compatibilité](04-reference-css.md)
- [GSettings et dconf](05-parametres-gnome.md)
- [Ressources visuelles](06-ressources-visuelles.md)
- [Extensions, Mutter, GDM et session](07-extensions-mutter-gdm.md)
- [Accessibilité et variantes](08-accessibilite.md)
- [Construction, installation et validation](09-construction-validation.md)
- [Sources officielles et inventaire](10-sources-et-inventaire.md)
- [Glossaire technique](40-glossaire-technique.md)
- [Cible de versions et compatibilité GNOME 51](41-versions-compatibilite.md)

## 9. Captures de GNOME standard

Les images suivantes sont des captures PNG locales copiées depuis le dépôt officiel [GNOME User Documentation, branche gnome-51](https://github.com/GNOME/gnome-user-docs/tree/gnome-51/gnome-help/C/figures). Leur provenance et leur licence sont décrites dans [le dossier des images](images/README.md). Elles illustrent l'interface standard et ne garantissent pas la présence d'un sélecteur CSS particulier.

- ![Barre supérieure GNOME](images/official/shell-top-bar.png)
- ![Lanceur et vue Activités](images/official/shell-activities-dash.png)
- ![Calendrier, rendez-vous et notifications](images/official/shell-appts.png)
- ![Menu système et réglages rapides](images/official/shell-exit.png)
- ![Espaces de travail](images/official/shell-workspaces.png)
- ![Outil de capture d’écran](images/official/screenshot-tool.png)
- ![Vue des fichiers et icônes](images/official/nautilus-icons.png)
- ![Sélecteur de méthode de saisie](images/official/input-methods-switcher.png)
- ![Ordre des résultats de recherche](images/official/search-results-order.png)
- ![Paramètres de gestion des couleurs](images/official/color-display.png)
- ![Espace colorimétrique](images/official/color-space.png)

## 10. Périmètre et limites

Le manuel couvre les familles de composants natifs documentées pour GNOME Shell 51, GTK 3, GTK 4 et Libadwaita, ainsi que les ressources visuelles, paramètres GNOME, extensions et principales frontières avec les autres moteurs.

Il ne peut pas garantir la modification de chaque widget personnalisé de chaque application tierce. Certains composants sont dessinés par l'application, contrôlés par le compositeur ou protégés dans un contexte système. Ces limites sont indiquées afin de ne pas présenter une prise en charge inexistante comme une fonctionnalité du thème.

## 11. Formats exportés

Le PDF et l'EPUB sont générés à partir des chapitres Markdown et des captures locales. Le script d'export vérifie la présence des sources déclarées. La CI vérifie également l'intégration des chapitres, les images locales et les règles de formatage.
