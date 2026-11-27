# GNOME Shell 51 : maintenance, migrations et gestion des versions des extensions

Une extension ne se maintient pas uniquement en corrigeant les erreurs visibles. Elle doit évoluer avec GNOME Shell, GJS, GTK et les outils de distribution sans perdre les réglages ni les données de ses utilisateurs.

Ce chapitre définit une méthode volontairement simple : annoncer uniquement les versions réellement testées, isoler les changements incompatibles, rendre les migrations explicites et conserver un chemin de retour arrière.

## 1. Définir une politique de compatibilité

GNOME Shell expose aux extensions des interfaces internes qui ne constituent pas une API stable à long terme. Une extension doit donc être vérifiée à chaque nouvelle version majeure du Shell.

La politique du projet doit préciser :

- les versions de GNOME Shell effectivement prises en charge ;
- les versions de GJS et de GTK nécessaires ;
- les distributions et environnements réellement testés, si cette précision est utile ;
- les versions qui ne reçoivent plus de correctifs ;
- la procédure de signalement d'une incompatibilité.

Dans `metadata.json`, la liste `shell-version` doit correspondre aux versions stables testées. N'ajoutez pas une version simplement parce que l'extension semble fonctionner ou parce qu'une modification de métadonnées suffit à la faire apparaître comme compatible.

Une extension peut conserver une compatibilité avec plusieurs versions si son code et ses tests le démontrent. Évitez toutefois les branches conditionnelles dispersées dans tout le projet. Regroupez les différences indispensables dans un point clairement identifié.

## 2. Suivre les évolutions de GNOME Shell et GJS

À chaque nouvelle version majeure :

1. lire le guide de portage GJS correspondant ;
2. examiner les changements de GNOME Shell, Mutter et des bibliothèques utilisées ;
3. rechercher les API supprimées, dépréciées ou dont la signature a changé ;
4. adapter le code ;
5. exécuter les tests sur la nouvelle version ;
6. mettre à jour les métadonnées seulement après validation.

Le guide GNOME Shell 51 illustre cette démarche : certaines propriétés St ont été supprimées, des contrôleurs d'événements modernes sont recommandés et plusieurs API internes ont évolué. Une mise à jour de métadonnées ne remplace donc pas une revue du code.

Ne vous appuyez pas sur les méthodes privées du Shell comme si elles étaient garanties. Si une API publique ou une solution documentée existe, privilégiez-la. Lorsqu'une API interne est incontournable, documentez son usage et le test qui détecte sa régression.

Les avertissements de dépréciation doivent être traités avant qu'une API soit supprimée. Évitez de masquer globalement les avertissements : ils constituent un signal de maintenance.

## 3. Maintenir une matrice de versions testées

La matrice doit rester courte et refléter les environnements disponibles dans le projet.

Pour chaque version annoncée, vérifiez au minimum :

- chargement et activation de l'extension ;
- désactivation et nettoyage des ressources ;
- ouverture du processus de préférences ;
- lecture et écriture des réglages ;
- interactions principales ;
- absence d'erreurs pertinentes dans les journaux.

Exécutez les tests dans une session GNOME isolée lorsque cela est possible. Une session imbriquée avec le devkit Mutter évite de perturber le bureau de travail et rend les résultats plus reproductibles.

Une version déclarée compatible doit avoir un résultat de test identifiable : version exacte, commit testé, environnement et résultat. Si une version n'est plus testable, ne présentez pas cette compatibilité comme récemment vérifiée.

## 4. Faire évoluer les métadonnées sans ambiguïté

Les métadonnées décrivent l'identité et le périmètre de l'extension. Modifiez-les avec le code correspondant, dans le même changement fonctionnel.

Contrôlez notamment :

- l'UUID, qui doit rester stable pour une extension existante ;
- le nom et la description ;
- l'URL de suivi du projet ;
- la liste des versions de Shell testées ;
- l'identifiant du schéma GSettings, s'il est déclaré ;
- les informations de licence et les fichiers distribués.

Ne changez pas l'UUID pour publier une simple nouvelle version : cela ferait traiter l'extension comme un produit différent et pourrait laisser les anciennes préférences derrière elle.

Une modification de métadonnées ne doit pas servir à contourner une incompatibilité réelle. Si le code n'est pas compatible, corrigez-le ou retirez temporairement la version de la liste prise en charge.

