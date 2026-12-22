# API HAL : routes exposées

Base : `https://api.archives-ouvertes.fr`. L'API n'a pas de Swagger ni d'OpenAPI (`/swagger` et `/openapi.json` redirigent vers `/docs`). Liste établie le 21/12/2026 à partir des pages de documentation officielles.

Toutes les routes de lecture sont en GET, sans authentification, et acceptent les paramètres Solr (`q`, `fq`, `fl`, `rows`, `start`, `sort`, `facet*`, `wt=json|xml|csv|bibtex…`).

## 1. Recherche de publications : `/search`

| Route | Rôle |
|---|---|
| `/search/` | Recherche dans tout HAL |
| `/search/{portail_ou_collection}/` | Même chose, restreinte à un portail ou une collection (ex. `/search/tel/`, `/search/FRANCE-GRILLES/`) |
| `/search/authorstructure/` | Retrouver les structures d'un auteur à partir de son nom (`firstName_t`, `lastName_t`) |

Champs : [docs/search/?schema=fields](https://api.archives-ouvertes.fr/docs/search/?schema=fields). Types : [docs/search/?schema=field-types](https://api.archives-ouvertes.fr/docs/search/?schema=field-types).

## 2. Référentiels : `/ref/{ressource}/`

| Route | Contenu | Champs |
|---|---|---|
| `/ref/structure/` | Labos, équipes, institutions (pays, type, parents) | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/structure) |
| `/ref/author/` | Formes auteur et idHal | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/author) |
| `/ref/anrproject/` | Projets ANR | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/anrproject) |
| `/ref/europeanproject/` | Projets européens | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/europeanproject) |
| `/ref/journal/` | Revues | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/journal) |
| `/ref/domain/` | Domaines scientifiques (codes `info`, `info.info-db`…) | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/domain) |
| `/ref/doctype/` | Types de documents (ART, COMM…) | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/doctype) |
| `/ref/instance/` | Portails HAL | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/instance) |
| `/ref/metadata/` | Métadonnées | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/metadata) |
| `/ref/metadatalist/` | Listes de valeurs des métadonnées | [doc](https://api.archives-ouvertes.fr/docs/ref/resource/metadatalist) |

Documentation associée : [docs/ref/resource/authorstructure](https://api.archives-ouvertes.fr/docs/ref/resource/authorstructure) (route `/search/authorstructure/`).

## 3. Moissonnage OAI-PMH : `/oai/hal/`

Protocole standard de moissonnage (`?verb=Identify`, `ListRecords`, `GetRecord`, `ListSets`…). Utile pour récupérer tout HAL ou un set entier ; moins pratique que `/search` pour filtrer finement. [Doc](https://api.archives-ouvertes.fr/docs/oai).

## 4. Dépôt SWORD : `/sword/`

Dépôt et modification de documents (authentification requise) : `/sword/servicedocument`, `/sword/hal/`, `/sword/{halId}`. [Doc](https://api.archives-ouvertes.fr/docs/sword). **Inutile pour le projet** (écriture seulement).

## Ce que le projet utilise

- `/search/` : publications des labos et mentions des GDR (`text`, `funding_t`).
- `/ref/structure/` : pays et hiérarchie des structures.
- Éventuellement `/ref/anrproject/` et `/ref/europeanproject/` pour enrichir les projets, et `/ref/domain/` pour les libellés des domaines.
