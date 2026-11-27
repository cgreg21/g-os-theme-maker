# GTK Inspector : diagnostic CSS et tests visuels reproductibles

Ce chapitre transforme les observations des chapitres 56 et 57 en une méthode de validation. L'objectif est de savoir si une règle CSS est correctement analysée, si elle atteint le bon nœud, si elle produit le rendu attendu et si elle reste correcte dans les états importants de l'interface.

Un diagnostic doit distinguer quatre problèmes :
1. **Erreur de syntaxe** : GTK ne peut pas analyser une règle.
2. **Sélecteur sans correspondance** : la règle est valide, mais ne cible aucun nœud.
3. **Cascade inattendue** : la règle correspond, mais une autre déclaration gagne.
4. **Rendu inattendu** : la cascade est correcte, mais la géométrie, le moteur ou l'environnement produit un résultat différent.

Un test visuel ne remplace pas l'inspection de la cascade ; un CSS qui se charge sans erreur n'est pas nécessairement correct.

## 1. Ouvrir GTK Inspector

GTK Inspector est l'outil interactif intégré à GTK. Il permet d'explorer les objets et widgets, de consulter les nœuds CSS et leurs propriétés, de charger des règles CSS à la volée, d'agrandir un widget et d'enregistrer le pipeline de rendu.

Pour l'ouvrir dans une application GTK :

    GTK_DEBUG=interactive mon-application

Ou, si les raccourcis sont activés, utiliser Ctrl + Maj + I ou Ctrl + Maj + D dans l'application.

Pour activer le raccourci si la distribution l'a désactivé :

    gsettings set org.gtk.Settings.Debug enable-inspector-keybinding true

Cette option modifie le réglage de débogage de la session utilisateur. Elle n'est pas nécessaire si l'application est lancée avec GTK_DEBUG=interactive.

Pour désactiver le raccourci ensuite :

    gsettings set org.gtk.Settings.Debug enable-inspector-keybinding false

N'activez pas l'inspecteur dans une application destinée à des utilisateurs finaux sans raison : il s'agit d'un outil de développement et de diagnostic.

## 2. Explorer les pages utiles

### Objects

La page Objects montre la hiérarchie des objets, widgets, enfants, contrôleurs d'événements et gestionnaires de layout. Le pointeur de sélection permet de choisir directement un élément de l'interface.

À relever pour chaque cible :
- type réel du widget ;
- identifiant GtkBuilder, s'il existe ;
- ancêtres et enfants ;
- état courant et propriétés ;
- géométrie et taille allouée ;
- rôle et informations d'accessibilité.

Un widget visuellement simple peut être composé de plusieurs nœuds CSS. L'objet sélectionné et le nœud qui reçoit la règle ne sont donc pas nécessairement le même élément.

### CSS

La page CSS permet de charger temporairement des règles et de les appliquer immédiatement. Utilisez-la pour vérifier une hypothèse sans modifier le thème sur disque.

Procédure :
1. Copier un sélecteur minimal depuis l'arbre CSS.
2. Ajouter une propriété de diagnostic très visible.
3. Vérifier que seul le composant visé change.
4. Retirer la propriété de diagnostic.
5. Tester les états voisins.
6. Reporter uniquement la règle finale dans le fichier de thème.

Exemple temporaire :

    /* Règle de diagnostic : ne pas conserver */
    button.suggested-action {
      outline: 3px solid magenta;
    }

Si rien ne change, ne commencez pas par augmenter la spécificité. Vérifiez d'abord le nœud sélectionné, ses classes, l'état actif et la feuille de style réellement chargée.

### Global

La page Global donne des informations sur la version et la configuration de GTK, l'application et certains chemins de ressources. Utilisez-la pour confirmer le contexte avant de comparer deux captures.

### Recorder

Le Recorder enregistre le pipeline de rendu GTK et permet d'inspecter les render nodes, leur état et leur contenu. L'enregistrement peut être conservé pour documenter un problème graphique ou accompagner un rapport de bug.

Le Recorder n'est pas un test de pixel ni un validateur CSS : il aide à comprendre comment GTK construit le rendu.

### Adwaita

