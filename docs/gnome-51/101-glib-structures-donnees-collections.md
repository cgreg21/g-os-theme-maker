# GLib 2.91 : structures de données et collections

GLib fournit des collections génériques en C : tableaux dynamiques, tableaux de pointeurs, listes chaînées, files, tables de hachage, arbres et séquences. Elles évitent de réimplémenter les mécanismes de base, mais elles ne définissent pas toutes les mêmes règles de propriété mémoire ni les mêmes garanties de concurrence.

Ce chapitre suit la référence officielle « Data Structures » de GLib 2.91. Les noms des types, fonctions et macros restent inchangés.

## 1. Choisir une collection

Le choix dépend principalement de la manière dont les données sont parcourues et modifiées :

- **Accès par indice** : `GArray` pour des éléments de taille fixe, `GPtrArray` pour des pointeurs.
- **Octets modifiables** : `GByteArray`.
- **Octets immuables partagés** : `GBytes`.
- **Insertion et suppression autour d'un élément connu** : `GSList` ou `GList`.
- **File avec accès rapide aux deux extrémités** : `GQueue`.
- **Communication entre threads** : `GAsyncQueue`.
- **Recherche par clé** : `GHashTable`.
- **Association triée par clé** : `GTree`.
- **Arbre hiérarchique à nombre d'enfants variable** : `GNode`.
- **Séquence éditable avec itérateurs stables** : `GSequence`.

Ne choisissez pas une liste chaînée par habitude : un tableau dynamique est souvent plus simple et plus efficace lorsque les éléments sont parcourus fréquemment.

## 2. Tableaux dynamiques : GArray

Un `GArray` stocke des éléments de taille identique dans un tableau dont la capacité augmente automatiquement. La longueur logique est disponible dans `len`, et les éléments sont accessibles avec `g_array_index()`.

Création :

```c
GArray *values = g_array_new(FALSE, FALSE, sizeof(gint));

for (gint i = 0; i < 10; i++)
    g_array_append_val(values, i);

for (guint i = 0; i < values->len; i++)
    g_print("%d\n", g_array_index(values, gint, i));

g_array_unref(values);
```

Les deux premiers arguments de `g_array_new()` contrôlent respectivement la terminaison par zéro et la remise à zéro des nouveaux éléments. Le troisième indique la taille, en octets, d'un élément.

Les opérations principales sont :

- `g_array_append_val()` et `g_array_append_vals()` pour ajouter à la fin ;
- `g_array_prepend_val()` et `g_array_prepend_vals()` pour ajouter au début ;
- `g_array_insert_val()` et `g_array_insert_vals()` pour insérer à un indice ;
- `g_array_remove_index()` et `g_array_remove_range()` pour supprimer ;
- `g_array_set_size()` pour changer la longueur ;
- `g_array_sort()` et `g_array_sort_with_data()` pour trier ;
- `g_array_unref()` pour libérer une référence.

L'accès par indice est en O(1). Les insertions au milieu ou au début peuvent déplacer les éléments et coûtent O(n). L'ajout à la fin est généralement amorti, mais peut occasionnellement provoquer une réallocation.

Attention : si le tableau grandit, son champ `data` peut changer d'adresse. Ne conservez pas un pointeur vers un élément au-delà d'une opération susceptible de réallouer le tableau.

## 3. Tableaux de pointeurs : GPtrArray

`GPtrArray` stocke des pointeurs et expose notamment `pdata` et `len`. Il convient pour une collection d'objets dont la taille varie ou pour un inventaire de pointeurs.

```c
GPtrArray *items = g_ptr_array_new_with_free_func(g_object_unref);

g_ptr_array_add(items, g_object_ref(object));

GObject *first = g_ptr_array_index(items, 0);
g_print("Objet : %s\n", G_OBJECT_TYPE_NAME(first));

g_ptr_array_unref(items);
```

Dans cet exemple, le tableau possède une référence supplémentaire sur chaque objet ajouté. La fonction de destruction passée à `g_ptr_array_new_with_free_func()` libère cette référence lorsque l'élément est retiré ou lorsque le tableau est détruit.

La suppression par `g_ptr_array_remove_index_fast()` remplace l'élément supprimé par le dernier élément. L'ordre n'est donc pas conservé. La suppression classique conserve l'ordre, au prix du déplacement des pointeurs suivants.