## 5. Concevoir les évolutions GSettings

Le schéma GSettings fait partie du contrat de configuration de l'extension. Une clé existante peut être utilisée par le processus Shell, le processus de préférences, des scripts de diagnostic ou des outils externes.

Avant de modifier une clé, identifiez ses usages et son type. Une clé ne doit pas être renommée ou supprimée comme un simple détail interne.

Règles pratiques :

- ajouter une clé avec une valeur par défaut sûre est généralement préférable ;
- conserver le type d'une clé existante ;
- ne pas réutiliser un ancien nom pour une signification différente ;
- ne supprimer une clé qu'après avoir défini le sort des données existantes ;
- synchroniser les changements du schéma et du code dans le même commit.

Si une valeur doit changer de type, créez une nouvelle clé, migrez l'ancienne valeur puis cessez progressivement d'utiliser l'ancien nom. Ne tentez pas de lire une ancienne valeur avec un type incompatible.

## 6. Écrire des migrations idempotentes

Une migration est idempotente lorsqu'elle peut être exécutée plusieurs fois sans dégrader les données ni répéter une transformation.

Pour une migration versionnée, conservez une version de configuration dans un emplacement documenté. Au démarrage, comparez cette version à celle attendue et appliquez uniquement les étapes manquantes.

Exemple de principe :

```js
function migrateSettings(settings) {
    const currentVersion = settings.get_uint('config-version');

    if (currentVersion < 1) {
        // Première migration : initialiser les nouveaux réglages.
        settings.set_boolean('show-indicator', true);
    }

    if (currentVersion < 2) {
        // Deuxième migration : convertir une ancienne préférence.
        // Ne pas écraser une valeur déjà définie par l'utilisateur.
    }

    if (currentVersion < 2)
        settings.set_uint('config-version', 2);
}
```

Cet exemple illustre le mécanisme, pas un schéma prêt à copier : adaptez les noms, types et conditions à votre extension. Si une étape peut échouer, ne marquez pas la migration comme terminée avant que ses opérations indispensables aient réussi.

Une migration doit :

- préserver les valeurs personnalisées ;
- distinguer une valeur absente d'une valeur explicitement définie ;
- ne pas écraser un réglage récent avec une valeur par défaut ;
- être sûre en cas d'interruption puis de nouvelle exécution ;
- être testée depuis chaque version de configuration encore prise en charge.

Ne supprimez pas immédiatement les anciennes clés. Gardez-les tant que la migration et la période de compatibilité l'exigent.

## 7. Préserver les données et prévoir le retour arrière

La désinstallation de l'extension, sa désactivation et une mise à jour sont trois opérations différentes.

Ne supprimez pas les préférences utilisateur lors de la désactivation. Ne supprimez pas non plus les données persistantes lors d'une mise à jour normale.

Avant une migration destructive ou difficilement réversible :

- sauvegardez les valeurs concernées lorsque cela est pertinent ;
- vérifiez les données avant de les convertir ;
- conservez l'ancienne valeur jusqu'à validation ;
- documentez les limites d'un retour à une version précédente.

Une ancienne version du code peut ne pas comprendre un nouveau format de configuration. Le retour arrière doit donc être testé, ou explicitement déclaré non pris en charge pour une migration donnée.

Ne promettez pas une restauration automatique si le projet ne possède pas de mécanisme fiable pour la réaliser.

## 8. Maintenir séparément les préférences

Depuis GNOME 45, les préférences d'extension utilisent les modules JavaScript standard et GTK 4 avec Libadwaita. Elles s'exécutent dans un processus distinct de GNOME Shell.

Cette séparation impose de vérifier les deux côtés :

- le processus Shell lit les réglages et applique leur effet ;
- le processus de préférences présente les valeurs et les modifie ;
- les deux utilisent le même schéma et les mêmes types ;
- les erreurs du processus de préférences sont diagnostiquées dans ses propres journaux.

Après une modification du schéma, vérifiez que le dialogue de préférences fonctionne encore et que les changements sont immédiatement ou correctement répercutés dans le Shell.

Ne placez pas la logique métier dans le code de l'interface de préférences. Gardez les préférences simples et limitez le partage de code aux fonctions réellement communes.

## 9. Gérer les dépendances et les licences

Réexaminez les dépendances lors de chaque cycle de maintenance.

