# GNOME Shell 51 : accessibilité, traductions et internationalisation des extensions

Une extension accessible doit rester utilisable au clavier, compréhensible avec les technologies d'assistance et lisible dans des conditions visuelles variées. Une extension internationalisée doit fonctionner avec des langues, écritures et conventions régionales différentes sans multiplier les cas particuliers.

Ce chapitre couvre les préférences GTK 4/Libadwaita et les interfaces ajoutées au Shell. Il distingue les garanties fournies par les widgets standards des responsabilités propres à une extension.

## 1. Concevoir l'accessibilité dès l'interface

L'accessibilité ne se limite pas à ajouter des descriptions après le développement. Elle influence le choix des contrôles, leur ordre, les libellés, les retours d'état et la manière dont une action peut être déclenchée.

Pour les préférences, privilégiez les widgets GTK et Libadwaita standards : boutons, champs, lignes de préférences, listes et contrôles natifs exposent déjà une grande partie des informations attendues par les technologies d'assistance. Complétez les informations accessibles lorsque le contexte métier n'est pas évident.

Pour les acteurs St ajoutés directement à GNOME Shell, ne supposez pas que les mêmes API GTK sont disponibles. Vérifiez les possibilités du composant et de la version de Shell ciblée. Si une interface personnalisée ne peut pas être rendue correctement accessible, réduisez sa complexité ou proposez une autre voie d'accès à la fonctionnalité.

## 2. Nommer et décrire les contrôles

Chaque contrôle interactif doit avoir un nom accessible court, précis et distinctif.

- Un bouton doit annoncer l'action, pas seulement « OK » ou « Action » lorsque le contexte ne suffit pas.
- Un champ doit avoir un libellé persistant, pas uniquement un texte indicatif qui disparaît à la saisie.
- Un interrupteur doit être associé à la préférence qu'il active.
- Un état important ne doit pas être indiqué uniquement par une couleur ou une icône.
- Une icône seule ne convient que si sa signification est évidente et si son nom accessible est fourni.
- Les erreurs doivent expliquer ce qui s'est passé et, si possible, comment corriger la saisie.

Évitez de répéter dans une description accessible le texte déjà annoncé par le contrôle. Une description complète mais redondante rend la navigation pénible.

Les infobulles peuvent apporter une aide complémentaire ; elles ne remplacent ni un libellé visible ni un nom accessible.

## 3. Garantir une navigation clavier cohérente

Toute action disponible au pointeur doit être réalisable au clavier lorsque le type d'interaction le permet.

Vérifiez notamment :

- l'ordre de tabulation, cohérent avec l'ordre visuel et logique ;
- la visibilité du focus à chaque étape ;
- l'activation des boutons avec les touches standard ;
- l'accès aux éléments d'une liste ou d'un menu ;
- le retour du focus après fermeture d'une fenêtre ou d'un dialogue ;
- l'absence de piège clavier ;
- la possibilité de quitter chaque composant interactif.

Ne détournez pas les raccourcis système et ne créez pas de combinaison globale sans nécessité réelle. Documentez les raccourcis spécifiques et évitez les conflits avec GNOME.

Un contrôle désactivé ne doit pas rester présenté comme une action disponible. Lorsque son état dépend d'une autre préférence, gardez un ordre de navigation prévisible et expliquez clairement la dépendance.

## 4. Contraste, taille du texte et mouvement

L'interface doit rester compréhensible avec les réglages d'accessibilité du bureau.

Testez les préférences avec le contraste élevé, les grandes tailles de texte et les facteurs d'échelle utilisés par GNOME. Évitez les dimensions fixes qui coupent les libellés, les dialogues trop étroits et les contenus qui ne peuvent pas défiler.

Ne communiquez pas une information uniquement par la couleur. Associez par exemple une couleur d'état à un texte ou à une icône nommée.

Les animations doivent servir la compréhension, pas être indispensables à l'utilisation. Limitez les mouvements décoratifs, évitez les clignotements et respectez les préférences système relatives aux animations lorsque l'API de la cible permet de les consulter. Fournissez un résultat fonctionnel même lorsque l'animation est absente ou réduite.

Ne supposez pas qu'une propriété CSS ou un réglage GTK est automatiquement disponible dans St. Vérifiez séparément le comportement du Shell.

## 5. Tester avec Orca et les outils d'inspection

Les technologies d'assistance Linux utilisent notamment AT-SPI pour découvrir les contrôles, leurs rôles, leurs noms et leurs états. GTK 4 expose ces informations via l'interface GtkAccessible ; Orca les restitue à l'utilisateur.

Procédure minimale pour les préférences :

1. ouvrir les préférences de l'extension ;
2. activer Orca dans l'environnement de test ;
3. parcourir les pages sans utiliser la souris ;
4. vérifier le nom, le rôle et l'état annoncés pour chaque contrôle ;
5. modifier une valeur et vérifier que le changement est annoncé ou perceptible ;
6. fermer puis rouvrir la fenêtre et contrôler le retour du focus.