Les fonctions utiles comprennent `g_ptr_array_add()`, `g_ptr_array_insert()`, `g_ptr_array_remove()`, `g_ptr_array_remove_index()`, `g_ptr_array_steal_index()`, `g_ptr_array_set_size()`, `g_ptr_array_sort()` et `g_ptr_array_unref()`.

Ne gardez pas de pointeur vers la zone `pdata` après une opération qui peut agrandir le tableau. Et ne confondez pas la propriété du tableau avec celle des objets pointés : sans fonction de destruction, libérer le tableau ne libère pas automatiquement les objets.

## 4. Données binaires : GByteArray et GBytes

`GByteArray` représente une séquence d'octets modifiable qui grandit automatiquement. Il est adapté à la construction progressive d'un tampon binaire.

```c
GByteArray *buffer = g_byte_array_new();
const guint8 header[] = { 0x47, 0x4E, 0x4F, 0x4D };

g_byte_array_append(buffer, header, sizeof header);

/* Le contenu peut encore être modifié ici. */

g_byte_array_unref(buffer);
```

Les opérations importantes sont `g_byte_array_append()`, `g_byte_array_prepend()`, `g_byte_array_set_size()`, `g_byte_array_remove_index()` et `g_byte_array_unref()`.

`GBytes` répond à un besoin différent : il représente une séquence d'octets immuable, référencée par compteur. Plusieurs composants peuvent partager les mêmes octets sans craindre qu'un autre composant les modifie ou déplace pendant qu'ils détiennent une référence.

```c
const guint8 payload[] = { 0x01, 0x02, 0x03 };
GBytes *bytes = g_bytes_new(payload, sizeof payload);

gsize size = 0;
const guint8 *data = g_bytes_get_data(bytes, &size);

g_print("Taille : %zu\n", size);

/* data reste valide tant que bytes est référencé. */
g_bytes_unref(bytes);
```

Les constructeurs `g_bytes_new()`, `g_bytes_new_static()`, `g_bytes_new_take()` et `g_bytes_new_with_free_func()` n'ont pas les mêmes règles de transfert de mémoire. Choisissez-les selon l'origine et la durée de vie du tampon.

Pour partager une région sans copie, `g_bytes_new_from_bytes()` crée une vue référencée sur une sous-région d'un autre `GBytes`. Pour comparer ou utiliser les octets comme clé de hachage, utilisez `g_bytes_equal()`, `g_bytes_compare()` et `g_bytes_hash()`.

Utilisez `GByteArray` lorsque le contenu doit évoluer ; utilisez `GBytes` lorsqu'il doit être stable et partagé.

## 5. Listes simplement chaînées : GSList

Une `GSList` est une liste à chaînage simple : chaque maillon contient une donnée et un pointeur vers le suivant. Elle consomme moins de mémoire par maillon qu'une `GList`, mais ne permet de parcourir la liste que dans un sens.

Une liste vide est représentée par `NULL`. Les fonctions d'insertion peuvent renvoyer une nouvelle tête : conservez toujours leur résultat.

```c
GSList *names = NULL;

names = g_slist_prepend(names, g_strdup("Ada"));
names = g_slist_prepend(names, g_strdup("Grace"));

for (GSList *item = names; item != NULL; item = item->next)
    g_print("%s\n", (gchar *) item->data);

g_slist_free_full(names, g_free);
```

`g_slist_prepend()` est en O(1). `g_slist_append()` doit parcourir la liste pour atteindre la fin et coûte O(n), sauf si le programme maintient lui-même un pointeur de fin. La recherche et l'accès par position sont également en O(n).

Les fonctions principales sont `g_slist_prepend()`, `g_slist_append()`, `g_slist_insert()`, `g_slist_remove()`, `g_slist_find()`, `g_slist_nth()`, `g_slist_length()`, `g_slist_reverse()`, `g_slist_sort()` et `g_slist_free_full()`.

## 6. Listes doublement chaînées : GList

Une `GList` relie chaque maillon à son précédent et à son suivant. Elle permet un parcours dans les deux sens et des insertions ou suppressions en O(1) lorsque le maillon concerné est déjà connu.

