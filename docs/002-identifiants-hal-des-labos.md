# Décision 002 : identifiants HAL des labos du pilote

**Date :** 22/12/2026
**Statut :** adoptée par l'équipe

## Contexte

Pour collecter les publications des 6 labos provisoires du pilote MaDICS, il faut leurs identifiants de structure HAL (`docid`, interrogé par `structId_i`). Recherche dans `/ref/structure/` par acronyme, type `laboratory`, puis comptage des publications 2020-2024 pour chaque identifiant.

## Constat (vérifié le 22/12/2026)

| Labo | docid | statut HAL | publis 2020-2024 | remarque |
|---|---|---|---|---|
| LIRIS | 2003 | VALID | 1 967 | 1631 : homonyme OLD, autre labo |
| ERIC | 183072 | VALID | 381 | 23766 : ancienne équipe, OLD |
| IRIT | 34499 | OLD | 3 431 | encore l'id principal |
| IRIT | 1612872 | VALID | 39 | nouvel id, surtout 2024 |
| LIS | 527033 | VALID | 1 570 | LIS Marseille-Toulon ; nombreux homonymes « LIS » |
| LIRMM | 181 | OLD | 976 | surtout 2020-2021 |
| LIRMM | 1100620 | VALID | 1 466 | à partir de 2022 |
| LS2N | 473973 | OLD | 1 296 | surtout 2020-2021 |
| LS2N | 1088564 | VALID | 2 108 | à partir de 2022 |

Quand un labo change de tutelles, HAL crée une nouvelle structure (VALID) et passe l'ancienne en OLD. Pour LIRMM et LS2N, le changement a eu lieu vers 2022 : avec un seul identifiant, on perdrait environ la moitié de la période.

Contrôle avec les identifiants réunis (`structId_i:(id1 OR id2)`, 2020-2024) : IRIT 3 459, LIRMM 2 436, LS2N 3 297. Chaque total est compris entre le plus grand des deux comptes et leur somme ; le recouvrement correspond aux publications portant les deux identifiants.

## Décision

1. **Tous les identifiants d'un labo sur la période sont retenus** : 9 identifiants pour 6 labos, dans `data/seed/gdr_lab.csv`.
2. **Colonne `lab_key`** ajoutée à `gdr_lab` : elle regroupe les identifiants d'un même labo (`'LIRMM'` pour 181 et 1100620). La vue `v_publication_gdr` compte `DISTINCT lab_key`, et non `DISTINCT structure_id`. Sinon, une publication signée sous l'ancien et le nouvel identifiant du LIRMM compterait pour deux labos et serait classée à tort en confiance « medium ».
3. **`official_member = 0`** pour les 6 labos : la liste est provisoire, ce n'est pas la liste officielle MyGDR. On passera à 1 quand cette liste sera obtenue.

## Alternatives écartées

- **Un seul identifiant (VALID) par labo** : perte d'environ 50 % des publications de LIRMM et de LS2N, et de presque tout IRIT.
- **Déclarer le nouvel identifiant comme parent de l'ancien dans `structure_parent`** : pas de modification du schéma, mais la hiérarchie ne représenterait plus seulement les tutelles.

## Vérification

`schema.sql` modifié, chargé dans une base en mémoire avec les fichiers de `data/seed/` : aucune erreur, aucune violation de clé étrangère. Une publication factice signée sous 181 et 1100620 sort avec `member_lab_count = 1` et la confiance `weak`.

## Suites

- La clé étrangère `gdr_lab → structure` impose de charger les structures (référentiel HAL) avant `gdr_lab`.
- Lors de l'extension à d'autres GDR ou labos, refaire cette recherche : vérifier les identifiants OLD et VALID, et les homonymes.