Utilisez GTK Inspector pour examiner les attributs accessibles des widgets GTK. Il aide à repérer un nom absent ou une relation incorrecte, mais ne remplace pas un essai réel avec un lecteur d'écran.

Pour les composants injectés dans GNOME Shell, testez dans une session GNOME isolée avec Orca et les outils AT-SPI disponibles. Le résultat dépend de la prise en charge du composant Shell ; ne transposez pas automatiquement les conclusions obtenues sur une fenêtre GTK.

Les tests automatisés peuvent contrôler la présence de libellés et certains attributs, mais ils ne prouvent pas que l'ordre de lecture, les annonces et les interactions sont réellement compréhensibles.

## 6. Préparer gettext dans une extension

GNOME Shell utilise gettext pour les traductions. Pour une extension récente, déclarez le domaine dans `metadata.json` :

```json
{
  "uuid": "exemple@domaine.invalid",
  "name": "Exemple",
  "description": "Une extension de démonstration",
  "shell-version": ["51"],
  "gettext-domain": "exemple@domaine.invalid"
}
```

Remplacez les valeurs d'exemple par les métadonnées réelles du projet. Le domaine doit correspondre au nom des catalogues et rester stable.

Le domaine déclaré permet au Shell d'initialiser gettext au chargement de l'extension. Si le projet choisit une initialisation explicite, utilisez les méthodes prévues par la classe Extension ou ExtensionPreferences et gardez le même domaine dans les deux processus.

Marquez chaque chaîne destinée à l'utilisateur avec les fonctions de traduction appropriées :

```js
import {Extension, gettext as _} from
    'resource:///org/gnome/shell/extensions/extension.js';

export default class ExampleExtension extends Extension {
    enable() {
        console.debug(_('Extension enabled'));
    }
}
```

Les chaînes techniques destinées aux journaux peuvent également être traduites si elles sont utiles aux utilisateurs ou aux équipes de support. Ne traduisez pas les identifiants, clés GSettings, noms d'API ou valeurs de protocole.

## 7. Organiser les catalogues PO et POT

Conservez les fichiers de traduction dans un répertoire `po/` :

- le fichier POT est le modèle extrait des sources ;
- chaque fichier PO contient les traductions d'une langue ;
- les fichiers compilés MO sont installés à l'emplacement attendu par le domaine gettext.

Après toute modification des chaînes sources, régénérez le modèle POT puis fusionnez-le dans les catalogues PO existants. Un flux courant repose sur `xgettext`, `msgmerge` et `msgfmt` :

```sh
xgettext --from-code=UTF-8 \
  --keyword=_ --keyword=ngettext:1,2 \
  --output=po/exemple.pot ./*.js

msgmerge --update po/fr.po po/exemple.pot
msgfmt --check --output-file=/tmp/exemple.mo po/fr.po
```

Adaptez les chemins aux sources réelles du projet. Si les chaînes se trouvent dans des fichiers UI ou d'autres formats, configurez l'extraction correspondante au lieu de supposer que le balayage des seuls fichiers JavaScript suffit.

N'éditez pas manuellement le POT généré. Les traducteurs travaillent dans les PO ; le modèle est régénéré depuis le code.

## 8. Gérer les pluriels et les chaînes formatées

N'assemblez pas une phrase en concaténant des fragments. L'ordre des mots, les accords et la structure grammaticale varient selon les langues.

Utilisez `ngettext` lorsqu'une phrase dépend d'une quantité :

```js
import {ngettext} from
    'resource:///org/gnome/shell/extensions/extension.js';

const message = ngettext(
    '%d item selected',
    '%d items selected',
    count
).format(count);
```

Les règles de pluriel ne se réduisent pas toujours à singulier et pluriel. Laissez gettext choisir la forme selon le catalogue de la langue.

Pour les chaînes avec variables, placez les marqueurs de format dans une phrase complète et documentez les arguments. Évitez de réordonner les paramètres sans vérifier que le mécanisme de formatage choisi autorise leur réorganisation par les traducteurs.

Ne construisez pas une phrase traduisible en plusieurs morceaux, par exemple un préfixe, une valeur puis un suffixe. Traduisez une phrase complète et utilisez des paramètres.

## 9. Respecter les locales et les écritures

Une extension ne doit pas supposer que tous les utilisateurs lisent de gauche à droite ou utilisent les mêmes formats régionaux.

- Utilisez les API de formatage GLib ou JavaScript adaptées pour les dates et nombres.
- Ne découpez pas une date formatée pour en extraire jour, mois ou année.
- Ne supposez pas que la virgule est toujours le séparateur décimal.
- Évitez de coder en dur les noms de mois et de jours.
- Conservez les fichiers texte en UTF-8.
- Vérifiez que les chaînes longues ne sont pas tronquées après traduction.
- Vérifiez les interfaces en écriture de droite à gauche lorsque les composants concernés le prennent en charge.

Préférez les composants natifs pour les nombres, dates et choix de langue. Ils évitent de réimplémenter des règles locales et réduisent les erreurs.