Comme pour `GSList`, la tête de liste est une valeur à conserver. Les fonctions qui ajoutent ou retirent le premier élément peuvent la modifier.

```c
GList *queue = NULL;

queue = g_list_append(queue, g_strdup("premier"));
queue = g_list_append(queue, g_strdup("second"));

for (GList *item = queue; item != NULL; item = item->next)
    g_print("%s\n", (gchar *) item->data);

g_list_free_full(queue, g_free);
```

Une liste simple ne mémorise ni sa longueur ni son dernier maillon. Si ces informations sont nécessaires, préférez `GQueue`.

Pour supprimer pendant un parcours, mémorisez le maillon suivant avant de supprimer le maillon courant. Sinon, le code risque de lire un maillon déjà libéré.

## 7. Files à double extrémité : GQueue

`GQueue` encapsule une liste doublement chaînée et conserve sa tête, sa queue et sa longueur. Il fournit ainsi des opérations pratiques pour ajouter ou retirer des éléments aux deux extrémités.

```c
GQueue queue = G_QUEUE_INIT;

g_queue_push_tail(&queue, g_strdup("tâche A"));
g_queue_push_tail(&queue, g_strdup("tâche B"));

while (!g_queue_is_empty(&queue)) {
    gchar *task = g_queue_pop_head(&queue);
    g_print("%s\n", task);
    g_free(task);
}

g_queue_clear(&queue);
```

Les fonctions utiles incluent `g_queue_push_head()`, `g_queue_push_tail()`, `g_queue_pop_head()`, `g_queue_pop_tail()`, `g_queue_peek_head()`, `g_queue_peek_tail()`, `g_queue_get_length()`, `g_queue_remove()` et `g_queue_clear_full()`.

`GQueue` n'est pas thread-safe. Si plusieurs threads doivent communiquer par messages, utilisez plutôt `GAsyncQueue`.

## 8. Files inter-threads : GAsyncQueue

`GAsyncQueue` est une file conçue pour être utilisée simultanément par plusieurs threads. Elle fournit sa propre synchronisation et son propre comptage de références.

Un producteur appelle `g_async_queue_push()`. Un consommateur appelle `g_async_queue_pop()` ; si aucun élément n'est disponible, le thread attend jusqu'à l'arrivée d'un élément.

```c
GAsyncQueue *messages = g_async_queue_new();

/* Producteur */
g_async_queue_push(messages, message);

/* Consommateur : attend si la file est vide. */
gpointer received = g_async_queue_pop(messages);

/* Après l'arrêt de tous les utilisateurs. */
g_async_queue_unref(messages);
```

Les variantes `g_async_queue_try_pop()` et `g_async_queue_timeout_pop()` permettent de ne pas attendre indéfiniment. Les fonctions suffixées par `_unlocked` supposent que le verrou de la file est déjà détenu ; dans le code courant, préférez les variantes qui gèrent elles-mêmes le verrouillage.

La file ne définit pas la propriété de vos messages. Décidez si le producteur transfère un objet au consommateur, partage une référence ou envoie une structure copiée. Cette règle doit être appliquée à chaque chemin, y compris à l'arrêt du programme.

Pour distribuer des tâches à un ensemble de threads de travail, examinez aussi `GThreadPool`, qui s'appuie sur une file asynchrone.

## 9. Tables de hachage : GHashTable

`GHashTable` associe des clés à des valeurs. Les recherches, insertions et suppressions sont en O(1) amorti dans le cas général, tandis que parcourir tous les éléments coûte O(n).

La table ne copie pas automatiquement les clés ni les valeurs. Elle conserve les pointeurs reçus ; le programme doit donc garantir leur validité ou fournir des fonctions de destruction.

```c
GHashTable *settings = g_hash_table_new_full(
    g_str_hash,
    g_str_equal,
    g_free,
    g_free
);

g_hash_table_insert(settings, g_strdup("theme"), g_strdup("dark"));

const gchar *theme = g_hash_table_lookup(settings, "theme");
if (theme != NULL)
    g_print("Thème : %s\n", theme);

g_hash_table_unref(settings);
```

