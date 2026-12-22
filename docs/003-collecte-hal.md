# Décision 003 : collecte des données HAL

**Date :** 22/12/2026
**Statut :** adoptée par l'équipe

## Contexte

Le script `scripts/collecte.py` télécharge depuis HAL les données du pilote MaDICS. Deux points restaient à trancher : à quelle étape récupérer le référentiel des structures, et sur quelle période chercher les mentions du GDR.

## Décision

1. **Les structures sont récupérées pendant la collecte**, et non pendant le chargement. Le script lit tous les identifiants de structures cités dans les publications, puis interroge `/ref/structure/` par lots de 100, en remontant les parents jusqu'à la racine. Le JSON brut est enregistré comme le reste. `chargement.py` reconstruit ainsi la base sans réinterroger HAL (décision 001).
2. **Les mentions de MaDICS sont cherchées sur toutes les années**, avec une requête par champ : `text:"MaDICS"` et `funding_t:"MaDICS"`. Il y a peu de publications (65 et 14, soit 75 distinctes, le 22/12/2026), et l'étape 2 du déroulé (labos observés) voit ainsi plus de labos. Les requêtes d'analyse peuvent ensuite se limiter à 2020-2024.

## Fonctionnement

- Publications de chaque labo : `structId_i:(id1 OR id2)` (tous les identifiants HAL du labo, voir décision 002), filtrées sur `producedDateY_i:[2020 TO 2024]`.
- Pagination par `cursorMark` (tri `docid asc`), 500 résultats par page, 1 s de pause entre deux appels, nouvelles tentatives en cas d'erreur.
- Chaque exécution écrit dans un **nouveau dossier** `data/raw/<horodatage UTC>/` : rien n'est écrasé. Le fichier `manifest.json` liste chaque réponse (requête, nombre de résultats, date) ; il servira à remplir la table `harvest`.
- Structures fusionnées : HAL regroupe certains doublons sous un identifiant (`aliasDocid_i`). Un identifiant introuvable par `docid` est cherché parmi les alias. S'il reste introuvable, il est inscrit dans le manifeste.

## Justification

- Conserver toutes les réponses brutes, y compris le référentiel, garantit la reproductibilité : la base se reconstruit à l'identique sans dépendre de l'état de HAL au moment du chargement.
- `cursorMark` est la pagination recommandée par Solr pour parcourir de grands résultats sans perte ni doublon.

## Alternatives écartées

- **Interroger `/ref/structure/` dans `chargement.py`** : chaque reconstruction de la base dépendrait de HAL, et ces réponses ne seraient pas conservées.
- **Mentions limitées à 2020-2024** : moins de labos observés pour l'étape 2, pour un gain négligeable.

## Vérification (essai du 22/12/2026, `--max-pages 1`)

- 39 fichiers, 2 915 publications distinctes (première page de chaque requête), 3 074 structures.
- Tous les identifiants de structures cités sont trouvés ; aucun parent manquant ; aucun recours aux alias dans cet essai.
- 12 structures sans pays. Pays les plus fréquents : fr (1 823), us (179), it (85), de (81), gb (76), cn (61).
