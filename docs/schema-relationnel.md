# Schéma relationnel de la base

Correspond à `schema.sql` (version anglaise du 21/12/2026, colonne `gdr_lab.lab_key` ajoutée le 22/12/2026, voir décision 002). Image : `schema-relationnel.png` (ou `.svg` pour le rapport), générée depuis le bloc Mermaid ci-dessous par `bash scripts/generer_schema.sh` : après toute modification du bloc, relancer ce script.

## Notation relationnelle

Clé primaire **en gras**, clé étrangère précédée de `#`.

- **gdr** (**id**, acronym, name, url)
- **structure** (**id**, acronym, name, type, country, status, ror, rnsr)
- **structure_parent** (**#child_id**, **#parent_id**)
  - child_id → structure(id), parent_id → structure(id)
- **gdr_lab** (**#gdr_id**, **#structure_id**, lab_key, official_member, hal_mention_count, selected, note)
  - gdr_id → gdr(id), structure_id → structure(id)
- **publication** (**id**, hal_id, title, doc_type, year, hal_modified_date)
- **publication_domain** (**#publication_id**, **code**)
  - publication_id → publication(id)
- **author** (**form_id**, person_id)
- **publication_author_structure** (**#publication_id**, **#author_id**, **#structure_id**, is_primary)
  - publication_id → publication(id), author_id → author(form_id), structure_id → structure(id)
- **publication_gdr_mention** (**#publication_id**, **#gdr_id**, **field**)
  - publication_id → publication(id), gdr_id → gdr(id)
- **project** (**id**, source, hal_id, acronym, reference, title), unique (source, hal_id)
- **publication_project** (**#publication_id**, **#project_id**)
  - publication_id → publication(id), project_id → project(id)
- **harvest** (**id**, harvested_at, query, raw_file, result_count) : table indépendante, trace des collectes.

## Vues (calculées, non stockées)

- **v_affiliation_ancestor** (publication_id, author_id, structure_id) : affiliations directes et tous leurs ancêtres.
- **v_publication_country** (publication_id, country) : pays issus des affiliations directes.
- **v_publication_international** (publication_id, year, has_france, has_foreign, is_international)
- **v_publication_gdr** (gdr_id, publication_id, member_lab_count, explicit_mention, confidence)

## Diagramme (Mermaid, s'affiche sur GitHub)

```mermaid
erDiagram
    gdr {
        INTEGER id PK
        TEXT acronym UK
        TEXT name
        TEXT url
    }
    gdr_lab {
        INTEGER gdr_id PK,FK
        INTEGER structure_id PK,FK
        TEXT lab_key "regroupe les id HAL d'un labo"
        INTEGER official_member
        INTEGER hal_mention_count
        INTEGER selected
        TEXT note
    }
    structure {
        INTEGER id PK "docid HAL"
        TEXT acronym
        TEXT name
        TEXT type
        TEXT country
        TEXT status
        TEXT ror
        TEXT rnsr
    }
    structure_parent {
        INTEGER child_id PK,FK
        INTEGER parent_id PK,FK
    }
    publication {
        INTEGER id PK "docid HAL"
        TEXT hal_id UK
        TEXT title
        TEXT doc_type
        INTEGER year
        TEXT hal_modified_date
    }
    publication_domain {
        INTEGER publication_id PK,FK
        TEXT code PK
    }
    author {
        INTEGER form_id PK
        INTEGER person_id
    }
    publication_author_structure {
        INTEGER publication_id PK,FK
        INTEGER author_id PK,FK
        INTEGER structure_id PK,FK
        INTEGER is_primary
    }
    publication_gdr_mention {
        INTEGER publication_id PK,FK
        INTEGER gdr_id PK,FK
        TEXT field PK
    }
    project {
        INTEGER id PK
        TEXT source UK "ANR ou EU"
        INTEGER hal_id UK
        TEXT acronym
        TEXT reference
        TEXT title
    }
    publication_project {
        INTEGER publication_id PK,FK
        INTEGER project_id PK,FK
    }
    harvest {
        INTEGER id PK
        TEXT harvested_at
        TEXT query
        TEXT raw_file
        INTEGER result_count
    }

    gdr ||--o{ gdr_lab : "regroupe"
    structure ||--o{ gdr_lab : "est membre"
    structure ||--o{ structure_parent : "enfant"
    structure ||--o{ structure_parent : "parent"
    publication ||--o{ publication_domain : "a pour domaine"
    publication ||--|{ publication_author_structure : "signée par"
    author ||--|{ publication_author_structure : "signe"
    structure ||--o{ publication_author_structure : "affilie"
    publication ||--o{ publication_gdr_mention : "mentionne"
    gdr ||--o{ publication_gdr_mention : "est mentionné"
    publication ||--o{ publication_project : "financée par"
    project ||--o{ publication_project : "finance"
```