Pour chacune, vérifiez qu'elle est encore nécessaire, compatible avec les versions annoncées, maintenue et distribuable dans les conditions du projet. Évitez d'ajouter une bibliothèque pour une opération que GJS ou les API GNOME fournissent déjà.

Conservez les licences et notices requises. Lorsqu'une dépendance est supprimée ou remplacée, mettez à jour les fichiers de licence, les mentions et les scripts de construction.

Ne téléchargez pas une dépendance non épinglée à chaque exécution de publication. Les versions utilisées par la CI doivent être explicites lorsque leur évolution peut changer le résultat.

## 10. Documenter les changements incompatibles

Chaque version publiée doit disposer de notes compréhensibles.

Mentionnez :

- les fonctionnalités ajoutées ou supprimées ;
- les corrections importantes ;
- les versions GNOME Shell prises en charge ;
- les changements de préférences ou de schéma ;
- les migrations exécutées ;
- les incompatibilités connues ;
- les actions éventuellement nécessaires de la part de l'utilisateur.

Signalez clairement les changements qui modifient le comportement ou les réglages. Ne présentez pas une migration automatique comme transparente si elle peut modifier une préférence visible.

Les changements incompatibles doivent être annoncés avant la publication lorsque cela est possible. Une note de version doit décrire les conséquences, pas seulement la liste des fichiers modifiés.

## 11. Organiser le support et les correctifs

Un signalement utile doit contenir la version de l'extension, la version de GNOME Shell et de GJS, les étapes de reproduction et les messages d'erreur pertinents.

Demandez aux utilisateurs de retirer les informations personnelles ou sensibles des journaux avant de les partager. Ne demandez jamais de jeton, mot de passe ou fichier de configuration privé.

Classez les problèmes selon leur impact :

- blocage du Shell ou impossibilité de démarrer ;
- perte ou corruption de préférences ;
- fonctionnalité principale indisponible ;
- régression limitée ;
- amélioration ou demande d'évolution.

Corrigez d'abord les problèmes de stabilité et de perte de données. Une branche corrective doit rester limitée aux corrections nécessaires ; évitez d'y introduire une refonte sans rapport avec le problème.

Conservez un lien entre le ticket, le commit correctif, les tests et la version publiée.

## 12. Définir la fin du support

Le projet doit indiquer quelles versions reçoivent encore des correctifs. La fin de support ne doit pas être implicite.

Lorsqu'une version de GNOME Shell n'est plus maintenue :

- retirez-la de la matrice des versions testées si elle ne peut plus être vérifiée ;
- indiquez la dernière version de l'extension qui la prenait en charge ;
- conservez les notes de migration utiles ;
- évitez de maintenir du code spécifique devenu inutile, sauf besoin concret.

Ne supprimez pas brutalement une compatibilité encore utilisée sans annoncer la décision et ses conséquences.

## 13. Checklist de maintenance

- [ ] Les versions de Shell annoncées ont été testées.
- [ ] Le guide de portage GJS de la version cible a été consulté.
- [ ] Les API dépréciées et supprimées ont été traitées.
- [ ] Les métadonnées correspondent au code réellement compatible.
- [ ] L'UUID historique est conservé.
- [ ] Les changements de schéma sont compatibles ou migrés explicitement.
- [ ] Les migrations sont idempotentes et testées depuis les anciennes versions prises en charge.
- [ ] Les préférences sont vérifiées dans leur processus séparé.
- [ ] Les réglages utilisateur ne sont pas effacés lors d'une désactivation ou mise à jour.
- [ ] Le retour arrière est testé ou ses limites sont documentées.
- [ ] Les dépendances et licences sont à jour.
- [ ] Les notes de version décrivent les changements incompatibles.
- [ ] Les règles de support et de fin de support sont publiées.

## 14. Références officielles

- [Guide de portage GNOME Shell 51](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Documentation des extensions GNOME JavaScript](https://gjs.guide/extensions/)
- [Préférences et GSettings](https://gjs.guide/extensions/development/preferences.html)
- [Règles de revue des extensions GNOME](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [Documentation GLib GSettings](https://docs.gtk.org/gio/class.Settings.html)

Le guide de portage doit être consulté à chaque mise à niveau majeure. Les détails d'API et les recommandations peuvent évoluer : la documentation correspondant à la version testée prévaut sur un ancien exemple.
