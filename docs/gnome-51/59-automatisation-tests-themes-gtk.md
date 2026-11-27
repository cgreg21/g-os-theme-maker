# GTK 4.23 : automatisation des tests de thèmes

Ce chapitre transforme les contrôles décrits dans les chapitres 56 à 58 en une chaîne de validation reproductible. L'objectif n'est pas de construire une plateforme de tests complexe : quelques scripts, une petite application de démonstration et des jobs CI explicites suffisent.

La validation doit distinguer quatre questions :

- Le fichier CSS peut-il être chargé sans erreur de parsing ?
- Les widgets de test existent-ils dans l'état attendu ?
- Les règles et sélecteurs produisent-ils le résultat attendu à l'exécution ?
- Le rendu reste-t-il visuellement acceptable sur les environnements annoncés ?

Un résultat positif à une question ne prouve pas les trois autres.

## 1. Périmètre et principes

La suite de tests doit rester alignée sur les moteurs réellement pris en charge :

- GTK 3.24, si le thème annonce encore cette cible ;
- GTK 4, avec une version minimale et une version récente définies ;
- Libadwaita, dans une application de test qui utilise réellement ses widgets ;
- GNOME Shell/St, dans une suite distincte : le parseur et les widgets GTK ne valident pas le moteur CSS du Shell.

Ne cherchez pas à faire passer un seul fichier CSS dans tous les moteurs. Chaque cible doit charger ses propres feuilles de style et déclarer ses propres attentes.

Principes KISS :

1. Un répertoire de fixtures par moteur.
2. Un programme de test minimal par famille de widgets, pas une application complète.
3. Un script d'entrée qui retourne un code non nul à la première erreur bloquante.
4. Des captures de référence versionnées uniquement lorsqu'elles sont intentionnelles.
5. Des artefacts CI conservés en cas d'échec pour faciliter le diagnostic.

## 2. Organisation minimale

Une organisation possible, à adapter à l'arborescence existante :

    tests/
      gtk4/
        fixtures/
          widgets.ui
          theme.css
        test-theme.c
        run.sh
        references/
      gtk3/
        fixtures/
        run.sh
        references/
      shell/
        fixtures/
        run.sh
        references/
      scripts/
        compare-screenshots.sh

N'ajoutez pas de couche de configuration tant que le nombre de cibles ne le justifie pas. Les chemins et options peuvent rester dans les scripts de chaque moteur.

## 3. Niveau 1 : contrôler les fichiers et les dépendances

Avant de lancer GTK, vérifier les prérequis simples :

- présence des feuilles de style attendues ;
- absence de fichiers vides ;
- chemins des ressources importées ;
- présence des outils réellement utilisés par le job ;
- version GTK installée dans l'environnement de test.

Exemple de contrôles shell :

    set -euo pipefail

    test -s themes/gtk-4.0/gtk.css
    command -v pkg-config >/dev/null
    command -v xvfb-run >/dev/null
    pkg-config --exists gtk4

Ne déclarez pas la prise en charge d'une version parce que le job utilise simplement la version disponible sur l'image Ubuntu. Affichez la version détectée et choisissez explicitement les environnements de test.

## 4. Niveau 2 : détecter les erreurs de parsing CSS

GTK expose le signal `GtkCssProvider::parsing-error`. Connectez le gestionnaire avant le chargement de la feuille, mémorisez chaque erreur et faites échouer le programme si une erreur de parsing est reçue.

Exemple C minimal :

    #include <gtk/gtk.h>

    static gboolean had_error = FALSE;

    static void
    on_parsing_error (GtkCssProvider *provider,
                      GtkCssSection  *section,
                      const GError   *error,
                      gpointer        user_data)
    {
      had_error = TRUE;
      g_printerr ("CSS invalide : %s\n", error->message);
    }

    int
    main (int argc, char **argv)
    {
      GtkCssProvider *provider;

      gtk_init ();

      provider = gtk_css_provider_new ();
      g_signal_connect (provider, "parsing-error",
                        G_CALLBACK (on_parsing_error), NULL);

      gtk_css_provider_load_from_path (provider, argv[1]);

      while (g_main_context_iteration (NULL, FALSE))
        ;

      g_object_unref (provider);
      return had_error ? 1 : 0;
    }

Cet exemple illustre le principe. Dans une suite réelle, validez les arguments, contrôlez le nombre de paramètres et gardez le fournisseur vivant jusqu'à ce que le chargement différé soit terminé.