Les identifiants persistants, UUID, clés de réglages et valeurs machine doivent rester indépendants de la langue d'affichage.

## 10. Traduire les métadonnées et les descriptions

Le nom et la description visibles dans les outils de gestion des extensions font partie de l'expérience utilisateur. Préparez leur traduction selon le format de métadonnées et le mécanisme réellement pris en charge par la version cible.

Ne placez pas de texte localisé dans l'UUID, les clés de configuration ou les noms de fichiers attendus par le code. Vérifiez le rendu des métadonnées traduites dans l'application Extensions et dans les outils de publication utilisés par le projet.

Gardez les descriptions concises et informatives. Une traduction ne doit pas ajouter de promesse fonctionnelle absente du texte source.

## 11. Organiser le cycle de traduction

Avant une période de traduction, stabilisez les chaînes visibles suffisamment longtemps pour permettre le travail des contributeurs.

Un cycle simple :

1. marquer les nouvelles chaînes dans le code ;
2. régénérer le POT ;
3. fusionner les catalogues PO ;
4. signaler les chaînes nouvelles ou modifiées ;
5. faire relire les traductions ;
6. vérifier les catalogues ;
7. compiler et tester les langues disponibles ;
8. inclure les fichiers nécessaires dans l'archive publiée.

Évitez de modifier inutilement une chaîne déjà traduite : une ponctuation ou une reformulation mineure peut invalider une traduction existante. Lorsqu'une modification est nécessaire, fournissez le contexte aux traducteurs.

Ne prétendez pas qu'une langue est complète si son catalogue contient encore des chaînes manquantes ou obsolètes. Les traductions communautaires peuvent être livrées progressivement, avec une langue de repli cohérente.

## 12. Intégrer les contrôles dans la CI

La CI peut détecter les erreurs mécaniques sans remplacer la validation humaine.

Contrôles recommandés :

- vérifier la syntaxe des catalogues PO ;
- exécuter `msgfmt --check` sur chaque catalogue ;
- vérifier que le POT est à jour par rapport aux sources ;
- signaler les chaînes non traduites ;
- vérifier que les catalogues compilés sont inclus dans l'archive ;
- contrôler l'encodage UTF-8 des fichiers concernés.

Exemple de validation des catalogues :

```sh
set -euo pipefail

for catalog in po/*.po; do
    msgfmt --check --statistics \
        --output-file=/dev/null "$catalog"
done
```

Si le projet ne possède pas encore de traductions, n'ajoutez pas une chaîne de compilation artificielle : commencez par vérifier les chaînes marquées et le modèle POT. Ajoutez les étapes nécessaires au moment où les catalogues existent.

La CI ne doit pas échouer simplement parce qu'une langue communautaire est volontairement incomplète, sauf si le projet a défini explicitement un seuil de complétude. Distinguez les erreurs de syntaxe des statistiques de couverture.

## 13. Checklist accessibilité et internationalisation

- [ ] Chaque contrôle interactif possède un nom accessible pertinent.
- [ ] Les icônes seules ne portent pas une information essentielle.
- [ ] Toute l'interface de préférences est utilisable au clavier.
- [ ] Le focus reste visible et son ordre est logique.
- [ ] Les contrastes élevés et grandes tailles de texte sont vérifiés.
- [ ] Les animations ne sont pas indispensables à une action.
- [ ] Les préférences sont testées avec Orca.
- [ ] Les composants Shell sont testés séparément des fenêtres GTK.
- [ ] Le domaine gettext est cohérent avec les catalogues.
- [ ] Les chaînes visibles sont marquées pour traduction.
- [ ] Les pluriels utilisent ngettext.
- [ ] Les phrases ne sont pas assemblées par concaténation.
- [ ] Les dates et nombres respectent les locales.
- [ ] Les fichiers de traduction sont en UTF-8 et validés.
- [ ] Les catalogues nécessaires sont inclus dans l'archive.
- [ ] La CI distingue erreurs de format et traductions incomplètes.

## 14. Références officielles

- [GNOME HIG : accessibilité](https://developer.gnome.org/hig/guidelines/accessibility.html)
- [GNOME HIG : navigation clavier](https://developer.gnome.org/hig/guidelines/keyboard.html)
- [GNOME HIG : style et contraste](https://developer.gnome.org/hig/guidelines/ui-styling.html)
- [GTK 4 : accessibilité](https://docs.gtk.org/gtk4/section-accessibility.html)
- [GNOME JavaScript : traductions des extensions](https://gjs.guide/extensions/development/translations.html)
- [Documentation GNOME : accessibilité](https://developer.gnome.org/documentation/guidelines/accessibility.html)
- [Aide GNOME : technologies d'assistance](https://help.gnome.org/gnome-help/a11y.html)

Les API d'accessibilité disponibles dépendent du composant utilisé. GTK 4 et Libadwaita documentent leurs interfaces propres ; St et GNOME Shell ont un périmètre différent. Vérifiez toujours les possibilités réelles de la version cible.