Une application utilisant Libadwaita peut exposer une page Adwaita supplémentaire dans l'inspecteur. Elle permet de tester des paramètres propres à cette bibliothèque. Ces contrôles ne doivent pas être confondus avec les propriétés du moteur CSS GTK générique.

## 3. Diagnostiquer une règle CSS dans le bon ordre

Suivez cet ordre afin de ne pas masquer un problème de cible par une règle de plus en plus spécifique.

1. Confirmer le processus et sa version GTK.
2. Confirmer que le fichier CSS est effectivement chargé.
3. Vérifier que le parseur ne signale pas d'erreur.
4. Sélectionner le widget et lire son arbre CSS.
5. Vérifier le nom du nœud et ses classes.
6. Vérifier les pseudo-classes et états actifs.
7. Examiner les déclarations gagnantes et leur provenance dans Inspector.
8. Réduire la règle à un sélecteur local.
9. Tester le rendu dans plusieurs tailles et états.

### Signes typiques

- **Aucun effet** : fichier non chargé, sélecteur sans correspondance, propriété inconnue ou déclaration écrasée.
- **Trop d'éléments changent** : sélecteur trop général ou classe partagée.
- **Effet seulement au survol** : règle liée à un état, ou état différent entre les tests.
- **Effet uniquement dans une application** : CSS applicatif, ressource GResource, version GTK ou Libadwaita différente.
- **Différence entre deux machines** : moteur GSK, backend graphique, échelle, polices, thème d'icônes ou environnement différent.

## 4. Journaliser les erreurs du parseur

Pour une application que vous développez, connectez le signal parsing-error de GtkCssProvider. Il fournit la section source et l'erreur. Cet exemple minimal illustre le principe :

    #include <gtk/gtk.h>

    static void
    on_css_parsing_error (GtkCssProvider *provider,
                          GtkCssSection  *section,
                          const GError   *error,
                          gpointer        user_data)
    {
      g_warning ("CSS invalide : %s", error->message);
    }

    static void
    load_debug_css (GtkWidget *widget,
                    const char *path)
    {
      GtkCssProvider *provider = gtk_css_provider_new ();

      g_signal_connect (provider,
                        "parsing-error",
                        G_CALLBACK (on_css_parsing_error),
                        NULL);

      gtk_css_provider_load_from_path (provider, path);

      gtk_style_context_add_provider_for_display (
        gtk_widget_get_display (widget),
        GTK_STYLE_PROVIDER (provider),
        GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);

      g_object_unref (provider);
    }

Ce code est un exemple d'intégration dans une application GTK 4 ; adaptez le cycle de vie du provider à l'application réelle. Pour un thème externe, préférez d'abord Inspector et les journaux de l'application plutôt que de développer un programme de validation ad hoc.

Les erreurs de parsing sont distinctes des sélecteurs qui ne correspondent à aucun nœud. Un parseur ne peut pas garantir qu'un sélecteur décrit le widget que vous vouliez styliser.

## 5. Options de diagnostic GTK

GTK_DEBUG accepte plusieurs options de débogage. Leur disponibilité peut dépendre de la version et de la configuration de compilation de GTK. Consultez la documentation de la version installée avant de bâtir un script autour d'une option.

    # Ouvrir l'inspecteur interactif
    GTK_DEBUG=interactive mon-application

    # Tracer certains aspects de GtkBuilder
    GTK_DEBUG=builder-trace mon-application

    # Afficher les informations de layout
    GTK_DEBUG=layout mon-application

    # Afficher les informations d'accessibilité
    GTK_DEBUG=accessibility mon-application

Les options peuvent être combinées avec une liste séparée par des virgules si la version GTK le permet. Ne définissez pas GTK_DEBUG=all dans les tests ordinaires : le volume de sortie et les effets sur l'exécution rendent les résultats difficiles à exploiter.

GTK_DEBUG est un mécanisme de diagnostic, pas une configuration permanente du thème. Les variables de débogage ne sont pas garanties comme API stable pour les applications finales.

## 6. Examiner le rendu GSK

GTK 4 utilise GSK pour construire et rendre les scènes. Pour diagnostiquer un problème de rendu, certaines versions proposent des options via GSK_DEBUG.

    # Informations détaillées sur le renderer
    GSK_DEBUG=renderer mon-application

    # Tracer les shaders
    GSK_DEBUG=shaders mon-application

    # Afficher des informations de cache
    GSK_DEBUG=cache mon-application

    # Forcer un redessin complet
    GSK_DEBUG=full-redraw mon-application

