# GNOME Shell 51 : sécurité et robustesse des extensions

Les chapitres 61 à 64 vérifient la compatibilité, le cycle de vie, les performances et l'accessibilité. Ce chapitre examine les risques introduits lorsqu'une extension reçoit des données, lit des fichiers, communique avec des services ou lance des opérations externes.

Une extension GNOME Shell s'exécute dans le processus du Shell. Elle n'est pas isolée comme une application Flatpak simplement parce qu'elle est distribuée sous forme d'archive. Une erreur ou un comportement malveillant peut donc affecter la session de bureau et les données accessibles au compte utilisateur.

L'objectif est de réduire la surface d'attaque, de rendre les opérations explicites et de vérifier les cas d'échec. Les règles de revue de GNOME Extensions constituent une base importante, mais elles ne remplacent pas l'audit et les tests du développeur.

## 1. Définir le modèle de menace

Avant d'ajouter une fonction sensible, identifiez les données manipulées, leur origine et les conséquences possibles d'une erreur.

Pour chaque fonctionnalité, posez les questions suivantes :

- quelles données sont lues ou modifiées ?
- qui contrôle leur contenu : utilisateur, fichier, service D-Bus ou réseau ?
- quelles opérations sont déclenchées avec ces données ?
- l'opération peut-elle lancer un programme, modifier un réglage ou transmettre une information ?
- que se passe-t-il si la donnée est absente, invalide ou volontairement malformée ?
- l'action est-elle visible et déclenchée explicitement par l'utilisateur ?

Distinguez les risques réels des hypothèses théoriques. Une extension qui affiche une information locale n'a pas le même périmètre qu'une extension qui lit le presse-papiers, contacte un serveur et lance des commandes.

Documentez les limites de confiance au niveau des fonctions concernées. Une simple liste des fonctionnalités ne suffit pas à expliquer les données et les opérations sensibles.

## 2. Réduire la surface d'attaque

La règle la plus efficace reste de ne pas ajouter de mécanisme dont l'extension n'a pas besoin.

- préférez les API GNOME et GLib aux commandes externes ;
- évitez les dépendances et scripts embarqués non indispensables ;
- ne téléchargez pas et n'exécutez pas de code à la volée ;
- n'ajoutez pas de serveur local ou de service réseau sans nécessité démontrée ;
- limitez les fichiers lus ou écrits aux emplacements nécessaires ;
- ne modifiez pas le comportement d'autres extensions ni le système d'extensions ;
- gardez le code lisible et facile à examiner.

Les scripts et binaires externes sont fortement déconseillés par les règles de revue. Une extension ne doit pas embarquer de binaire exécutable ou de bibliothèque native. Si un processus externe est réellement indispensable, justifiez ce choix, contrôlez ses arguments et prévoyez son arrêt propre.

N'introduisez pas une couche de sécurité abstraite qui masque les opérations. Une fonction explicite et courte est généralement plus facile à auditer.

## 3. Valider toutes les entrées

Toute donnée provenant d'un réglage, d'un fichier, d'un service, d'une URI ou d'une interaction doit être considérée comme non fiable jusqu'à sa validation.

Validez au plus près de son point d'entrée :

- le type attendu ;
- la présence de la valeur ;
- les limites numériques ;
- la longueur des chaînes ;
- les valeurs autorisées dans une liste fermée ;
- le format des chemins et des URI ;
- la cohérence entre plusieurs paramètres.

Ne faites pas confiance à une valeur simplement parce qu'elle provient de GSettings. Un ancien schéma, une modification manuelle ou une migration incomplète peut produire un état inattendu.

Exemple de validation d'un intervalle :

```js
function normalizeInterval(value) {
    if (!Number.isFinite(value))
        return 30;

    return Math.min(300, Math.max(5, Math.trunc(value)));
}
```

La valeur par défaut doit être sûre et cohérente avec l'interface. Ne transformez pas silencieusement une entrée invalide en une action plus permissive.

Pour une liste de choix, utilisez une liste blanche explicite plutôt qu'une expression régulière permissive. Refusez les valeurs inconnues et expliquez le problème lorsque l'utilisateur peut corriger la configuration.

## 4. Manipuler les chemins et les fichiers

Un nom de fichier ou un chemin reçu depuis une préférence ou une source externe ne doit pas être utilisé aveuglément.

- résolvez le chemin avec les API de fichiers adaptées ;
- contrôlez qu'il se trouve dans le répertoire autorisé ;
- refusez les chemins inattendus et les traversées de répertoires ;
- distinguez fichier absent, accès refusé et contenu invalide ;
- limitez la taille des données lues ;
- évitez d'écraser un fichier existant sans action explicite ;
- ne suivez pas aveuglément un lien symbolique si le périmètre doit rester strict.

Pour les fichiers de configuration, privilégiez un format simple et une validation de schéma. Ne désérialisez pas des données avec un mécanisme qui peut instancier ou exécuter des objets arbitraires.

