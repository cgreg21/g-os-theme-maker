# Conversions de jeux de caractères

> Traduction française de la page officielle « Character Set Conversions ».
> Namespace API : GLib 2.0. Version de bibliothèque affichée par la page consultée : **2.90.0**.
> Générateur : gi-docgen 2026.1.
> Licence affichée par l’espace GLib : LGPL-2.1-or-later ; vérifier la notice de chaque fichier source avant redistribution.
> Source : https://docs.gtk.org/glib/character-set.html

La famille de fonctions `g_convert()` encapsule les fonctionnalités de `iconv()`. En plus des conversions directes entre jeux de caractères, GLib fournit des fonctions qui prennent en charge les particularités supplémentaires de l'encodage des noms de fichiers.

## Encodage des noms de fichiers

Historiquement, UNIX ne définit aucun encodage obligatoire pour les noms de fichiers : un nom est valide tant qu'il ne contient pas de séparateur de chemin (`/`). Cependant, l'affichage d'un nom peut nécessiter une conversion entre le jeu de caractères dans lequel il a été créé et celui utilisé par l'application.

Prenons le nom espagnol `Presentación.sxi`. Si l'application qui l'a créé utilise ISO-8859-1, les octets enregistrés sont :

```text
Caractère : P  r  e  s  e  n  t  a  c  i  ó  n  .  s  x  i
Code hex. : 50 72 65 73 65 6e 74 61 63 69 f3 6e 2e 73 78 69
```

Si l'application utilise UTF-8, les octets du nom sur le disque sont différents :

```text
Caractère : P  r  e  s  e  n  t  a  c  i  ó     n  .  s  x  i
Code hex. : 50 72 65 73 65 6e 74 61 63 69 c3 b3 6e 2e 73 78 69
```

GLib utilise UTF-8 pour ses chaînes. Les bibliothèques d'interface graphique telles que GTK, qui s'appuient sur GLib, utilisent également UTF-8.

Lorsqu'un nom est obtenu depuis le système de fichiers, par exemple avec `readdir()` ou `g_dir_read_name()`, il faut le convertir en UTF-8 avant de l'afficher à l'utilisateur. Dans le sens inverse, lorsqu'un utilisateur saisit le nom d'un fichier à enregistrer, l'interface fournit une chaîne UTF-8 : il faut la convertir vers l'encodage utilisé pour les noms de fichiers avant de créer le fichier avec `open()` ou `fopen()`.

Par défaut, GLib considère que les noms de fichiers sur le disque sont encodés en UTF-8. Cette hypothèse convient aux systèmes de fichiers récents : la plupart des applications utilisent UTF-8 pour leurs chaînes et pour les noms de fichiers qu'elles créent.

Des systèmes de fichiers plus anciens peuvent toutefois contenir des noms créés avec des encodages historiques, comme ISO-8859-1. Pour assurer leur compatibilité, il est possible d'indiquer à GLib l'encodage des noms de fichiers au moyen de la variable d'environnement `G_FILENAME_ENCODING`. Par exemple, si l'installation utilise ISO-8859-1 :

```sh
export G_FILENAME_ENCODING=ISO-8859-1
```

Cette déclaration peut être placée dans le fichier `~/.profile`.

GLib fournit `g_filename_to_utf8()` et `g_filename_from_utf8()` pour effectuer ces conversions. Ces fonctions convertissent respectivement les noms de fichiers depuis l'encodage défini par `G_FILENAME_ENCODING` vers UTF-8, puis de UTF-8 vers cet encodage.

## Liste de vérification pour les développeurs d'applications

Les règles suivantes résument les précautions à prendre pour traiter correctement les encodages des noms de fichiers.

1. **Conserver les noms bruts pour les opérations sur le système de fichiers.** Lorsqu'un nom provient du système de fichiers, par exemple via `readdir()` ou `gtk_file_chooser_get_filename()`, aucune conversion n'est nécessaire avant de le transmettre à `open()`, `rename()` ou `fopen()`. Il s'agit déjà du nom brut compris par le système de fichiers.