Les avertissements de parsing doivent être distingués des erreurs : la documentation GTK précise que les erreurs de parsing ne sont pas fatales et que le signal peut être émis plus tard que l'appel de chargement. Définissez explicitement votre politique : erreurs bloquantes, avertissements consignés, exceptions documentées.

Important : ce test ne prouve pas que les sélecteurs correspondent à un widget. Il vérifie uniquement le chargement et le parsing CSS effectué par GTK.

## 5. Niveau 3 : vérifier les sélecteurs dans une vraie interface

Pour vérifier une règle, il faut créer les widgets concernés et les placer dans l'état à tester. Un parseur isolé ne dispose pas de l'arbre CSS réel de l'application.

La fixture doit contenir au minimum les familles réellement ciblées par le thème :

- boutons standard, suggéré et destructif ;
- champ de saisie normal, en erreur et en lecture seule ;
- case à cocher, bouton bascule et interrupteur ;
- liste avec lignes sélectionnées ;
- barre de défilement et curseur ;
- popover ouvert ;
- barre d'en-tête si elle fait partie de la cible.

La fixture doit pouvoir être lancée sans interaction humaine. Exposez un mode de test qui sélectionne l'état voulu à partir d'un argument ou d'une variable d'environnement.

Pour chaque cas :

1. Créer le widget.
2. L'ajouter à la fenêtre de test.
3. Appliquer le fournisseur CSS de test.
4. Définir focus, sélection, sens, taille et état actif.
5. Attendre la mise à jour de la boucle principale et le rendu.
6. Vérifier les propriétés accessibles ou les états observables.
7. Capturer l'image si ce cas possède une référence visuelle.

N'utilisez pas un sélecteur supposé comme preuve de sa propre validité. La fixture doit inspecter le widget réellement créé et confirmer le résultat attendu.

## 6. Niveau 4 : stabiliser les captures

Une comparaison d'images n'est utile que si les conditions de capture sont maîtrisées.

Fixez au minimum :

- dimensions de la fenêtre ;
- facteur d'échelle et résolution ;
- thème clair ou sombre ;
- préférence de contraste ;
- préférence de mouvement réduit ;
- police et disponibilité des fontes ;
- langue et sens de lecture ;
- données affichées dans les listes ;
- focus, survol, sélection et état des animations.

Désactivez les animations non nécessaires ou capturez toujours au même instant contrôlé. Ne comparez pas des captures issues de machines ayant des fontes ou des facteurs d'échelle différents sans normalisation.

Prévoyez un nommage stable :

    gtk4-button-normal.png
    gtk4-button-suggested.png
    gtk4-entry-error.png
    gtk4-list-selected.png
    gtk4-popover-open.png

La référence doit provenir d'un environnement connu et être mise à jour par une modification relue. Ne remplacez jamais automatiquement les références à partir d'une capture qui vient de faire échouer le test.

## 7. Comparer les images sans rendre le test fragile

Commencez par une comparaison exacte uniquement si l'environnement est strictement déterministe. Sinon, utilisez une tolérance mesurée et documentée.

Exemple avec ImageMagick :

    compare -metric RMSE reference.png actual.png diff.png

Le code de retour de `compare` peut signaler une différence ; le script doit donc capturer la métrique et décider explicitement du seuil accepté. Conservez `actual.png` et `diff.png` comme artefacts.

Une tolérance ne doit pas masquer un changement structurel important. Pour les composants critiques, combinez :

- assertions sur les états et propriétés ;
- comparaison visuelle ;
- inspection manuelle lors d'une modification intentionnelle du design.

Évitez de fixer un seuil arbitraire identique pour tous les composants. Un faible écart moyen peut cacher une icône déplacée ou un texte devenu illisible.

## 8. Exécuter les tests dans un environnement sans écran

Sous Linux, Xvfb permet de fournir un serveur X virtuel à des applications de test qui en ont besoin. Exemple :

    xvfb-run --auto-servernum ./tests/gtk4/test-theme       --css themes/gtk-4.0/gtk.css       --case button-suggested

Vérifiez que le backend utilisé correspond bien au test. Xvfb ne reproduit pas un bureau Wayland complet ni le compositeur Mutter. Un test GTK sous Xvfb valide une partie de la chaîne GTK, pas l'intégration GNOME entière.

Pour les tests de rendu qui dépendent du backend graphique, consignez le renderer GSK, le backend GDK et la version GTK. Ne mélangez pas les captures issues de backends différents dans une même série de références.

## 9. Exemple de workflow GitHub Actions

