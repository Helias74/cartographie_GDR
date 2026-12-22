-- =====================================================================
-- Cartographie internationale des GDR : schéma de la base (SQLite)
-- Pilote : GDR MaDICS, 2020-2024
--
-- Principes :
--   * Les identifiants HAL (docid) servent de clés primaires : le
--     chargement peut être relancé sans créer de doublons.
--   * Le JSON brut de HAL (data/raw/) reste la source de vérité ; cette
--     base se reconstruit à partir de lui.
--   * On stocke large ; les indicateurs (publication internationale,
--     niveau de confiance du rattachement) sont calculés par des vues.
--   * RGPD : aucun nom de chercheur, seulement les identifiants HAL.
--   * Noms des tables, colonnes et valeurs en anglais.
-- =====================================================================
 
PRAGMA foreign_keys = ON;
 
-- ---------------------------------------------------------------------
-- Référentiels
-- ---------------------------------------------------------------------
 
CREATE TABLE IF NOT EXISTS gdr (
    id          INTEGER PRIMARY KEY,
    acronym     TEXT NOT NULL UNIQUE,          -- 'MaDICS'
    name        TEXT,
    url         TEXT
);
 
-- Structures HAL (laboratoires, équipes, institutions...), françaises
-- ou étrangères. Source : api.archives-ouvertes.fr/ref/structure
CREATE TABLE IF NOT EXISTS structure (
    id          INTEGER PRIMARY KEY,           -- docid HAL de la structure
    acronym     TEXT,
    name        TEXT NOT NULL,
    type        TEXT,                          -- laboratory, researchteam, institution, regroupinstitution...
    country     TEXT,                          -- code ISO 3166 alpha-2 en minuscules ('fr', 'us'...)
    status      TEXT,                          -- VALID, OLD, INCOMING
    ror         TEXT,
    rnsr        TEXT
);
 
-- Hiérarchie des structures (équipe -> labo -> tutelles).
CREATE TABLE IF NOT EXISTS structure_parent (
    child_id    INTEGER NOT NULL REFERENCES structure(id),
    parent_id   INTEGER NOT NULL REFERENCES structure(id),
    PRIMARY KEY (child_id, parent_id)
);
 
-- Labos rattachés à un GDR, et d'où vient l'information
-- (étapes 1 à 3 du déroulé : liste officielle, labos observés, croisement).
-- Un labo peut avoir plusieurs docid HAL (ancien id OLD et nouvel id VALID
-- après un changement de tutelles) : lab_key regroupe les id d'un même
-- labo, voir docs/002-identifiants-hal-des-labos.md.
CREATE TABLE IF NOT EXISTS gdr_lab (
    gdr_id              INTEGER NOT NULL REFERENCES gdr(id),
    structure_id        INTEGER NOT NULL REFERENCES structure(id),
    lab_key             TEXT NOT NULL,             -- 'LIRMM' pour les id 181 et 1100620
    official_member     INTEGER NOT NULL DEFAULT 0 CHECK (official_member IN (0, 1)),
    hal_mention_count   INTEGER NOT NULL DEFAULT 0, -- publications citant le GDR avec ce labo
    selected            INTEGER NOT NULL DEFAULT 1 CHECK (selected IN (0, 1)),
    note                TEXT,
    PRIMARY KEY (gdr_id, structure_id)
);
 
-- ---------------------------------------------------------------------
-- Publications
-- ---------------------------------------------------------------------
 
CREATE TABLE IF NOT EXISTS publication (
    id          INTEGER PRIMARY KEY,           -- docid HAL
    hal_id      TEXT NOT NULL UNIQUE,          -- 'hal-04370073'
    title       TEXT,
    doc_type    TEXT,                          -- ART, COMM, THESE...
    year        INTEGER,                       -- producedDateY_i
    -- Attention : le champ HAL country_s est le pays de l'événement
    -- (conférence), pas celui des auteurs. Il n'est pas utilisé ici.
    hal_modified_date TEXT                     -- modifiedDate_s, pour les mises à jour
);
CREATE INDEX IF NOT EXISTS idx_publication_year ON publication(year);
 
-- Domaines HAL (une publication peut en avoir plusieurs).
CREATE TABLE IF NOT EXISTS publication_domain (
    publication_id  INTEGER NOT NULL REFERENCES publication(id) ON DELETE CASCADE,
    code            TEXT NOT NULL,             -- 'info', 'info.info-db', 'math'...
    PRIMARY KEY (publication_id, code)
);
 
