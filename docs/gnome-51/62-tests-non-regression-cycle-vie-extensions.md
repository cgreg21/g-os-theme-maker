# GNOME Shell 51 : tests de non-régression du cycle de vie des extensions

Le chapitre 61 vérifie la compatibilité d'une extension avec GNOME Shell 51 et ses feuilles de style. Ce chapitre va plus loin : il vérifie que l'extension reste propre après des activations, désactivations, changements de configuration et échecs répétés.

Le risque principal est l'accumulation d'effets de bord : acteurs oubliés, signaux encore connectés, sources GLib actives, feuilles CSS chargées plusieurs fois ou callbacks qui continuent à agir après la désactivation.

L'objectif est de détecter ces régressions avec une suite petite, déterministe et répétable.

## 1. Définir les invariants du cycle de vie

Avant d'écrire des tests, décrivez ce qui doit être vrai à chaque état.

- **Désactivée** : aucun acteur appartenant à l'extension, aucun signal connecté par elle, aucune source GLib qu'elle a créée, aucune action différée encore autorisée à modifier le Shell.
- **Activée** : exactement les ressources attendues sont présentes, les signaux nécessaires sont connectés une fois et les styles sont appliqués.
- **Après désactivation** : l'état observable revient à l'état initial, à l'exception des journaux de diagnostic et des données persistantes explicitement prévues.
- **Après réactivation** : le même état fonctionnel est obtenu, sans doublons ni références à l'ancienne activation.

Ces invariants sont plus utiles qu'un test qui vérifie seulement que `enable()` ne lève pas d'exception.

## 2. Attribuer les ressources à leur propriétaire

Chaque ressource doit avoir un propriétaire clair. Le code qui crée une ressource doit aussi savoir la détruire.

Recensez les catégories réellement utilisées par l'extension :

- acteurs St et objets Clutter ;
- signaux GObject ;
- sources GLib : timeout, idle et autres sources ;
- gestionnaires de raccourcis clavier ;
- gestionnaires de paramètres et de notifications ;
- feuilles de style chargées ;
- callbacks différés, promesses et opérations asynchrones ;
- fichiers temporaires, flux, cancellables et autres objets détenus.

Ne créez pas une couche de gestionnaire générique si l'extension n'a que deux ressources. Un champ par ressource suffit souvent. Si une classe auxiliaire possède réellement plusieurs ressources, elle doit gérer elle-même leur nettoyage.

## 3. Construire une fixture qui expose les fuites

Une fixture de test doit rendre visibles les effets de bord. Elle peut exposer des compteurs simples :

- nombre d'acteurs créés et détruits ;
- nombre de connexions et déconnexions de signaux ;
- nombre de sources ajoutées et retirées ;
- nombre de chargements et déchargements de feuilles ;
- nombre de callbacks exécutés après désactivation.

Ces compteurs sont des observations de test, pas une API de production. Gardez-les dans le code de fixture ou derrière un mécanisme de diagnostic explicitement réservé aux tests.

La fixture doit pouvoir être activée, désactivée et réactivée sans modifier le profil quotidien de l'utilisateur.

## 4. Répéter les transitions

Un test de base répète le cycle plusieurs fois dans le même processus Shell :

1. relever l'état initial ;
2. activer l'extension ;
3. vérifier le nombre et l'identité des ressources attendues ;
4. déclencher les interactions couvertes par le test ;
5. désactiver l'extension ;
6. vérifier que les ressources créées ont été retirées ;
7. attendre le traitement des événements déjà en file ;
8. vérifier qu'aucun callback obsolète n'a modifié l'interface ;
9. recommencer.

Utilisez un nombre fixe d'itérations, par exemple dix, pour obtenir un test rapide et reproductible. Un test de longue durée peut être ajouté séparément si un défaut dépend du temps.

Ne confondez pas répétition et stress test : commencez par des transitions déterministes avant d'augmenter le volume ou la durée.

## 5. Vérifier les signaux et les sources GLib

Pour chaque signal connecté, vérifiez que le chemin de désactivation le déconnecte. Pour chaque source GLib créée, conservez son identifiant et retirez-la lors de la désactivation.