Ici, `g_hash_table_new_full()` configure les fonctions qui détruisent les clés et valeurs possédées par la table. Chaque insertion transfère à la table les chaînes allouées avec `g_strdup()`.

Les opérations centrales sont `g_hash_table_insert()`, `g_hash_table_replace()`, `g_hash_table_lookup()`, `g_hash_table_lookup_extended()`, `g_hash_table_contains()`, `g_hash_table_remove()`, `g_hash_table_remove_all()`, `g_hash_table_foreach()` et `g_hash_table_unref()`.

L'ordre d'itération n'est pas défini. Ne l'utilisez pas pour afficher un ordre stable ou sérialiser des données déterministes. Si un ordre est nécessaire, copiez les clés dans une collection triée.

Pour une table représentant seulement un ensemble de clés, `g_hash_table_add()` et `g_hash_table_contains()` fournissent une interface adaptée.

## 10. Arbres de recherche : GTree

`GTree` conserve des associations clé/valeur ordonnées selon une fonction de comparaison. Il est utile lorsqu'il faut rechercher par clé tout en parcourant les éléments dans l'ordre.

Les opérations de recherche, insertion et suppression sont généralement en O(log n), avec des cas défavorables décrits dans la documentation. L'insertion maintient l'équilibrage et peut nécessiter un travail supplémentaire.

Les fonctions importantes sont `g_tree_new()`, `g_tree_new_with_data()`, `g_tree_insert()`, `g_tree_replace()`, `g_tree_lookup()`, `g_tree_remove()`, `g_tree_foreach()`, `g_tree_nnodes()` et `g_tree_unref()`.

La fonction de comparaison doit définir un ordre cohérent et stable pendant toute la durée de vie de l'arbre. Une clé modifiée après insertion peut rendre la structure incohérente du point de vue logique : retirez-la et réinsérez-la si son ordre change.

Lorsque les clés et valeurs doivent être libérées automatiquement, utilisez les constructeurs qui acceptent des fonctions de destruction, tels que `g_tree_new_full()`.

## 11. Arbres généraux : GNode

`GNode` représente un arbre n-aire : chaque nœud peut avoir plusieurs enfants. Contrairement à `GTree`, il ne trie pas automatiquement ses éléments et n'est pas une table de recherche ordonnée.

Il convient aux structures hiérarchiques telles qu'un arbre syntaxique, une arborescence de catégories ou une représentation de menus.

Les fonctions de construction incluent `g_node_new()`, `g_node_append()`, `g_node_prepend()`, `g_node_insert()` et leurs variantes qui créent directement un nœud avec une donnée.

Pour naviguer, utilisez `g_node_first_child()`, `g_node_last_child()`, `g_node_nth_child()`, `g_node_next_sibling()`, `g_node_prev_sibling()` et `g_node_get_root()`. Pour parcourir ou détruire un arbre, utilisez `g_node_traverse()`, `g_node_unlink()` et `g_node_destroy()`.

La destruction de la structure de nœuds ne doit pas être confondue avec la destruction des objets pointés par le champ `data`. Libérez ces objets avec une fonction de parcours ou un destructeur adapté.

## 12. Séquences éditables : GSequence

`GSequence` fournit une interface de séquence fondée sur des itérateurs. Son implémentation en arbre équilibré permet des opérations d'insertion, de suppression et d'accès à une position en O(log n) dans le cas général.

Un `GSequenceIter` représente une position entre deux éléments. Les itérateurs restent valides après la plupart des opérations, y compris le tri et certains déplacements entre séquences. L'itérateur pointant vers un élément est invalidé lorsque cet élément est supprimé.

Les fonctions principales sont `g_sequence_new()`, `g_sequence_append()`, `g_sequence_prepend()`, `g_sequence_insert_before()`, `g_sequence_get()`, `g_sequence_remove()`, `g_sequence_move()`, `g_sequence_sort()`, `g_sequence_search()` et `g_sequence_free()`.

Utilisez `GSequence` lorsque les modifications arbitraires dans une séquence sont fréquentes et que les itérateurs stables ont une valeur concrète. Pour une simple liste parcourue séquentiellement, une structure plus simple est préférable.

## 13. Chaînes référencées : GRefString

`GRefString` représente une chaîne C UTF-8 associée à un compteur de références. Plusieurs composants peuvent partager la même chaîne sans multiplier les copies.

