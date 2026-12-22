# Cartographie internationale des GDR CNRS en informatique

Contexte de travail du projet. À lire avant toute tâche, à mettre à jour après chaque décision.

## Projet

- **Cadre :** UE M1if11 Ouverture à la recherche, M1 Informatique, Université Claude Bernard Lyon 1.
- **Encadrant :** Mohand-Saïd Hacid (LIRIS, CNRS UMR 5205).
- **Objectif :** une preuve de concept (PoC) qui repère les collaborations internationales des communautés rattachées aux GDR d'informatique, à partir des publications HAL.
- **Échéance :** rapport final et vidéo de vulgarisation le 21/02/2027 (date stricte).
- **Dépôt Git (public) :** https://github.com/Helias74/cartographie_GDR (branche `main`, remote `origin`).

## Définitions

- **GDR (Groupement de Recherche) :** réseau d'animation scientifique du CNRS sur une thématique. Sans locaux ni chercheurs propres. Relation plusieurs à plusieurs avec les laboratoires : un GDR regroupe de nombreux labos, un labo peut appartenir à plusieurs GDR.
- **Groupe de travail (GT, ou "action") :** sous-groupe thématique d'un GDR. Listé sur le site du GDR, mais ses participants ne sont pas documentés. Non utilisé pour le rattachement.
- **Collaboration internationale :** publication avec au moins une structure en France et au moins une structure à l'étranger. Piste complémentaire : publication financée par un projet européen.

## Constats de l'étude préliminaire de HAL (décembre 2026)

- Les GDR d'informatique **ne sont pas des structures HAL** (aucun trouvé parmi MaDICS, IA, RSD, GPL, IM, ISIS, IG-RV, BIM, ROD, SOC2, MACS, Sécurité).
- Les mentions explicites sont rares : 65 publications citent "MaDICS" dans le champ `text` et 14 dans `funding_t`, soit 75 distinctes (vérifié le 22/12/2026, toutes années) ; 18 pour "GDR RSD", 12 pour "GDR IA".
- Les 75 publications citant MaDICS impliquent des labos d'informatique (IRIT, LIS, LIRIS, ERIC, LaSTIG, LS2N, LIRMM…) mais aussi d'autres disciplines (MaDICS est interdisciplinaire).
- LIRIS (structure HAL 2003), 2020-2024 : **1 967 publications**, toutes avec un pays renseigné, **627 (32 %)** avec au moins une structure étrangère. Pays principaux : États-Unis (102), Royaume-Uni (99), Allemagne (69), Italie (50), Algérie (40), Chine (37).
- Réserve : ces 32 % sont bruts. Le pays étranger peut venir d'une tutelle ou d'un labo français à l'étranger, et non d'un co-auteur. À nettoyer.
- MyGDR (https://mygdr.hosted.lip6.fr/) était inaccessible le 20/12/2026.
- **Un labo peut avoir plusieurs identifiants HAL** (vérifié le 22/12/2026, `/ref/structure/`) : après un changement de tutelles, HAL crée une nouvelle structure (VALID) et passe l'ancienne en OLD. LIRMM (181 → 1100620) et LS2N (473973 → 1088564) ont changé vers 2022 ; IRIT (34499) reste l'id principal malgré un nouvel id (1612872). Les acronymes ont aussi des homonymes (une dizaine de « LIS »). Détail : `docs/002-identifiants-hal-des-labos.md`.
- **Format des affiliations HAL** (vérifié le 22/12/2026) : `authIdHasPrimaryStructure_fs` donne l'affiliation directe, souvent une **équipe** et non le labo (il faut remonter `parentDocid_i` jusqu'au labo). HAL fusionne aussi des doublons de structures (`aliasDocid_i`) : un identifiant cité peut être un alias. Les deux cas sont gérés par la collecte (`docs/003-collecte-hal.md`).

## Périmètre du pilote

- **GDR :** MaDICS
- **Labos (liste provisoire, à remplacer par la liste officielle) :** LIRIS, ERIC, IRIT, LIS, LIRMM, LS2N
- **Identifiants HAL :** 9 identifiants pour 6 labos (IRIT, LIRMM et LS2N ont un ancien id OLD et un nouveau VALID sur la période), dans `data/seed/gdr_lab.csv`. Colonne `gdr_lab.lab_key` pour les regrouper. Voir `docs/002-identifiants-hal-des-labos.md`.
- **Période :** 2020 à 2024
- **Règle de rattachement (PoC) :** une publication appartient au GDR si au moins un auteur est affilié à un labo membre. Limite connue : un labo membre de plusieurs GDR voit toutes ses publications attribuées à chacun.