La documentation de revue des extensions recommande de retirer toutes les sources créées, même si leur callback devait retourner `GLib.SOURCE_REMOVE`. Une source qui semble s'être terminée n'est pas une raison pour oublier son identifiant ou son nettoyage explicite.

Testez deux cas :

- désactivation avant le déclenchement d'un timeout ou d'une source idle ;
- désactivation après un premier déclenchement, lorsque la source est encore active ou a été reprogrammée.

Les callbacks doivent aussi vérifier que leur travail reste pertinent. Si une opération asynchrone peut se terminer après la désactivation, utilisez un mécanisme d'annulation ou un état de cycle de vie afin qu'elle ne touche plus l'interface.

Ne laissez pas une ancienne opération modifier les objets d'une nouvelle activation.

## 6. Tester les acteurs et les feuilles de style

À chaque activation, vérifiez que les acteurs attendus apparaissent une seule fois. À la désactivation, vérifiez qu'ils sont détruits ou retirés du parent auquel l'extension les avait ajoutés.

Pour les styles :

- confirmer que la feuille est chargée au moment prévu ;
- confirmer qu'une seconde activation ne crée pas une deuxième application involontaire ;
- confirmer que le retrait de l'extension retire son effet visuel ;
- réactiver et vérifier que les styles reviennent une seule fois ;
- examiner les classes ajoutées aux acteurs partagés et leur suppression.

Utilisez le mécanisme de chargement et de déchargement réellement employé par l'extension. Ne déduisez pas le retrait d'une feuille du seul fait que son fichier a été supprimé ou que l'objet JavaScript qui la représentait a été libéré.

Le test de style doit porter sur l'état calculé et le rendu lorsque l'environnement graphique est disponible. La simple absence d'une exception au chargement ne prouve pas que le style a été retiré.

## 7. Tester les changements de paramètres

Les changements de paramètres sont une source fréquente de doublons : un callback reconstruit un acteur sans détruire l'ancien, ou ajoute un timeout à chaque changement.

Pour chaque réglage qui modifie l'interface :

1. activer l'extension ;
2. relever le nombre de ressources ;
3. modifier le réglage ;
4. vérifier que les ressources sont mises à jour, pas dupliquées ;
5. modifier plusieurs fois le réglage ;
6. désactiver l'extension ;
7. vérifier le nettoyage complet.

Testez également les valeurs par défaut, les valeurs invalides ou absentes si elles sont possibles, et le retour à la valeur initiale.

N'ajoutez pas de tests pour des paramètres qui n'existent pas. Concentrez-vous sur les callbacks et les branches réellement présents dans le code.

## 8. Injecter des échecs aux points importants

Une extension peut échouer après avoir créé certaines ressources mais avant d'avoir terminé son activation. Les tests doivent vérifier que ce chemin partiel ne laisse pas de traces.

Introduisez des points d'échec contrôlés dans la fixture :

- après la création d'un acteur ;
- après une connexion de signal ;
- après l'ajout d'une source ;
- après le chargement d'une feuille ;
- pendant la préparation d'une ressource ;
- avant la fin de l'activation.

Après chaque échec, vérifiez le retour à l'état propre. La fixture peut utiliser des exceptions ou des résultats d'erreur déterministes, mais ne doit pas provoquer volontairement un crash du processus Shell dans la suite rapide.

Pour les erreurs qui ne peuvent être simulées sans interrompre le Shell, utilisez une VM dédiée et un test séparé, avec récupération automatique de l'environnement.

## 9. Vérifier l'ordre et l'idempotence du nettoyage

Le nettoyage doit respecter les dépendances entre ressources. Par exemple, un callback ne doit plus pouvoir accéder à un acteur après sa destruction.

Un ordre simple est souvent suffisant :

1. empêcher de nouvelles actions et marquer le cycle comme désactivé ;
2. annuler les opérations différées ;
3. retirer les sources GLib ;
4. déconnecter les signaux ;
5. retirer les acteurs et les widgets ;
6. décharger les feuilles de style ;
7. libérer les références détenues.

Adaptez cet ordre aux dépendances réelles. L'important est que les callbacks ne puissent pas réutiliser une ressource détruite.