Vérifiez les options reconnues par la version GTK/GSK installée : les possibilités varient. Un diagnostic GSK est utile pour les problèmes de rendu, de cache ou de backend ; il ne remplace pas l'inspection CSS.

Pour comparer deux environnements, consignez également le renderer et le backend utilisés. Un rendu Cairo et un rendu Vulkan/OpenGL peuvent présenter des différences d'anticrénelage ou de rasterisation sans que le CSS soit différent.

## 7. Construire un cas de test reproductible

Un test visuel exploitable doit fixer autant de variables que possible :
- version de GTK et de Libadwaita ;
- version de l'application et commit testé ;
- thème et CSS applicatif chargés ;
- taille de fenêtre et facteur d'échelle ;
- langue, direction du texte et polices disponibles ;
- renderer GSK et backend GDK ;
- état du widget : repos, survol, focus, actif, désactivé, sélectionné ;
- contenu affiché et données de test.

Ne mélangez pas dans une même comparaison une mise à jour GTK, une nouvelle police et un changement CSS. Changez une seule variable à la fois.

### Matrice d'états à couvrir

Pour un bouton, testez au minimum :
- repos ;
- survol ;
- focus clavier ;
- activation ;
- désactivé ;
- action destructive ou recommandée si ces variantes sont utilisées.

Pour un champ de saisie :
- vide ;
- texte saisi ;
- focus ;
- lecture seule ;
- erreur et avertissement si l'application les utilise ;
- icône latérale présente et absente.

Pour une liste :
- ligne normale ;
- ligne survolée ;
- ligne sélectionnée ;
- liste vide ;
- défilement ;
- sélection multiple si elle existe.

Ajoutez les états spécifiques à chaque composant : popup ouvert, menu déroulant, barre de défilement visible, RTL, contraste élevé et réduction des animations.

## 8. Captures et comparaison visuelle

Les captures doivent être prises avec une fenêtre à taille fixe et un contenu déterministe. Évitez les horodatages, animations en cours, curseurs clignotants, notifications et données aléatoires.

Une comparaison pixel par pixel est utile pour détecter un changement, mais elle peut être trop stricte entre des machines différentes. L'anticrénelage, les versions de polices et les backends graphiques peuvent créer du bruit.

Une approche raisonnable comporte trois niveaux :
1. comparaison exacte dans un environnement CI figé ;
2. comparaison avec une tolérance de pixels ou de différence ;
3. revue humaine pour les changements de composition, de lisibilité et d'accessibilité.

Exemple de comparaison avec ImageMagick :

    compare -metric AE reference.png actual.png diff.png

La métrique AE compte les pixels différents. Elle ne mesure pas leur importance perceptuelle. Une différence d'un pixel dans une grande zone uniforme et un déplacement de texte peuvent avoir des impacts très différents.

Exemple de seuil explicite :

    DIFF_PIXELS=$(compare -metric AE reference.png actual.png diff.png 2>&1 || true)
    echo "Pixels différents : $DIFF_PIXELS"

Ne faites pas de cette sortie une validation automatique sans définir un seuil, une résolution constante et une politique de mise à jour des références. Le code de sortie d'ImageMagick peut signaler une différence même lorsque la comparaison a correctement produit son image.

## 9. Exécuter des tests GTK en CI sans écran physique

Pour les tests qui ouvrent une fenêtre GTK sous Linux, un serveur X virtuel peut fournir un affichage contrôlé. Exemple de lancement :

    xvfb-run -a env \
      GDK_BACKEND=x11 \
      GSK_RENDERER=cairo \
      GTK_A11Y=none \
      ./tests/run-gtk-tests

Cette configuration est un point de départ pour les tests automatisés compatibles X11. Elle ne reproduit pas exactement une session GNOME Wayland sur une carte graphique réelle.

Installez les paquets de développement correspondant à la cible testée. Exemple Debian/Ubuntu :

    sudo apt-get update
    sudo apt-get install -y --no-install-recommends \
      build-essential pkg-config libgtk-4-dev xvfb

