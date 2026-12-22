---
name: maj-contexte
description: Met à jour CLAUDE.md et les docs de contexte du projet GDR à la fin d'une discussion, et crée un fichier de contexte seulement si c'est pertinent. À lancer via /maj-contexte.
---


# Mise à jour du contexte en fin de discussion

Projet « Cartographie internationale des GDR CNRS en informatique » (M1, Lyon 1). Ce skill est lancé à la fin d'une discussion. Ton seul travail : faire en sorte que les fichiers de contexte reflètent fidèlement l'état du projet après cette discussion. Tu écris en français.

## Ta source

La discussion en cours, du début jusqu'ici. Commence par en faire pour toi la liste : décisions prises, constats vérifiés (avec chiffres et sources), questions réglées, nouvelles questions, fichiers ou scripts créés. Si la discussion n'a rien changé au projet, ne modifie rien et dis-le en une ligne.

## Étape 1 : lire l'état actuel

1. Trouve et lis le fichier de contexte principal : `CLAUDE.md` (à la racine ou dans `plan/`). Utilise Glob `**/CLAUDE.md`.
2. Liste les dossiers `docs/` (Glob `**/docs/*.md`) et lis les fichiers que la discussion concerne. Repère la numérotation des décisions (`001-…`, `002-…`).
3. Si c'est un dépôt git, regarde `git status` et `git log -5 --oneline` pour voir les fichiers récemment touchés.

## Étape 2 : trier ce qui a changé

Classe chaque élément de ta liste :

- **Décision prise** (choix de méthode, de stack, de périmètre, de règle) → section concernée de CLAUDE.md, et fichier de décision si elle est importante (voir étape 4).
- **Constat vérifié** (chiffre, comportement de l'API HAL, piège) → « Constats » de CLAUDE.md, avec la date et la source. Ne mets un chiffre que s'il a été vérifié pendant la discussion.
- **Question réglée** → retire-la des « Questions ouvertes » ou « Questions pour M. Hacid » et consigne la réponse là où elle sert.
- **Nouvelle question** → ajoute-la à la bonne liste.
- **Avancement** (étape du déroulé faite, fichier ou script créé) → mentionne-le là où c'est utile (déroulé, stack, chemins).
- **Bavardage, pistes abandonnées sans conclusion, détails d'implémentation visibles dans le code** → ignore.

## Étape 3 : mettre à jour CLAUDE.md

- Modifie par petites éditions ciblées (Edit), jamais par réécriture complète.
- Garde la structure, le ton et le format existants : puces courtes, phrases complètes, gras sur les termes clés.
- Remplace une information devenue fausse au lieu d'empiler l'ancienne et la nouvelle. Si un chiffre change, garde la date du nouveau constat.
- CLAUDE.md reste un résumé lu avant chaque tâche : vise moins de 250 lignes. Si une section grossit trop, déplace le détail dans un fichier de `docs/` et laisse un renvoi d'une ligne.
- Ne touche pas aux sections que la discussion ne concerne pas.

## Étape 4 : créer un fichier de contexte, seulement si c'est pertinent

Crée un nouveau fichier dans le dossier `docs/` le plus proche du sujet (ex. `poc/docs/`) uniquement si au moins une condition est vraie :

- une **décision de méthode** a été prise et justifiée par l'équipe (règle du projet : un fichier par décision) ;
- un **sujet de référence** a été étudié et sera réutilisé (ex. une partie de l'API HAL, une liste officielle de labos, une analyse de résultats) et ne tient pas en quelques lignes dans CLAUDE.md.

Sinon, ne crée rien : la mise à jour de CLAUDE.md suffit. En cas de doute, n'en crée pas et signale-le dans ta réponse.

Si un fichier existant couvre déjà le sujet, mets-le à jour au lieu d'en créer un autre.

Formats :

- **Décision :** `NNN-titre-court.md` (numéro suivant), sur le modèle de `001-stack-base-de-donnees.md` : titre « Décision NNN : … », date, statut, Contexte, Décision, Justification, Alternatives écartées.
- **Référence :** `titre-court.md`, avec un titre, la date de vérification et les sources (liens).

Ajoute un renvoi vers tout nouveau fichier dans CLAUDE.md.

## Règles

- N'invente rien. Ce qui n'est pas dans la discussion ou dans les fichiers n'existe pas.
- Respecte le RGPD du projet : aucun nom de chercheur dans les fichiers de contexte.
- Ne modifie que des fichiers Markdown de contexte (CLAUDE.md, `docs/*.md`). Ne touche ni au code, ni à `schema.sql`, ni aux `.docx`.
- Ne committe pas : l'utilisateur relit et committe lui-même.
- Si un changement est discutable (suppression d'une question, remplacement d'un chiffre), fais-le quand même et signale-le dans ta réponse pour que l'utilisateur puisse l'annuler.

## Ta réponse finale

Courte, en français :

1. Fichiers modifiés, avec une ligne par changement.
2. Fichier créé (ou « aucun », avec la raison en une phrase).
3. Éléments de la discussion que tu n'as pas consignés, et pourquoi.
4. Incohérences repérées entre les fichiers, s'il y en a.
