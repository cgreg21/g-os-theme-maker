# GNOME Shell 51 : automatiser les tests du moteur CSS St

Ce chapitre complète les tests GTK du chapitre 59. Il décrit une stratégie adaptée au moteur CSS utilisé par GNOME Shell : **St** (*Shell Toolkit*).

St n'est pas GTK et ne fonctionne pas comme un navigateur. Les tests doivent utiliser les bibliothèques et les acteurs St de la version cible. Un test GTK, un lint CSS générique ou une capture d'une application GTK ne valide pas le thème GNOME Shell.

L'objectif est de détecter les erreurs de compilation, de chargement, de correspondance des sélecteurs et de rendu, sans construire une infrastructure de test disproportionnée.

## 1. Ce qu'il faut réellement tester

Séparez les contrôles en cinq niveaux :

1. **Sources** : SCSS, imports et ressources attendues.
2. **Compilation** : génération du CSS depuis les sources.
3. **Chargement St** : capacité du moteur à charger la feuille.
4. **Application du style** : correspondance sur des acteurs réellement présents et valeurs calculées.
5. **Session et rendu** : comportement du Shell dans les états et environnements annoncés.

Chaque niveau répond à une question différente. La compilation SCSS ne valide pas la syntaxe St. Le chargement St ne garantit pas qu'un sélecteur corresponde. Une valeur de style calculée ne garantit pas à elle seule que le composant la dessine comme prévu.

## 2. Garder une suite distincte de GTK

Une arborescence simple peut suffire :

    tests/
      shell/
        fixtures/
          extension/
            metadata.json
            extension.js
        cases/
          panel-buttons.md
          menus.md
          overview.md
        references/
        run-manual.md
      scripts/
        check-shell-theme.sh

La fixture peut être une petite extension de test GNOME Shell qui crée quelques acteurs St et leur applique des classes dédiées. Elle ne doit pas modifier les composants système de manière permanente.

N'intégrez pas les fixtures de test au thème distribué. Elles doivent être clairement identifiées comme du code de test et supprimées de l'installation finale.

## 3. Niveau 1 : contrôler les sources SCSS et les ressources

Si le thème est écrit en SCSS, compilez les sources avec la version de l'outil déclarée par le projet. Ne modifiez pas directement un CSS généré si le dépôt considère le SCSS comme source de vérité.

Contrôlez aussi :

- les imports SCSS ;
- les ressources d'images référencées ;
- la casse exacte des noms de fichiers ;
- les chemins relatifs après installation ;
- les fichiers générés attendus ;
- l'absence de fichiers temporaires dans l'archive finale.

Exemple de contrôles shell à adapter aux chemins réels :

    set -euo pipefail

    test -s data/theme/gnome-shell.scss
    command -v sassc >/dev/null
    mkdir -p build/theme
    sassc data/theme/gnome-shell.scss build/theme/gnome-shell.css
    test -s build/theme/gnome-shell.css

Ne dupliquez pas la commande de compilation si le dépôt dispose déjà d'une cible Meson ou Ninja qui réalise cette opération. Dans ce cas, utilisez la cible officielle du projet : elle connaît les options, dépendances et ressources réellement nécessaires.

## 4. Niveau 2 : charger le CSS avec St

Le chargement doit être effectué par St, et non par un parseur CSS de navigateur.

L'API St 51 expose St.Theme.load_stylesheet(). La méthode reçoit un GFile, retourne un booléen et peut renseigner un GError en cas d'échec récupérable.

Cette API permet de tester le chargement d'une feuille dans le contexte d'une application St. Elle ne remplace pas un test de correspondance des sélecteurs dans l'arbre d'acteurs du Shell.

Pour un test natif, conservez le résultat booléen, affichez le message du GError et faites échouer le processus si le chargement échoue. Libérez les ressources GLib/GObject selon leur convention de propriété.

Ne transposez pas le signal GtkCssProvider::parsing-error dans St : il appartient à GTK. Les deux moteurs n'exposent pas la même API de diagnostic.

## 5. Niveau 3 : vérifier les sélecteurs sur des acteurs St réels

La vérification d'un sélecteur nécessite un acteur correspondant au type, à l'identifiant, aux classes, aux pseudo-classes et à la hiérarchie attendus.

Une fixture doit donc créer des acteurs St réels et les ajouter à une scène avant de consulter leur style. St.Widget.get_theme_node() exige que le widget soit déjà ajouté à une scène ; l'appeler trop tôt constitue une erreur fatale.

Pour chaque cas :

