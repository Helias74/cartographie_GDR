"""Collecte des données HAL pour la cartographie des GDR (étape 4 du déroulé).

Télécharge depuis l'API HAL et enregistre les réponses JSON brutes, sans
traitement, dans un nouveau dossier data/raw/<horodatage>/ :

  publications/<LAB>_pNNNN.json  publications de chaque labo (data/seed/gdr_lab.csv)
                                 sur la période, tous identifiants HAL du labo réunis
  mentions/<champ>_pNNNN.json    publications qui mentionnent le GDR (toutes années),
                                 une requête par champ : 'text' et 'funding'
  structures/sNNNN.json          référentiel des structures citées, avec tous
                                 leurs parents (tutelles), jusqu'à la racine
  manifest.json                  pour chaque fichier : requête, nombre de
                                 résultats, date. Sert à remplir la table harvest.

Chaque exécution crée un nouveau dossier : rien n'est écrasé ni supprimé.
chargement.py reconstruit ensuite la base à partir de ce dossier, sans
réinterroger HAL (décision 001).

Usage, depuis la racine du dépôt :
    python scripts/collecte.py                  collecte complète
    python scripts/collecte.py --max-pages 1 --out /tmp/essai
                                                essai rapide (1 page par requête)

RGPD : les réponses brutes contiennent des noms d'auteurs. data/raw/ est
exclu du dépôt par .gitignore ; la base ne garde que les identifiants.
"""

import argparse
import csv
import json
import time
from datetime import datetime, timezone
from pathlib import Path

import requests

API = "https://api.archives-ouvertes.fr"
ROOT = Path(__file__).resolve().parent.parent
SEED = ROOT / "data" / "seed"
RAW = ROOT / "data" / "raw"

YEAR_MIN, YEAR_MAX = 2020, 2024
ROWS = 500            # publications par page
STRUCT_BATCH = 100    # identifiants de structures par requête
PAUSE = 1.0           # secondes entre deux appels
RETRIES = 4

# Champs demandés pour chaque publication (voir schema.sql).
PUB_FIELDS = ",".join([
    "docid", "halId_s", "title_s", "docType_s", "producedDateY_i",
    "modifiedDate_s", "domain_s", "anrProjectId_i", "europeanProjectId_i",
    "authIdHasPrimaryStructure_fs", "authIdHasStructure_fs",
])
STRUCT_FIELDS = ",".join([
    "docid", "acronym_s", "name_s", "type_s", "country_s", "valid_s",
    "ror_s", "rnsr_s", "parentDocid_i", "aliasDocid_i",
])

session = requests.Session()
session.headers["User-Agent"] = "cartographie-gdr-poc/0.1 (academic research)"


def get(path, params):
    """Appel GET à l'API HAL, avec pause et nouvelles tentatives."""
    for attempt in range(1, RETRIES + 1):
        time.sleep(PAUSE)
        try:
            r = session.get(API + path, params={**params, "wt": "json"}, timeout=60)
            r.raise_for_status()
            return r.json()
        except (requests.RequestException, ValueError) as err:
            if attempt == RETRIES:
                raise
            wait = PAUSE * 2 ** attempt
            print(f"  erreur ({err}), nouvel essai dans {wait:.0f} s")
            time.sleep(wait)