Exemple de job minimal pour GTK 4. Adaptez les paquets et chemins à la distribution et au dépôt :

    name: GTK theme tests

    on:
      push:
      pull_request:

    jobs:
      gtk4:
        runs-on: ubuntu-latest
        steps:
          - uses: actions/checkout@v4

          - name: Install test dependencies
            run: |
              sudo apt-get update
              sudo apt-get install -y --no-install-recommends \
                build-essential pkg-config libgtk-4-dev xvfb imagemagick

          - name: Build test fixture
            run: |
              cc tests/gtk4/test-theme.c -o /tmp/test-theme \
                $(pkg-config --cflags --libs gtk4)

          - name: Check CSS parsing
            run: |
              xvfb-run -a /tmp/test-theme themes/gtk-4.0/gtk.css

          - name: Run visual cases
            run: |
              xvfb-run -a tests/gtk4/run.sh

          - name: Upload visual diagnostics
            if: always()
            uses: actions/upload-artifact@v4
            with:
              name: gtk4-theme-test-results
              path: |
                tests/gtk4/actual/
                tests/gtk4/diffs/
              if-no-files-found: ignore

Ce workflow est un modèle, pas un remplacement automatique des workflows du dépôt. Gardez les tests documentaires et les tests GTK dans des jobs distincts : un échec de lien Markdown ne doit pas être confondu avec un échec de rendu.

## 10. Matrice de versions et de moteurs

Définissez une matrice courte et explicite :

- GTK 3.24 : seulement si cette compatibilité est annoncée ;
- GTK 4 : version minimale prise en charge ;
- GTK 4 : version récente utilisée pour détecter les changements ;
- Libadwaita : version minimale et version récente réellement testées ;
- GNOME Shell/St : test séparé, sur la version GNOME ciblée.

Ne multipliez pas les versions sans raison. Une version minimale et une version récente apportent généralement plus de valeur qu'une matrice très large qui augmente le temps de CI sans améliorer le diagnostic.

Chaque résultat doit publier les versions détectées, les commandes exécutées et les artefacts correspondants.

## 11. Mise à jour des références visuelles

Une modification de référence est une modification de code à part entière.

Procédure recommandée :

1. Générer les nouvelles captures dans un environnement documenté.
2. Examiner les images originales et les différences.
3. Vérifier que les écarts correspondent au changement voulu.
4. Mettre à jour uniquement les références concernées.
5. Ajouter une explication au commit ou à la pull request.
6. Relancer toute la suite sur le commit qui contient les références.

Les références ne doivent pas être régénérées silencieusement sur chaque branche. La CI compare ; le développeur décide de mettre à jour.

## 12. Diagnostic en cas d'échec

Conservez un résultat facile à lire :

- moteur et version détectés ;
- nom du cas de test ;
- fichier CSS chargé ;
- erreur de parsing et emplacement ;
- capture attendue ;
- capture obtenue ;
- image de différence ;
- backend graphique et facteur d'échelle.

Un test doit échouer avec un message actionnable. Évitez les scripts qui retournent toujours zéro ou qui avalent la sortie de GTK.

## 13. Checklist de publication

- [ ] Chaque moteur possède sa propre fixture.
- [ ] Le parsing CSS est contrôlé avec le fournisseur du moteur ciblé.
- [ ] Les sélecteurs sont vérifiés sur des widgets réellement instanciés.
- [ ] Les états interactifs importants sont couverts.
- [ ] Les captures utilisent un environnement documenté et stable.
- [ ] Les seuils de comparaison sont justifiés.
- [ ] Les images de diagnostic sont conservées en cas d'échec.
- [ ] Les références ne sont jamais mises à jour automatiquement.
- [ ] GTK, Libadwaita et GNOME Shell sont testés séparément.
- [ ] La CI du commit exact est vérifiée avant publication.

## 14. Références officielles

- [GtkCssProvider — GTK 4](https://docs.gtk.org/gtk4/class.CssProvider.html)
- [GtkCssProvider::parsing-error](https://docs.gtk.org/gtk4/signal.CssProvider.parsing-error.html)
- [GTK 4 — Running and debugging applications](https://gnome.pages.gitlab.gnome.org/gtk/gtk4/running.html)
- [GTK Inspector](https://developer.gnome.org/documentation/tools/inspector.html)
- [GTK 4 — Migration depuis GTK 3](https://docs.gtk.org/gtk4/migrating-3to4.html)
- [GitHub Actions — Workflow syntax](https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions)
- [GitHub Actions — Upload artifact](https://github.com/actions/upload-artifact)
