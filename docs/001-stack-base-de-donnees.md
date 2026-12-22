Décision 001 : stack de la base de données
Date : 21/12/2026
Statut : adoptée par l'équipe (à présenter à M. Hacid avec le premier état du PoC)
Contexte
Le PoC doit stocker les publications HAL des labos membres d'un GDR (pilote : MaDICS, 6 labos, 2020-2024), avec leurs auteurs, structures, pays, domaines et projets de financement, puis calculer des indicateurs de collaboration internationale.

Contraintes :

Volume faible : de l'ordre de 10 000 publications pour le pilote (LIRIS seul : 1 967 sur 2020-2024), quelques centaines de milliers de lignes même étendu à une dizaine de GDR.
Modèle très relationnel : liens plusieurs à plusieurs entre publications, auteurs, structures, pays, labos, GDR et projets.
Un seul écrivain (le script de collecte), des requêtes d'analyse en lecture.
Reproductibilité : un tiers doit pouvoir relancer la collecte et reconstruire la base.
Décision
Brique	Choix
Langage	Python 3.10 ou plus
Base	SQLite (module sqlite3 de la bibliothèque standard)
Schéma	SQL écrit à la main dans schema.sql, sans ORM
Source de vérité	JSON brut des réponses HAL conservé dans data/raw/
Collecte	requests, requêtes paginées avec pauses
Analyse	pandas, plotly, Jupyter ; export CSV des arêtes pour Gephi
Environnement	requirements.txt (pas de Docker pour l'instant)
Justification
SQLite plutôt que PostgreSQL : la base est un fichier, sans serveur à installer ni à configurer ; un tiers clone le dépôt, installe requirements.txt et lance les scripts. SQLite offre ce dont les requêtes ont besoin : jointures, CTE récursives (hiérarchie des structures), fonctions de fenêtrage, JSON. Le volume est très en dessous de ses limites.
SQL à la main plutôt qu'un ORM : le schéma et les requêtes restent lisibles tels quels, ce qui facilite leur présentation dans le rapport et leur vérification. Le SQL utilisé reste standard, donc portable vers PostgreSQL.
JSON brut conservé : la base peut être supprimée et reconstruite sans réinterroger HAL ; on garde une trace exacte de ce que l'API a renvoyé.
Indicateurs en vues SQL : le caractère international d'une publication et le niveau de confiance du rattachement (fort, moyen, faible) sont calculés par des vues, pas stockés. On collecte large et la requête choisit le niveau.
Alternatives écartées
PostgreSQL : plus adapté à une API multi-utilisateurs, mais demande un serveur (ou Docker) sans bénéfice pour le PoC. À reconsidérer si une API FastAPI est mise en ligne.
Base orientée graphe (Neo4j) : séduisante pour les collaborations, mais lourde à installer pour un tiers ; les co-publications se calculent en SQL et le graphe s'exporte vers Gephi.
Base documentaire (MongoDB) : stockerait le JSON HAL tel quel, mais rend pénibles les comptages croisés par pays, labo et année.
ORM (SQLAlchemy) : faciliterait une migration vers PostgreSQL, au prix d'une couche d'abstraction qui masque le SQL dans le rapport.
Constats HAL qui ont guidé le schéma (vérifiés le 21/12/2026)
authIdHasStructure_fs lie chaque auteur à ses structures et à toutes leurs tutelles (CNRS, universités). authIdHasPrimaryStructure_fs ne donne que l'affiliation directe. Le schéma garde les deux, avec un drapeau is_primary, et le pays d'une publication se calcule sur les affiliations directes. C'est la réponse à la réserve sur les 32 % bruts de LIRIS.
Le champ country_s d'une publication est le pays de l'événement (conférence), pas celui des auteurs : il n'est pas utilisé.
Le pays d'une structure s'obtient par le référentiel ref/structure (country_s), avec sa hiérarchie (parentDocid_i).
Projets de financement sur LIRIS 2020-2024 : 574 publications sur 1 967 (29 %) ont un projet ANR, 25 (1,3 %) un projet européen. La piste « projet européen » sera donc marginale.
Schéma
Voir schema.sql. Les noms des tables, colonnes et valeurs sont en anglais ; les commentaires restent en français. Tables : gdr, structure, structure_parent, gdr_lab, publication, publication_domain, author (identifiants seulement, RGPD), publication_author_structure, publication_gdr_mention, project, publication_project, harvest. Vues : v_affiliation_ancestor, v_publication_country, v_publication_international, v_publication_gdr (niveaux de confiance strong, medium, weak).

Vérification : le schéma a été chargé avec 200 publications LIRIS 2020-2024 ; aucune violation de clé étrangère, toutes les publications ont au moins un pays, 55 sur 200 sont internationales d'après les affiliations directes.