Les fonctions `g_ref_string_new()`, `g_ref_string_new_intern()`, `g_ref_string_acquire()` et `g_ref_string_release()` contrôlent sa création, son partage et sa destruction. Une chaîne internée peut partager une instance avec une autre chaîne de même contenu tant qu'une référence existe.

Ce type est utile lorsque les mêmes chaînes sont conservées dans plusieurs objets ou caches. Pour une chaîne modifiée progressivement, utilisez plutôt `GString`. Pour une chaîne possédée par un seul composant, `g_strdup()` et `g_free()` restent souvent plus simples.

## 14. Propriété mémoire : la règle essentielle

Les collections GLib stockent souvent des pointeurs sans copier ce qu'ils désignent. Pour chaque collection, documentez trois décisions :

1. Qui possède la collection ?
2. Qui possède chaque élément ?
3. Quelle fonction détruit l'élément lors d'une suppression ou de la destruction de la collection ?

Quelques règles pratiques :

- `g_array_unref()` libère le conteneur, mais ne détruit pas les ressources référencées par les octets des éléments.
- `g_ptr_array_new_with_free_func()` permet d'associer une fonction de destruction à chaque pointeur.
- `g_slist_free_full()` et `g_list_free_full()` libèrent les données avec la fonction fournie.
- `g_hash_table_new_full()` et `g_tree_new_full()` permettent de définir les fonctions de destruction des clés et valeurs.
- `g_bytes_unref()` libère les octets lorsque la dernière référence disparaît, selon la fonction de libération définie à la construction.
- `g_async_queue_unref()` libère la file quand sa dernière référence est relâchée ; la propriété des messages reste une responsabilité du programme.

Évitez de mélanger des pointeurs statiques et des pointeurs alloués dynamiquement dans une même collection si le destructeur ne peut pas les distinguer.

## 15. Concurrence et synchronisation

La plupart des fonctions de manipulation des collections GLib ne synchronisent pas automatiquement les accès concurrents. Si plusieurs threads lisent et modifient simultanément la même collection, protégez les opérations avec un verrou adapté.

Même une lecture peut nécessiter une synchronisation si un autre thread peut supprimer ou remplacer l'élément consulté. Une référence vers un objet peut protéger sa durée de vie, mais ne rend pas la collection elle-même sûre pour les accès concurrents.

`GAsyncQueue` constitue une exception prévue pour la communication inter-threads. Pour les autres collections, utilisez un mutex ou transférez les données à un seul thread propriétaire.

## 16. Critères de sélection KISS

- Commencez par `GPtrArray` pour une collection d'objets parcourue par indice.
- Choisissez `GArray` pour des valeurs de taille fixe.
- Préférez `GHashTable` pour une recherche par clé.
- Choisissez `GQueue` pour une file locale à un thread.
- Utilisez `GAsyncQueue` uniquement lorsqu'une file partagée entre threads est réellement nécessaire.
- Choisissez `GTree` si l'ordre des clés est nécessaire.
- Réservez `GSequence` aux séquences fréquemment modifiées où ses itérateurs apportent un avantage.
- N'utilisez pas `GList` ou `GSList` simplement parce qu'elles sont historiquement courantes.

## Sources officielles

- [GLib 2.91 — Data Structures](https://docs.gtk.org/glib/data-structures.html)
- [GArray](https://docs.gtk.org/glib/struct.Array.html)
- [GPtrArray](https://docs.gtk.org/glib/struct.PtrArray.html)
- [GBytes](https://docs.gtk.org/glib/struct.Bytes.html)
- [GHashTable](https://docs.gtk.org/glib/struct.HashTable.html)
- [GTree](https://docs.gtk.org/glib/struct.Tree.html)
- [GAsyncQueue](https://docs.gtk.org/glib/struct.AsyncQueue.html)
- [GSequence](https://docs.gtk.org/glib/struct.Sequence.html)
- [Writing GLib Applications](https://docs.gtk.org/glib/programming.html)

La référence consultée est celle de GLib 2.91.0. Ce chapitre est un guide français de synthèse fondé sur la documentation officielle ; il ne prétend pas remplacer ni reproduire intégralement chaque référence API.
