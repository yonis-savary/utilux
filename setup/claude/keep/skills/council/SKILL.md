---
name: council
description: >-
  Conseil de trois sous-agents pour une décision structurante (nouvelle feature,
  évolution d'architecture, choix de techno), inspiré de yogirk/agent-council. Le
  Chercheur cherche si la décision a déjà été prise ailleurs dans le projet et le
  Standard établit la pratique de l'industrie, en parallèle ; le Pessimiste attaque
  ensuite chaque solution qu'ils ont trouvée. Résultat : un top 3 des solutions, de la
  plus sûre à la moins sûre, chacune en 2-3 phrases avec son argument le plus fort.
  Lecture seule : rien n'est modifié. Argument : la décision à prendre
  (`/council faut-il passer les exports en jobs asynchrones ?`). Pas pour un hotfix.
disable-model-invocation: true
---

Ce skill **ne modifie rien** : ni fichier, ni git, ni donnée. Il produit une recommandation, la décision revient à l'utilisateur.

# 0. Cadrer la question

- La question est l'argument du skill, sinon le sujet en cours dans la conversation.
- **Hotfix, correctif ponctuel ou question factuelle** : dire en une phrase que le conseil n'est pas fait pour ça, et s'arrêter.
- Si la décision est trop vague pour être attaquée (pas de contexte, pas de contrainte), poser **une** question à l'utilisateur avant de lancer quoi que ce soit.
- Rédiger un **brief** commun, réutilisé tel quel par les trois agents : la décision à prendre, le dépôt et la stack, les contraintes connues, la proposition de l'utilisateur s'il en a une. Les sous-agents ne voient pas la conversation : le brief est tout ce qu'ils savent.

# 1. Chercheur et Standard, en parallèle

Les deux agents partent **dans le même message** (outil `Agent`, jamais `fork` : ils doivent juger sans l'orientation de la conversation). Chaque prompt commence par le brief et rappelle : lecture seule, ne rien modifier, rendre au plus 3 solutions.

**Chercheur** — `subagent_type: Explore`, recherche « very thorough ».
> Cherche dans ce dépôt si cette décision, ou une décision voisine, a déjà été prise : un pattern existant, un module qui résout un problème proche, une doc, un ADR, un commit (`git log --grep`, `git log -S`). Pour chaque précédent : où il est (`fichier:ligne`), ce qu'il fait, s'il est récent ou legacy. Distingue ce que le projet fait aujourd'hui de ce qu'il a abandonné. Si rien n'existe, dis-le. Rends au plus 3 solutions tirées de ces précédents.

**Standard** — `subagent_type: general-purpose`.
> Établis le standard de l'industrie pour cette décision dans cette stack : ce que recommandent la documentation officielle du framework et des outils déjà en place, puis les pratiques reconnues. Lis les fichiers de dépendances du dépôt pour connaître les versions réelles. Cite tes sources (URL ou doc). Préfère ce que le projet et son framework offrent déjà à une nouvelle dépendance. Rends au plus 3 solutions, chacune avec ses sources.

# 2. Liste des candidates

Fusionner les solutions des deux rapports en une liste de **3 à 5 candidates**, sans doublon : deux solutions identiques venues des deux agents n'en font qu'une, et ce recoupement est un argument. Ajouter la proposition de l'utilisateur si elle n'y est pas. Chaque candidate : un nom court, sa description en 2 phrases, sa provenance (précédent dans le projet, standard, les deux).

# 3. Pessimiste

Un seul agent, `subagent_type: general-purpose`, qui reçoit le brief et **toutes** les candidates, pour pouvoir les comparer.
> Pour chaque solution, cherche toutes les raisons pour lesquelles elle échouerait dans ce projet : incompatibilité avec le code existant (vérifie-le dans le dépôt), limites du framework, cas limites, performance, sécurité, coût de migration et de maintenance, ce qui casse dans six mois. Classe chaque objection : **bloquante** (la solution ne peut pas marcher ici), **sérieuse** (elle marche, avec un coût réel) ou **mineure**. Ne propose pas de solution nouvelle. Une objection non vérifiée est signalée comme hypothèse.

# 4. Synthèse

Classer les candidates par **garantie de fonctionnement** : une objection bloquante non levée écarte la candidate ; ensuite, moins d'objections sérieuses, puis un précédent dans le projet, puis le recoupement avec le standard. Une objection du Pessimiste que le rapport du Chercheur contredit (le code prouve que ça marche déjà) est levée.

Présenter :

```
## Conseil : <la décision, en une ligne>

### 1. <nom>
<2-3 phrases : ce que c'est et pourquoi elle est en tête.>
**Argument le plus fort :** <une phrase, avec sa source : fichier:ligne, doc ou URL>
**Risque principal :** <l'objection la plus lourde du Pessimiste, en une phrase>

### 2. <nom>
…

### 3. <nom>
…

**Écartées :** <candidate> — <l'objection bloquante, en une phrase>
**Recommandation :** <la 1, ou pourquoi l'écart entre la 1 et la 2 est trop mince pour trancher sans l'utilisateur>
```

- Moins de 3 candidates survivantes : présenter celles qui restent et le dire.
- Les trois agents se contredisent sans que le code ou une source ne tranche : le dire dans la recommandation, c'est une décision à prendre par l'utilisateur.
- S'arrêter là et attendre son choix : ne rien implémenter.