1. Créer l'acteur St concerné.
2. Lui affecter les classes de style attendues.
3. L'ajouter à la scène de test.
4. Charger la feuille du thème dans le contexte de thème utilisé.
5. Attendre que le style soit calculé.
6. Récupérer le nœud de thème du widget.
7. Lire une propriété pertinente avec un accesseur St.
8. Comparer le résultat à une attente documentée.

Les accesseurs de St.ThemeNode permettent notamment de lire les couleurs, marges, bordures, rayons, dimensions, polices et ombres exposés par l'API.

Un test de valeur doit être précis : vérifier la couleur de premier plan d'un bouton ne prouve pas que son ombre, son padding ou son état désactivé sont corrects.

### Exemple de cas à couvrir

- Bouton du panneau normal, survolé, actif et désactivé.
- Bouton d'action rapide avec sa classe de rôle.
- Entrée de recherche avec focus et texte saisi.
- Élément de menu normal, sélectionné et désactivé.
- Popup ou menu ouvert.
- Élément de vue Activités avec son état de sélection.
- Notifications et OSD si le thème les modifie.

Ne testez que les composants réellement pris en charge par le thème. Un thème ne doit pas être déclaré incompatible parce qu'un acteur appartenant à une extension tierce n'existe pas dans la fixture standard.

## 6. Tester les pseudo-classes et les états

Les pseudo-classes dépendent de l'état réel du widget. Ajouter une classe CSS appelée hover n'est pas équivalent à activer le mécanisme de survol de l'acteur.

Construisez des cas indépendants pour :

- :hover ;
- :active ;
- :focus ;
- :checked, si le widget et le moteur l'exposent ;
- :insensitive ;
- les classes et pseudo-classes spécifiques au Shell.

Pour chaque état, utilisez l'API du widget ou du mécanisme d'interaction qui le contrôle. Vérifiez ensuite le style calculé et, si nécessaire, le rendu.

Évitez de simuler un état en injectant directement un style en ligne : cela pourrait masquer un défaut de sélecteur ou de cascade dans le thème testé.

## 7. Tester la cascade et les conflits d'extensions

St distingue les feuilles application, thème et valeurs par défaut. Les extensions peuvent également charger des feuilles de style personnalisées.

Les tests doivent donc documenter le contexte de chargement :

- thème Shell actif ;
- feuilles personnalisées chargées ;
- extensions activées ;
- classes ajoutées par les extensions ;
- éventuels styles en ligne.

Commencez par une session de test sans extension tierce, puis ajoutez uniquement les extensions explicitement prises en charge.

Un test qui réussit dans une session propre ne garantit pas que le thème gagnera contre une feuille d'extension de priorité supérieure. Ne transformez pas ce cas en promesse de compatibilité universelle.

## 8. Niveau 4 : lancer GNOME Shell dans un environnement isolé

Le rendu du Shell dépend de Mutter, Clutter, St, du backend graphique et de la session. Une exécution dans Xvfb ne reproduit pas automatiquement un bureau GNOME complet.

Pour les tests d'intégration :

- privilégiez une machine virtuelle ou un environnement de développement GNOME dédié ;
- utilisez une session imbriquée lorsque la version et le backend le permettent ;
- ne lancez pas la fixture dans la session utilisateur principale ;
- désactivez les extensions non nécessaires ;
- conservez une configuration de test distincte du profil quotidien ;
- documentez le backend et les versions utilisées.

Les modes de développement et les options de lancement du Shell évoluent. Vérifiez les options réellement disponibles avec la version 51 installée avant d'automatiser une commande. N'utilisez pas une option de GNOME 49 ou 50 en supposant qu'elle reste identique.

Un job CI sans serveur graphique peut compiler et contrôler les ressources. Il ne doit pas annoncer un test visuel du Shell s'il n'a jamais démarré Mutter et GNOME Shell.

## 9. Niveau 5 : captures et régressions visuelles

Les captures doivent être produites dans une session stable. Fixez :

- résolution et facteur d'échelle ;
- thème clair ou sombre ;
- police et fontes disponibles ;
- langue et sens de lecture ;
- animations et durée d'attente ;
- extensions activées ;
- taille des fenêtres et contenu des menus ;
- version de GNOME Shell et de Mutter ;
- backend graphique.

Nommez les images avec le composant et l'état :

    shell-panel-button-normal.png
    shell-panel-button-hover.png
    shell-menu-open.png
    shell-search-focused.png
    shell-notification.png

Conservez les captures réelles et les images de différence comme artefacts. Une tolérance visuelle doit être calibrée sur le rendu attendu, pas choisie pour faire passer la CI.

Les mises à jour des références sont manuelles et relues. La CI compare les images ; elle ne doit pas remplacer automatiquement les références à partir d'un rendu potentiellement défectueux.