Les erreurs de lecture et d'écriture doivent être traitées. Une exception ne doit pas laisser l'extension dans un état partiellement initialisé ou bloquer la boucle principale.

## 5. Éviter les injections de commandes

La concaténation de chaînes pour construire une commande est une source classique d'injection.

Ne construisez jamais une ligne de commande à partir d'une chaîne contenant des données utilisateur. Si un sous-processus est inévitable, utilisez une API qui accepte un exécutable et une liste d'arguments séparés, sans interpréteur de commandes.

Principes à respecter :

1. choisir un exécutable fixe et connu ;
2. transmettre chaque argument séparément ;
3. valider les valeurs selon le format attendu ;
4. ne jamais passer une chaîne construite à `sh -c`, `bash -c` ou un équivalent ;
5. éviter les privilèges élevés ;
6. gérer le code de retour, les erreurs et la durée de vie du processus.

Ne considérez pas l'échappement manuel comme un substitut à une API d'arguments séparés. Les règles de citation varient selon le shell et le contexte.

Une extension ne doit pas lancer de commande privilégiée à partir d'un chemin ou d'un script modifiable par l'utilisateur. Les règles de revue déconseillent fortement les sous-processus privilégiés et imposent des conditions strictes lorsqu'ils sont indispensables.

## 6. Encadrer les communications D-Bus et réseau

Une communication D-Bus ne rend pas automatiquement la donnée reçue fiable. Vérifiez le type, la structure, la taille et la sémantique des réponses.

- ciblez le service et l'interface attendus ;
- contrôlez les erreurs de méthode et les délais ;
- ne supposez pas que le service est toujours disponible ;
- évitez les appels synchrones bloquants dans le Shell ;
- annulez ou ignorez les réponses devenues obsolètes ;
- ne transmettez que les informations nécessaires.

Si une fonction utilise le réseau, expliquez clairement pourquoi et quelles données quittent la machine. N'envoyez aucune donnée de télémétrie ou de suivi d'utilisation : les règles de GNOME Extensions interdisent les outils de télémétrie qui suivent les utilisateurs et partagent leurs données en ligne.

Utilisez TLS via les bibliothèques adaptées lorsque le réseau est nécessaire. Ne désactivez pas la validation des certificats et ne placez pas de secret dans le code source, les journaux ou les paramètres exportés.

Une extension n'est pas un gestionnaire de secrets. Si une fonction exige un jeton ou un mot de passe, réévaluez son architecture et utilisez un mécanisme système approprié plutôt qu'un stockage en clair.

## 7. Protéger le presse-papiers et les données privées

L'accès au presse-papiers peut exposer des mots de passe, des jetons, des adresses ou des informations personnelles.

Si l'extension accède au presse-papiers :

- déclarez explicitement cet accès dans sa description ;
- ne lisez pas le contenu en arrière-plan sans nécessité ;
- ne transmettez jamais son contenu à un tiers sans action explicite de l'utilisateur ;
- ne fournissez pas de raccourci clavier par défaut qui interagit avec le presse-papiers ;
- ne conservez pas son contenu au-delà de l'action demandée ;
- évitez de l'écrire dans les journaux ou les fichiers de diagnostic.

La même prudence s'applique aux noms de fenêtres, notifications, titres de documents et autres informations visibles dans la session. Une donnée accessible au Shell n'est pas nécessairement destinée à être exportée.

## 8. Respecter les frontières entre Shell et préférences

Le processus des préférences est distinct du processus GNOME Shell. Gardez cette séparation.

- `extension.js` utilise les API Shell telles que St, Clutter et Meta ;
- `prefs.js` utilise GTK et les bibliothèques de préférences ;
- les modules partagés restent indépendants des bibliothèques réservées à l'un de ces processus ;
- les données échangées passent par des réglages ou des formats explicites.

N'importez pas Clutter, Meta, St ou Shell dans le processus des préférences. Ne supposez pas qu'un objet JavaScript créé dans un processus peut être partagé avec l'autre.

Cette séparation améliore la stabilité autant que la sécurité : elle limite les effets de bord et rend les données échangées plus faciles à contrôler.

## 9. Gérer les sessions et les événements sensibles

Le mode de session `unlock-dialog` doit rester exceptionnel. Ne le déclarez que si la fonction ne peut réellement pas fonctionner autrement lorsque l'écran est verrouillé.

Si ce mode est nécessaire :

- expliquez la raison dans le code et les métadonnées ;
- déconnectez tous les signaux liés au clavier dans ce mode ;
- vérifiez que les informations privées ne sont pas exposées sur l'écran verrouillé ;
- testez le verrouillage, le déverrouillage et la désactivation ;
- ne désactivez pas sélectivement les contrôles du système d'extensions.

Une extension ordinaire doit rester inactive lorsque la session ne correspond pas à son usage prévu. Ne détournez pas les événements globaux du Shell pour contourner les protections de la session.

## 10. Traiter les erreurs sans divulguer de données

Les journaux sont utiles pour diagnostiquer un défaut, mais ils peuvent révéler des informations privées ou produire un volume excessif.