class Run:
    """Dossier de collecte et manifeste associé."""

    def __init__(self, out_dir):
        stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        self.dir = out_dir / stamp
        self.dir.mkdir(parents=True, exist_ok=False)
        self.manifest = {"started_at": stamp, "api": API,
                         "period": [YEAR_MIN, YEAR_MAX], "files": []}

    def save(self, rel_path, data, path, params):
        """Enregistre une réponse brute et l'inscrit au manifeste."""
        target = self.dir / rel_path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        self.manifest["files"].append({
            "file": rel_path,
            "endpoint": path,
            "params": params,
            "num_found": data["response"]["numFound"],
            "returned": len(data["response"]["docs"]),
            "harvested_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        })
        self.write_manifest()

    def write_manifest(self):
        (self.dir / "manifest.json").write_text(
            json.dumps(self.manifest, ensure_ascii=False, indent=2), encoding="utf-8")


def search_all(run, prefix, q, fq=None, max_pages=None):
    """Toutes les pages d'une recherche /search/ (pagination par cursorMark).

    Renvoie la liste des documents, pour extraire ensuite les structures.
    """
    params = {"q": q, "fl": PUB_FIELDS, "rows": ROWS, "sort": "docid asc"}
    if fq:
        params["fq"] = fq
    cursor, page, docs = "*", 1, []
    while True:
        page_params = {**params, "cursorMark": cursor}
        data = get("/search/", page_params)
        run.save(f"{prefix}_p{page:04d}.json", data, "/search/", page_params)
        docs += data["response"]["docs"]
        total = data["response"]["numFound"]
        print(f"  {prefix} page {page} : {len(docs)}/{total}")
        next_cursor = data.get("nextCursorMark")
        if next_cursor in (None, cursor) or (max_pages and page >= max_pages):
            return docs
        cursor, page = next_cursor, page + 1


def structure_ids(docs):
    """Identifiants de structures cités dans les affiliations des publications.

    Format HAL : '<formId>-<personId>_FacetSep_<nom>_JoinSep_<structId>_FacetSep_<nom structure>'.
    """
    ids = set()
    for d in docs:
        for field in ("authIdHasPrimaryStructure_fs", "authIdHasStructure_fs"):
            for value in d.get(field, []):
                ids.add(int(value.split("_JoinSep_")[1].split("_FacetSep_")[0]))
    return ids


def collect_structures(run, ids):
    """Référentiel des structures et de tous leurs ancêtres.

    Les identifiants introuvables par docid sont cherchés parmi les alias
    (structures fusionnées par HAL) ; ceux qui restent introuvables sont
    listés dans le manifeste.
    """
    known, todo, batch_no = set(), set(ids), 0

    def fetch(field, chunk):
        nonlocal batch_no
        batch_no += 1
        params = {"q": f"{field}:({' OR '.join(map(str, chunk))})",
                  "fl": STRUCT_FIELDS, "rows": STRUCT_BATCH * 10}
        data = get("/ref/structure/", params)
        run.save(f"structures/s{batch_no:04d}.json", data, "/ref/structure/", params)
        return data["response"]["docs"]

    while todo:
        chunk = sorted(todo)[:STRUCT_BATCH]
        todo -= set(chunk)
        docs = fetch("docid", chunk)
        found = {int(d["docid"]) for d in docs}
        missing = set(chunk) - found
        if missing:
            alias_docs = fetch("aliasDocid_i", sorted(missing))
            docs += alias_docs
            for d in alias_docs:
                missing -= {int(a) for a in d.get("aliasDocid_i", [])}
                found.add(int(d["docid"]))
            if missing:
                run.manifest.setdefault("structures_not_found", []).extend(sorted(missing))
        known |= set(chunk) | found
        for d in docs:
            todo |= {int(p) for p in d.get("parentDocid_i", [])} - known
        print(f"  structures : {len(known)} connues, {len(todo)} à chercher")
    return known


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--max-pages", type=int, default=None,
                        help="limite de pages par recherche (essai)")
    parser.add_argument("--out", type=Path, default=RAW,
                        help="dossier parent de la collecte (défaut : data/raw)")
    args = parser.parse_args()

    with open(SEED / "gdr.csv", encoding="utf-8") as f:
        gdrs = [row["acronym"] for row in csv.DictReader(f)]
    with open(SEED / "gdr_lab.csv", encoding="utf-8") as f:
        labs = {}
        for row in csv.DictReader(f):
            if row["selected"] == "1":
                labs.setdefault(row["lab_key"], []).append(int(row["structure_id"]))

    run = Run(args.out.resolve())
    if args.max_pages:
        run.manifest["max_pages"] = args.max_pages
    print(f"Collecte dans {run.dir}")
    all_docs = []

    print("1. Publications des labos")
    for lab, ids in labs.items():
        q = "structId_i:(" + " OR ".join(map(str, ids)) + ")"
        fq = f"producedDateY_i:[{YEAR_MIN} TO {YEAR_MAX}]"
        all_docs += search_all(run, f"publications/{lab}", q, fq, args.max_pages)

    print("2. Mentions des GDR (toutes années)")
    for gdr in gdrs:
        for field, solr_field in (("text", "text"), ("funding", "funding_t")):
            q = f'{solr_field}:"{gdr}"'
            all_docs += search_all(run, f"mentions/{gdr}_{field}", q, None, args.max_pages)

    print("3. Structures et leurs parents")
    seed_ids = {i for ids in labs.values() for i in ids}
    known = collect_structures(run, structure_ids(all_docs) | seed_ids)

    run.manifest["finished_at"] = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    run.manifest["summary"] = {
        "publications_distinct": len({d["docid"] for d in all_docs}),
        "structures": len(known),
        "structures_not_found": len(run.manifest.get("structures_not_found", [])),
    }
    run.write_manifest()
    print("Terminé :", run.manifest["summary"])


if __name__ == "__main__":
    main()