Le nettoyage doit être idempotent autant que le contrat de l'extension le permet : un appel sur une ressource déjà absente ne doit pas produire d'erreur ou corrompre l'état. Ne supposez toutefois pas que GNOME appellera arbitrairement `disable()` plusieurs fois ; testez explicitement les chemins que votre code peut réellement emprunter.

## 10. Mesurer les fuites sans tests fragiles

Les compteurs de ressources sont généralement plus fiables qu'une mesure mémoire globale. La mémoire du processus Shell varie avec le cache, le ramasse-miettes et les autres composants du bureau.

Privilégiez des assertions directes :

- chaque acteur créé par la fixture est détruit ;
- chaque identifiant de source est retiré ;
- chaque connexion est déconnectée ;
- aucun callback de l'ancienne activation ne s'exécute ;
- aucune classe temporaire ne reste sur un acteur partagé ;
- chaque feuille de style possède un cycle de chargement/déchargement cohérent.

Une mesure mémoire peut compléter une campagne longue, mais ne doit pas être le seul critère de réussite. Comparez des tendances sur plusieurs cycles et évitez des seuils trop stricts qui varient selon le runner.

## 11. Organiser la CI

Conservez des jobs distincts pour limiter les faux diagnostics.

### Vérifications rapides

- lint JavaScript ;
- validation des métadonnées et ressources ;
- contrôle du paquet ;
- tests unitaires des petites fonctions sans Shell.

### Tests de cycle de vie

- Shell 51 et dépendances cohérentes ;
- installation de la fixture dans un environnement temporaire ;
- répétition activation/désactivation ;
- tests de paramètres et de callbacks différés ;
- injection d'échecs et vérification du nettoyage.

### Tests graphiques

- session GNOME isolée ;
- vérification des acteurs et styles avant, pendant et après activation ;
- captures des états pertinents ;
- contrôle du retour à l'apparence initiale.

Les tests nécessitant un Shell graphique ne doivent pas être présentés comme exécutés par un job purement statique. Utilisez des runners dédiés ou une VM et conservez les journaux comme artefacts.

## 12. Diagnostic et critères de régression

Chaque échec doit indiquer l'itération et la transition concernées. Enregistrez le compteur attendu, le compteur observé et la catégorie de ressource.

Exemples de diagnostics utiles :

- acteur encore présent après désactivation ;
- source GLib toujours enregistrée ;
- callback appelé après la désactivation ;
- classe CSS encore présente sur un acteur partagé ;
- feuille de style chargée deux fois ;
- ancienne opération asynchrone appliquée à la nouvelle activation.

Ne corrigez pas un test en augmentant arbitrairement les délais ou les tolérances. Identifiez d'abord la ressource qui n'a pas suivi son cycle de vie.

## 13. Checklist de non-régression

- [ ] Les ressources créées pendant `enable()` ont un propriétaire identifié.
- [ ] Chaque signal connecté est déconnecté.
- [ ] Chaque source GLib créée est retirée.
- [ ] Les callbacks différés ne touchent plus le Shell après désactivation.
- [ ] Les acteurs sont détruits ou retirés.
- [ ] Les feuilles de style sont retirées avec l'API appropriée.
- [ ] Les paramètres ne provoquent pas de doublons.
- [ ] Les cycles répétés donnent le même état fonctionnel.
- [ ] Les échecs partiels laissent un état propre.
- [ ] Les anciennes opérations ne modifient pas une nouvelle activation.
- [ ] Les tests graphiques sont réellement exécutés dans une session isolée.
- [ ] Les compteurs et journaux permettent de localiser la ressource fautive.

## 14. Références officielles

- [GNOME Shell 51 : guide de portage des extensions](https://gjs.guide/extensions/upgrading/gnome-shell-51.html)
- [Règles de revue des extensions GNOME](https://gjs.guide/extensions/review-guidelines/review-guidelines.html)
- [Bonnes pratiques de développement des extensions](https://gjs.guide/extensions/review-guidelines/best-practices.html)
- [Anatomie et cycle de vie d'une extension](https://gjs.guide/extensions/overview/anatomy.html)
- [Mises à jour et ruptures de compatibilité](https://gjs.guide/extensions/overview/updates-and-breakage.html)

Les règles de revue sont une base de qualité, pas un substitut à des tests. La suite doit reproduire les transitions et les ressources réellement utilisées par l'extension.