-- Auteurs : identifiants seulement (RGPD).
-- form_id   = forme auteur HAL (toujours présente) ;
-- person_id = idHal personne (absent si le compte n'existe pas).
CREATE TABLE IF NOT EXISTS author (
    form_id     INTEGER PRIMARY KEY,
    person_id   INTEGER
);
 
-- Lien publication / auteur / structure.
-- is_primary = 1 : structure à laquelle l'auteur est directement affilié
--   (authIdHasPrimaryStructure_fs). is_primary = 0 : structure ajoutée par
--   HAL en remontant la hiérarchie (tutelles). Ce drapeau évite de compter
--   comme étranger un pays qui ne vient que d'une tutelle.
CREATE TABLE IF NOT EXISTS publication_author_structure (
    publication_id  INTEGER NOT NULL REFERENCES publication(id) ON DELETE CASCADE,
    author_id       INTEGER NOT NULL REFERENCES author(form_id),
    structure_id    INTEGER NOT NULL REFERENCES structure(id),
    is_primary      INTEGER NOT NULL CHECK (is_primary IN (0, 1)),
    PRIMARY KEY (publication_id, author_id, structure_id)
);
CREATE INDEX IF NOT EXISTS idx_pas_structure ON publication_author_structure(structure_id);
 
-- Mentions explicites d'un GDR (niveau de confiance "strong").
CREATE TABLE IF NOT EXISTS publication_gdr_mention (
    publication_id  INTEGER NOT NULL REFERENCES publication(id) ON DELETE CASCADE,
    gdr_id          INTEGER NOT NULL REFERENCES gdr(id),
    field           TEXT NOT NULL,             -- 'fulltext', 'funding', 'acknowledgement'...
    PRIMARY KEY (publication_id, gdr_id, field)
);
 
-- Projets de financement (ANR, européens).
CREATE TABLE IF NOT EXISTS project (
    id          INTEGER PRIMARY KEY,           -- clé interne
    source      TEXT NOT NULL CHECK (source IN ('ANR', 'EU')),
    hal_id      INTEGER NOT NULL,              -- anrProjectId_i ou europeanProjectId_i
    acronym     TEXT,
    reference   TEXT,                          -- 'ANR-21-CE23-0023', n° de grant...
    title       TEXT,
    UNIQUE (source, hal_id)
);
 
CREATE TABLE IF NOT EXISTS publication_project (
    publication_id  INTEGER NOT NULL REFERENCES publication(id) ON DELETE CASCADE,
    project_id      INTEGER NOT NULL REFERENCES project(id),
    PRIMARY KEY (publication_id, project_id)
);
 
-- ---------------------------------------------------------------------
-- Traçabilité de la collecte (reproductibilité)
-- ---------------------------------------------------------------------
 
CREATE TABLE IF NOT EXISTS harvest (
    id              INTEGER PRIMARY KEY,
    harvested_at    TEXT NOT NULL DEFAULT (datetime('now')),
    query           TEXT NOT NULL,             -- URL ou paramètres de la requête HAL
    raw_file        TEXT NOT NULL,             -- chemin dans data/raw/
    result_count    INTEGER
);
 
-- =====================================================================
-- Vues : les indicateurs se calculent ici, rien n'est figé en table.
-- =====================================================================
 
-- Pour chaque affiliation directe, la structure elle-même et tous ses
-- ancêtres (une équipe remonte à son labo, puis aux tutelles).
DROP VIEW IF EXISTS v_affiliation_ancestor;
CREATE VIEW v_affiliation_ancestor AS
WITH RECURSIVE ancestor(publication_id, author_id, structure_id) AS (
    SELECT publication_id, author_id, structure_id
    FROM publication_author_structure
    WHERE is_primary = 1
    UNION
    SELECT a.publication_id, a.author_id, sp.parent_id
    FROM ancestor a
    JOIN structure_parent sp ON sp.child_id = a.structure_id
)
SELECT * FROM ancestor;
 
-- Pays de chaque publication, d'après les affiliations directes seulement.
DROP VIEW IF EXISTS v_publication_country;
CREATE VIEW v_publication_country AS
SELECT DISTINCT pas.publication_id, s.country
FROM publication_author_structure pas
JOIN structure s ON s.id = pas.structure_id
WHERE pas.is_primary = 1 AND s.country IS NOT NULL;
 
-- Collaboration internationale : au moins une structure en France et
-- au moins une à l'étranger (définition du projet).
DROP VIEW IF EXISTS v_publication_international;
CREATE VIEW v_publication_international AS
SELECT p.id AS publication_id,
       p.year,
       MAX(pc.country = 'fr')  AS has_france,
       MAX(pc.country <> 'fr') AS has_foreign,
       (MAX(pc.country = 'fr') AND MAX(pc.country <> 'fr')) AS is_international
FROM publication p
JOIN v_publication_country pc ON pc.publication_id = p.id
GROUP BY p.id;
 
-- Rattachement publication -> GDR, avec niveau de confiance.
--   strong : mention explicite du GDR
--   medium : au moins deux labos membres distincts
--   weak   : au moins un auteur affilié à un labo membre
-- La requête d'analyse choisit le niveau minimal.
DROP VIEW IF EXISTS v_publication_gdr;
CREATE VIEW v_publication_gdr AS
WITH labs AS (
    SELECT gl.gdr_id, aa.publication_id,
           COUNT(DISTINCT gl.lab_key) AS member_lab_count  -- labos, pas id HAL
    FROM v_affiliation_ancestor aa
    JOIN gdr_lab gl ON gl.structure_id = aa.structure_id AND gl.selected = 1
    GROUP BY gl.gdr_id, aa.publication_id
),
mentions AS (
    SELECT DISTINCT gdr_id, publication_id FROM publication_gdr_mention
),
all_links AS (
    SELECT gdr_id, publication_id FROM labs
    UNION
    SELECT gdr_id, publication_id FROM mentions
)
SELECT t.gdr_id, t.publication_id,
       COALESCE(l.member_lab_count, 0) AS member_lab_count,
       (m.publication_id IS NOT NULL) AS explicit_mention,
       CASE
           WHEN m.publication_id IS NOT NULL THEN 'strong'
           WHEN l.member_lab_count >= 2      THEN 'medium'
           ELSE 'weak'
       END AS confidence
FROM all_links t
LEFT JOIN labs l     ON l.gdr_id = t.gdr_id AND l.publication_id = t.publication_id
LEFT JOIN mentions m ON m.gdr_id = t.gdr_id AND m.publication_id = t.publication_id;
 