2. **Convertir uniquement pour l'affichage.** Pour afficher un nom, le convertir d'abord en UTF-8 avec `g_filename_to_utf8()`. Si la conversion échoue, afficher un libellé tel que « Nom de fichier inconnu ». Ne pas reconvertir ce libellé dans l'encodage des noms de fichiers pour le transmettre au système : utiliser le nom brut d'origine.

3. **Garder le chemin d'origine même si son affichage échoue.** Par exemple, un traitement de texte peut afficher « Nom de fichier inconnu » dans la barre de titre d'un document tout en permettant son enregistrement. L'application conserve pour cela le nom brut en interne. Cette situation peut se produire si l'utilisateur n'a pas défini `G_FILENAME_ENCODING`, alors que certains fichiers portent des noms qui ne sont pas encodés en UTF-8.

4. **Convertir les noms saisis avant de créer ou renommer un fichier.** Si l'interface permet à l'utilisateur de saisir un nom pour enregistrer ou renommer un fichier, convertir cette chaîne UTF-8 vers l'encodage des noms de fichiers avec `g_filename_from_utf8()`. Transmettre ensuite le résultat à une fonction telle que `fopen()`. Si la conversion échoue, demander à l'utilisateur de choisir un autre nom. Cela peut notamment arriver lorsqu'il saisit des caractères japonais alors que `G_FILENAME_ENCODING` est défini sur ISO-8859-1.

## Repères pour les API de conversion

Cette page présente les règles générales de conversion des noms de fichiers. Les fonctions API associées sont documentées séparément dans GLib :

- `g_convert()` convertit une chaîne d'un jeu de caractères vers un autre. Elle fournit notamment le nombre d'octets lus et écrits ainsi qu'un éventuel `GError`. Pour une conversion en flux, utiliser plutôt `g_iconv()` : l'état interne d'un convertisseur n'est pas conservé entre plusieurs appels successifs aux fonctions `g_convert()`.
- `g_locale_to_utf8()` et `g_locale_from_utf8()` convertissent entre l'encodage de la locale courante et UTF-8.
- `g_get_charset()` indique le jeu de caractères de la locale courante et permet de savoir si cet encodage est UTF-8.
- `g_filename_to_utf8()` et `g_filename_from_utf8()` effectuent les conversions spécifiques aux noms de fichiers.
- `g_filename_display_name()` produit une représentation UTF-8 destinée à l'affichage, même lorsque le nom ne peut pas être converti strictement. Cette représentation peut être irréversible : conserver le nom brut et ne jamais utiliser le texte d'affichage pour accéder au fichier.
- `g_convert_with_fallback()` permet de fournir une représentation de remplacement pour les caractères qui ne peuvent pas être représentés dans le jeu de caractères cible. Les approximations éventuelles dépendent toutefois de l'implémentation de `iconv()`.

Les fonctions de conversion signalent leurs erreurs dans le domaine `G_CONVERT_ERROR`. Parmi les situations possibles figurent l'absence de convertisseur, une séquence d'octets invalide, une entrée partielle et la présence d'un octet nul incorporé dans une sortie attendue sous forme de chaîne terminée par NUL. Consulter la documentation de chaque fonction et de `GConvertError` pour connaître précisément les cas et les paramètres concernés.

## Notes de traduction et de version

- Cette traduction reprend les sections et les quatre recommandations de la page source ; les noms des fonctions, variables d'environnement, types et exemples de code sont conservés.
- Les repères API constituent un complément d'orientation vers les pages de référence individuelles ; ils ne remplacent pas leur traduction.
- La page consultée affiche GLib 2.90.0 et gi-docgen 2026.1. D'autres pages API du namespace peuvent afficher une version différente.