## Déroulé validé

1. **Liste officielle des labos membres** du GDR (MyGDR ou site du GDR). Référence.
2. **Labos observés dans HAL :** recherche du nom et de l'acronyme du GDR (texte, remerciements, financement), extraction des structures des publications trouvées, comptage par labo. Pas de recherche par thématique à cette étape.
3. **Croisement des deux listes :**
   - dans les deux : labos les plus sûrs ;
   - membres officiels jamais cités : membres "silencieux", conservés ;
   - cités mais non membres : à vérifier.
4. **Collecte des publications** des labos retenus sur la période. Chaque publication apporte ses auteurs, structures, pays, domaines et projets de financement. Tout est stocké ; les publications internationales sont marquées.
5. **Requêtes et indicateurs :** pays partenaires, évolution par année, institutions étrangères principales, thématiques les plus internationales.
6. **Bilan du pilote**, puis extension à d'autres GDR.

## Niveaux de confiance du rattachement (piste)

- **Fort :** mention explicite du GDR.
- **Moyen :** co-publication entre au moins deux labos membres.
- **Faible :** un auteur affilié à un labo membre.

On collecte large ; la requête choisit le niveau.

## Questions ouvertes

- Garder toutes les publications des labos, ou seulement celles du domaine informatique de HAL ? (Proposition : tout collecter, stocker le domaine, comparer.)
- Champs HAL des projets ANR et européens : existence et taux de remplissage à vérifier.
- `chargement.py` : comment reconstruire `gdr.db` sans que Claude supprime de fichier ? Remplissage de la table `harvest`.

## Questions pour M. Hacid

- Quel niveau de rattachement : labo, équipe ou chercheur ?
- La liste des membres sur MyGDR est-elle complète et à jour ?
- La période 2020-2024 convient-elle ?
- Les choix techniques.
- Ce qui est attendu dans le rapport sur l'usage d'outils d'IA.

## Stack et fichiers

- **Stack adoptée** (`docs/001-stack-base-de-donnees.md`) : Python 3.10+, SQLite, SQL écrit à la main dans `schema.sql`, JSON brut HAL dans `data/raw/`, `requests`, pandas, Plotly, Jupyter, export vers Gephi. Pas de Docker pour l'instant. FastAPI et PostgreSQL seulement si une API est mise en ligne.
- **En place (22/12/2026) :** `schema.sql`, `data/seed/gdr.csv` et `data/seed/gdr_lab.csv`, `docs/schema-relationnel.md` (diagramme Mermaid).
- **Diagramme :** après toute modification du bloc Mermaid de `docs/schema-relationnel.md`, relancer `bash scripts/generer_schema.sh` pour régénérer le PNG et le SVG (mermaid-cli via `npx`).
- **Collecte :** `python scripts/collecte.py` écrit le JSON brut des publications, des mentions de MaDICS (toutes années) et des structures avec leurs parents dans un nouveau dossier `data/raw/<horodatage>/`, avec un `manifest.json`. Voir `docs/003-collecte-hal.md`. Testé le 22/12/2026 avec `--max-pages 1` (essai hors du dépôt). **La collecte complète n'est pas encore lancée** : l'équipe a choisi de la reporter.
- **À écrire :** `chargement.py`, puis une première vérification : taux international par labo, à comparer aux 32 % bruts de LIRIS.

## Règles de travail

- Les choix de méthode sont décidés et justifiés par l'équipe, puis consignés dans `docs/`, un fichier par décision.
- Chaque tâche : planifier, exécuter une tâche courte, vérifier (test ou requête de contrôle), mettre à jour ce fichier.
- Claude ne fait jamais de commit ni de push, et ne supprime aucun fichier (`rm`, `git clean`, `git reset --hard`…) : il propose la commande, l'équipe l'exécute. Règles bloquantes dans `.claude/settings.json`.
- API HAL : requêtes paginées, pauses entre les appels, conserver le JSON brut avant traitement.
- RGPD : les chercheurs sont stockés comme identifiants ; l'analyse se fait au niveau GDR, labo, institution et pays. Le dépôt est public et le JSON brut contient des noms d'auteurs : `data/raw/` et `gdr.db` sont exclus par `.gitignore`.
- Reproductibilité : la collecte et la base doivent pouvoir être relancées par un tiers.