- journalisez le contexte technique utile, pas le contenu privé ;
- ne consignez pas les jetons, mots de passe ou données du presse-papiers ;
- évitez un message à chaque passage dans un callback fréquent ;
- utilisez des messages d'erreur compréhensibles ;
- distinguez une erreur récupérable d'un état incohérent ;
- restaurez un état sûr après un échec.

Ne masquez pas toutes les exceptions avec un bloc `catch` vide. Traitez l'erreur attendue et signalez les autres avec suffisamment de contexte pour les diagnostiquer, sans exposer de données sensibles.

Le chemin d'échec doit respecter le cycle de vie : les objets créés avant l'erreur doivent être détruits et les signaux déconnectés. Réutilisez les invariants du chapitre 62.

## 11. Vérifier les métadonnées et les dépendances

Le paquet distribué doit contenir uniquement les fichiers nécessaires et déclarer correctement son identité.

Contrôlez notamment :

- l'UUID et le nom de l'extension ;
- les versions de GNOME Shell réellement testées ;
- les modes de session strictement nécessaires ;
- le schéma GSettings et son identifiant ;
- les licences et attributions des composants réutilisés ;
- les URL de support et de documentation ;
- l'absence de secrets, de fichiers de développement et de binaires inutiles.

N'intégrez pas de dépendance téléchargée à l'exécution sans action explicite de l'utilisateur. Verrouillez les versions des outils de développement lorsque le projet en dépend et examinez les changements de dépendances avant leur mise à jour.

Les règles de revue exigent un code lisible et non obfusqué. Un paquet compact mais incompréhensible est plus difficile à auditer qu'un paquet légèrement plus long et bien organisé.

## 12. Construire une checklist d'audit

Avant une publication, effectuez une revue courte et concrète :

- [ ] Les données externes sont validées à leur point d'entrée.
- [ ] Les valeurs numériques, chaînes, chemins et URI ont des limites.
- [ ] Les fichiers manipulés restent dans le périmètre prévu.
- [ ] Aucune commande n'est construite par concaténation.
- [ ] Les sous-processus sont absents ou strictement justifiés.
- [ ] Les communications D-Bus et réseau traitent les erreurs et délais.
- [ ] Aucune donnée privée n'est envoyée ou journalisée sans raison explicite.
- [ ] L'accès au presse-papiers est déclaré et limité.
- [ ] Aucun outil de télémétrie ou de suivi utilisateur n'est présent.
- [ ] Les processus Shell et préférences respectent leurs frontières.
- [ ] Les modes de session sont limités au strict nécessaire.
- [ ] Les erreurs laissent l'extension dans un état sûr.
- [ ] Les métadonnées, licences et dépendances sont vérifiées.
- [ ] Le paquet ne contient aucun secret ni binaire inutile.
- [ ] Le code reste lisible et auditable.

## 13. Intégrer les contrôles dans la CI

Automatisez les vérifications déterministes sans transformer la CI rapide en audit coûteux.

### Vérifications rapides

- analyse syntaxique et lint JavaScript ;
- validation JSON de `metadata.json` ;
- validation des schémas GSettings ;
- recherche de secrets et de fichiers interdits ;
- recherche de motifs dangereux comme `eval`, `new Function`, `sh -c` et les concaténations de commandes ;
- vérification des licences et de l'inventaire du paquet.

Une recherche textuelle de motif ne prouve pas qu'un code est vulnérable. Elle doit produire une revue ciblée et non une interdiction aveugle de chaque occurrence.

### Tests d'intégration

- entrées absentes, invalides, trop longues et hors limites ;
- fichiers manquants, non accessibles ou malformés ;
- service D-Bus absent ou réponse incorrecte ;
- échec et expiration d'un sous-processus éventuel ;
- désactivation pendant une opération asynchrone ;
- vérification qu'aucune donnée privée n'apparaît dans les journaux.

### Revue avant publication

Examinez manuellement les changements qui touchent au réseau, au presse-papiers, aux processus externes, aux modes de session et aux données privées. Conservez les résultats des contrôles et les versions des outils utilisés.

La CI ne remplace ni la revue de code ni la compréhension du comportement de l'extension. Elle aide à repérer les erreurs répétitives et à empêcher qu'un contrôle déjà établi disparaisse.

## 14. Références officielles

- [GNOME Shell Extensions : règles de revue](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [GNOME Shell Extensions : bonnes pratiques](https://gjs.guide/extensions/review-guidelines/best-practices.html)
- [GNOME Extensions : présentation et sécurité](https://extensions.gnome.org/about/)
- [GNOME Shell Extensions : mises à jour et régressions](https://gjs.guide/extensions/overview/updates-and-breakage.html)

Les règles de revue évoluent. Vérifiez leur version courante avant une publication et traitez ce chapitre comme une méthode d'audit, pas comme une garantie de sécurité. Une extension reste du code exécuté dans la session de l'utilisateur : la simplicité, la transparence et la minimisation des données sont les protections les plus efficaces.