## 10. Séparer CI rapide et tests d'intégration

Tous les dépôts n'ont pas besoin de démarrer GNOME Shell à chaque commit. Une séparation pragmatique permet de conserver un retour rapide.

### Contrôles rapides à chaque modification

- compilation SCSS ;
- présence des ressources ;
- contrôle des chemins ;
- vérification des fichiers générés ;
- lint documentaire ;
- vérification de l'archive de thème.

### Tests St sur environnement dédié

- chargement de la feuille avec St 51 ;
- vérification des valeurs calculées ;
- tests des états ;
- démarrage d'une session imbriquée si le runner le permet ;
- captures de référence et comparaison.

### Tests avant publication

- installation du thème dans une session GNOME 51 propre ;
- inspection GTK/Libadwaita séparée ;
- vérification des extensions annoncées comme compatibles ;
- contrôle du retour au thème standard ;
- examen des captures et des journaux.

Ne marquez pas un job « rendu Shell validé » si le runner n'a fait que compiler du SCSS.

## 11. Exemple de workflow CI pour la partie déterministe

Ce job illustre les contrôles qui ne nécessitent pas de session GNOME. Adaptez les chemins à la structure réelle du dépôt et utilisez la cible de compilation existante si elle est disponible.

    name: Shell theme source checks

    on:
      push:
      pull_request:

    jobs:
      shell-theme:
        runs-on: ubuntu-latest
        steps:
          - uses: actions/checkout@v4

          - name: Install build tools
            run: |
              sudo apt-get update
              sudo apt-get install -y --no-install-recommends sassc

          - name: Compile Shell stylesheet
            run: |
              mkdir -p build/theme
              sassc data/theme/gnome-shell.scss build/theme/gnome-shell.css
              test -s build/theme/gnome-shell.css

          - name: Check packaged resources
            run: |
              test -d data/theme
              find data/theme -type f -print

Ce workflow est un exemple générique. Il ne doit pas être copié tel quel si le dépôt utilise Meson, Ninja, un autre point d'entrée SCSS ou une génération GResource spécifique.

Pour les tests St et visuels, utilisez un runner dédié avec GNOME Shell 51 et Mutter compatibles. Gardez les résultats dans des jobs distincts pour ne pas confondre une erreur de compilation avec une impossibilité de démarrer une session graphique.

## 12. Résultats et diagnostic

Un échec doit indiquer clairement :

- version de GNOME Shell ;
- version de St et de Mutter ;
- backend graphique ;
- fichier CSS chargé ;
- acteur et classes du cas de test ;
- état reproduit ;
- propriété attendue et valeur obtenue ;
- capture attendue et capture obtenue, si disponibles.

Conservez les journaux de lancement et les captures même si le test échoue. Un simple code de sortie non nul sans contexte ne facilite pas le diagnostic.

N'ignorez pas les avertissements de style sans les examiner. Distinguez les erreurs de chargement, les propriétés non interprétées, les sélecteurs sans correspondance et les écarts visuels.

## 13. Checklist de validation

- [ ] Les sources SCSS sont compilées avec l'outil du projet.
- [ ] Les ressources référencées existent après installation.
- [ ] Le chargement est vérifié avec St, pas avec un parseur navigateur.
- [ ] Les acteurs de test sont ajoutés à une scène avant inspection.
- [ ] Les valeurs sont lues depuis les nœuds de thème réels.
- [ ] Les pseudo-classes sont activées par le widget ou son interaction.
- [ ] Les feuilles d'extensions sont identifiées.
- [ ] Les tests de session utilisent GNOME Shell et Mutter compatibles.
- [ ] Les captures documentent le backend et le facteur d'échelle.
- [ ] La CI distingue compilation, tests St et tests visuels.
- [ ] Les références visuelles ne sont pas mises à jour automatiquement.
- [ ] La compatibilité GTK n'est pas déduite des tests St.

## 14. Références officielles

- [St.Theme — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.Theme.html)
- [St.Theme.load_stylesheet — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.Theme.load_stylesheet.html)
- [St.Theme.new — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/ctor.Theme.new.html)
- [St.Widget.get_theme_node — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/method.Widget.get_theme_node.html)
- [St.ThemeNode — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.ThemeNode.html)
- [St.ThemeContext — API GNOME Shell 51](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.ThemeContext.html)
- [GNOME Shell 51 — mise à jour des extensions](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)

Les API St sont liées à la version du Shell. Vérifiez la documentation générée pour la version ciblée et le code source du tag correspondant avant de réutiliser un test sur une version majeure différente.