Ne prétendez pas tester Libadwaita si ses dépendances et la bibliothèque correspondante ne sont pas installées. Ne considérez pas un test sous Xvfb comme une validation de Mutter, des décorations serveur ou des effets GPU.

## 10. Exemple de job GitHub Actions

Ce job générique montre comment compiler et exécuter un test GTK sous Xvfb. Adaptez le nom de la cible à votre dépôt :

    name: GTK tests

    on:
      pull_request:
      push:

    jobs:
      gtk-tests:
        runs-on: ubuntu-latest
        steps:
          - uses: actions/checkout@v4

          - name: Install GTK test dependencies
            run: |
              sudo apt-get update
              sudo apt-get install -y --no-install-recommends \
                build-essential pkg-config libgtk-4-dev xvfb

          - name: Build
            run: make

          - name: Run tests
            run: |
              xvfb-run -a env \
                GDK_BACKEND=x11 \
                GSK_RENDERER=cairo \
                GTK_A11Y=none \
                make test

Le job ne doit être ajouté au dépôt que lorsque les commandes make et make test existent réellement. Pour un projet sans cible de test, commencez par ajouter un test simple et déterministe plutôt que d'introduire un workflow vide.

Pour des tests visuels, conservez les captures de référence dans le dépôt ou dans un stockage de test versionné, et publiez les captures produites comme artefacts CI. N'écrasez jamais automatiquement la référence lorsqu'une comparaison échoue.

## 11. Profilage et diagnostic des lenteurs

Le GTK Inspector permet de comprendre la structure et le rendu, mais ne fournit pas à lui seul un profil complet des performances.

GTK peut exporter des informations de frame clock et de rendu vers Sysprof. Pour capturer une session :

    sysprof-cli -- ./mon-application

Examinez ensuite la capture avec Sysprof. Recherchez les coûts récurrents : allocations, construction de scène, rendu, chargement de ressources ou animations.

Pour les problèmes d'interface, comparez le temps de rendu avant et après le changement CSS dans les mêmes conditions. Une feuille de style plus complexe n'est pas automatiquement la cause d'une lenteur : mesurez avant de simplifier.

## 12. Procédure de revue avant fusion

- [ ] Le CSS est chargé par le processus attendu.
- [ ] Aucune erreur de parsing n'est présente.
- [ ] Les sélecteurs correspondent aux nœuds observés.
- [ ] Les déclarations gagnantes sont comprises.
- [ ] Les états clavier et pointeur sont testés.
- [ ] Les variantes clair/sombre et les préférences d'accessibilité sont vérifiées.
- [ ] Les captures de référence utilisent une configuration documentée.
- [ ] Les différences visuelles sont examinées, pas seulement comptées.
- [ ] Les tests sont reproductibles et les artefacts sont conservés.
- [ ] Le rendu est contrôlé sur une session GNOME réelle avant publication.

## 13. Limites à garder en tête

GTK Inspector ne comprend que les mécanismes internes de GTK. Il ne révèle pas la logique métier de l'application, ne remplace pas un débogueur complet et ne permet pas de diagnostiquer à lui seul Mutter, GNOME Shell, un moteur Qt ou une interface Electron.

Un test automatisé sous Xvfb ne garantit pas le rendu exact d'une session Wayland. Une capture de référence ne prouve pas l'accessibilité. Un parseur CSS sans erreur ne garantit pas qu'un sélecteur cible le bon widget.

Pour un thème GNOME complet, combinez les outils : GTK Inspector pour GTK, l'inspection du Shell pour St, les outils de diagnostic de Mutter pour le compositeur, puis des tests visuels sur une session réelle.

## 14. Références officielles

- [Documentation GNOME : GTK Inspector](https://developer.gnome.org/documentation/tools/inspector.html)
- [GTK 4 : exécution et débogage des applications](https://docs.gtk.org/gtk4/running.html)
- [GTK 4 : options de débogage](https://docs.gtk.org/gtk4/flags.DebugFlags.html)
- [GTK 4 : aperçu du CSS](https://docs.gtk.org/gtk4/css-overview.html)
- [GTK 4 : GtkCssProvider](https://docs.gtk.org/gtk4/class.CssProvider.html)
