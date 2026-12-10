---
name: branch-review
description: >-
  Self-review de sa propre branche avant de l'envoyer en review : revue à froid par
  un sous-agent sans contexte (effort xhigh) dans un worktree, reproduction de chaque
  constat sur le clone principal emprunté par verrou (`gxlock`), dans le navigateur
  avec Playwright ou par un test, puis présentation des constats reproduits.
  L'utilisateur choisit ceux à corriger ; les correctifs sont faits dans le worktree
  de la branche, commités, puis vérifiés à leur tour sous verrou. Argument : une
  branche ou une clé de ticket (`/branch-review SCRUM-123`), la branche courante
  sinon. Use when the user invokes `/branch-review`, asks "relis ma branche avant
  review", "self-review", "revue à froid de ma branche", "un second regard avant
  d'envoyer en review", "revue sans contexte puis corrige". Pas pour la PR d'un
  collègue (`branch-feedback`) ni pour traiter les retours déjà postés sur une PR
  (`branch-fix`).
---

# Self-review d'une branche

Celui qui a construit la branche la relit avec ses propres hypothèses, et ne voit
donc pas ce qu'elles cachent. Ici, un sous-agent sans contexte la lit comme un
relecteur extérieur, chaque constat est prouvé sur la stack locale, puis seuls les
points que l'utilisateur retient sont corrigés.

Une revue en xhigh coûte cher : annoncer la cible avant de lancer.

## 1. Fixer la cible

- **Dépôt** : son slug est le nom du remote `origin` sans workspace ni `.git`
  (`evoliz` pour `triiptic/evoliz`). Le clone principal est la première entrée de
  `git worktree list`.
- **Branche** : l'argument.
  - Une clé de ticket (`SCRUM-123`) : `git fetch origin`, puis
    `git branch -a --list '*<clé>*'`. Une seule branche : la prendre. Plusieurs :
    demander laquelle. Aucune : le dire et s'arrêter.
  - Sans argument : la branche courante. Si c'est `master`, `develop` ou une
    branche protégée, s'arrêter.
- **PR et base** : `search_repository_pull_requests` (`repository`, `branch`). La
  base est la branche de destination de la PR. Sans PR, prendre parmi
  `origin/master`, `origin/develop` et les branches `origin/feature/*` celle qui
  donne le moins de commits d'écart :
  `git rev-list --count $(git merge-base origin/<candidat> <branche>)..<branche>`.
- **Modifications non commitées** dans le worktree qui porte la branche : la revue
  ne porte que sur les commits. Le dire, et demander s'il faut commiter d'abord.

Annoncer la branche, la base et le nombre de commits.

## 2. Ouvrir le worktree de revue

Un worktree détaché, à côté du clone principal, jamais dedans :

```bash
git worktree add --detach <clone-principal>.worktrees/<slug>-review <branche>
```

`<slug>` est la clé du ticket, sinon le nom de la branche avec `/` remplacé par
`-`. S'il existe déjà, le remettre sur la branche (`git -C <chemin> checkout
--detach <branche>`) après avoir vérifié qu'il est propre.

Il sert à la revue et à la reproduction : les tests temporaires y sont commités
librement, puisqu'il est détaché et jeté à la fin. La branche elle-même n'est
touchée qu'à l'étape 6.

## 3. Lancer la revue à froid

- Outil `Agent`, `subagent_type: general-purpose`. **Jamais `fork`** : un fork
  hérite de la conversation, ce qui annule l'intérêt de la revue.
- `effort: xhigh`, jamais `max` (plus de 25 minutes). `high` si l'utilisateur
  demande une revue plus légère. L'appel de ce skill vaut demande explicite du
  niveau d'effort.
- **Le brief ne contient que la cible, les axes, les contraintes et le format de
  rendu.** Ni les conclusions de la session, ni les hypothèses, ni le ticket, ni ce
  qu'on soupçonne d'être fragile.

Brief, à recopier en remplaçant les `<…>` :

```markdown
Tu fais une revue de code à froid. Tu n'as aucun contexte sur ce travail, et c'est voulu : forme ton jugement uniquement à partir du code.

## Cible

- Dépôt : <chemin absolu du worktree de revue> (<la stack en une ligne, par exemple pour evoliz : du PHP legacy sous `public/` et du Laravel 12, cohabitant dans le même dépôt>).
- Le diff à relire est `git diff origin/<base>...HEAD` (trois points). `git log origin/<base>..HEAD` donne les messages de commit.
- Lis chaque fichier touché en entier quand le diff ne suffit pas. Suis aussi les appelants et les appelés hors du diff, dès qu'un comportement en dépend.

## Ce que tu cherches

1. **Bugs** : comportement faux, cas limites, données mal écrites ou mal datées, conditions de course entre onglets, requêtes ou pods, régressions sur l'existant, fuite entre sociétés ou utilisateurs, problème de sécurité.
2. **Performance** : coût ajouté à chaque requête (SQL, cache, sérialisation), requêtes non indexées ou en N+1, commandes ou tâches planifiées qui ne tiennent pas à l'échelle de la production. Dis quelle échelle tu supposes.
3. **Rabbit-holes, états applicatifs bloquants ou incohérents** : un utilisateur bloqué ou déconnecté à tort, une boucle de redirection, une donnée qui ne se met jamais à jour ou se met à jour deux fois, une divergence entre deux sources de vérité (base, cache, sessions), un comportement différent entre deux contextes de l'application. Couvre aussi les pannes d'une dépendance, les déploiements progressifs, et un code qui marche en test mais pas en prod.

Ignore le style, le nommage et le formatage, sauf s'ils cachent un bug.

## Contraintes

- Lecture seule : n'édite aucun fichier, ne change pas de commit, ne fais ni stash, ni commit, ni push.
- Ne lance rien sur la stack locale (tests, builds, commandes dans les conteneurs) : elle est partagée et réservée par verrou. Tu peux lire le code, utiliser git et grep, et lire la base de dev locale en lecture seule.
- N'utilise aucun outil qui touche la production.
- Un point non vérifié n'est pas un constat. Dis ce que tu as lu pour l'établir, et indique ton niveau de confiance.

## Rendu

En français, sous forme de liste classée du plus grave au moins grave. Chaque point donne :
- `fichier:ligne` ;
- la catégorie (bug, performance, état bloquant, incohérence) ;
- la gravité (bloquant, majeur, mineur) ;
- le scénario concret : quel état ou quelle entrée produit quel résultat faux ;
- comment tu l'as établi et ta confiance (élevée, moyenne, faible) ;
- comment le reproduire sur l'environnement de dev local : la commande, le test ou la suite d'entrées qui fait apparaître le résultat faux, et ce qu'on doit alors observer. Si tu ne vois pas comment le reproduire en local, dis-le et pourquoi ;
- observable dans le navigateur : oui ou non. Si oui, les étapes côté utilisateur (pages ouvertes, actions, onglets ou appareils) et ce qu'on doit voir à l'écran si le problème existe ;
- la piste de correction, en une ou deux lignes.

Termine par les zones que tu n'as pas pu vérifier, et pourquoi. Ne fais pas de résumé de ce que fait la branche.
```

Pendant la revue, qui tourne en arrière-plan : ne pas refaire la revue soi-même, ne
pas lire le fichier de sortie du sous-agent, et ne jamais annoncer ses résultats
avant la notification.

## 4. Prouver chaque constat

Un sous-agent présente ses erreurs avec la même assurance que ses vrais constats.
Aucun constat n'est présenté comme un retour tant qu'il n'a pas été reproduit.

### Lire

Reprendre chaque constat à `fichier:ligne` et suivre le scénario jusqu'au résultat
annoncé. Si la lecture le contredit, il est **écarté** sans aller plus loin.

### Préparer les reproductions

Dans le worktree de revue, écrire les tests temporaires qui doivent échouer sur les
scénarios décrits, et les commiter (commit jetable). Relever, pour chaque mutation de
données prévue (clé de cache supprimée, ligne modifiée), la valeur à restaurer.

### Reproduire sous verrou, en une seule passe

Depuis le worktree de revue :

1. `gxlock acquire`. Stack occupée : attendre en arrière-plan avec `Monitor`
   (`until gxlock acquire; do sleep 30; done`). Un verrou orphelin ne se force que
   si l'utilisateur le demande.
2. `gxlock switch`. Si la stack synchronise les fichiers de façon asynchrone,
   vérifier qu'un fichier modifié par la branche est à jour dans le conteneur. Si la
   branche change un fichier de dépendances verrouillé, réinstaller. Si elle touche
   des sources front, builder selon les règles du dépôt, puis `gxlock bring` et
   jeter ces fichiers générés dans le worktree de revue.
3. Rejouer tous les constats restants, du plus direct au plus lourd :
   - les tests et commandes, comme l'indique le `CLAUDE.md` du dépôt ;
   - le navigateur pour les constats observables (voir ci-dessous) ;
   - une mutation temporaire des données de dev qui force l'état décrit.

   Relire le code ne compte pas comme une reproduction.
4. Restaurer les données modifiées, vérifier que le clone principal est propre,
   puis `gxlock release`. Le verrou ne se garde jamais pendant une question à
   l'utilisateur.

### Navigateur

- Si le dépôt fournit le skill `playwright-qa`, le suivre pour les comptes et
  identifiants. S'il fournit `dev-test-account` et qu'un compte vierge est
  nécessaire, l'utiliser plutôt que de modifier un compte existant. Sinon, piloter
  directement les outils MCP Playwright.
- **Environnement local uniquement.** Jamais la préprod ni la prod, aucun paiement
  réel, aucun e-mail vers une vraie adresse.
- Plusieurs onglets : `browser_tabs` dans un seul serveur Playwright. Deux
  appareils : un parcours dans `playwright-chromium`, l'autre dans
  `playwright-firefox`, qui ne partagent ni cookies ni session.
- Scénario lié au temps : ne jamais attendre un vrai délai. Simuler l'état dans les
  données de dev, le dire, et le restaurer.
- Preuve de chaque constat rejoué : URL finale, texte visible pertinent, capture
  d'écran rangée dans le scratchpad, état des données relu en lecture seule.
  Préférer une capture ou `browser_find` à `browser_snapshot` sur une page lourde.
- Fermer les navigateurs à la fin de la passe.

### Verdicts

| Verdict | Sens |
|---|---|
| **confirmé, navigateur** | reproduit à l'écran, preuve à l'appui |
| **confirmé, test** | reproduit par un test, une commande ou une mutation, avec ce qui a été exécuté et observé |
| **non reproduit** | tenté sans effet, ou hors de portée en local (échelle de la prod, course entre pods). Dire ce qui a été tenté et ce qui permettrait de trancher |
| **écarté** | faux à la lecture du code, avec la raison en une ligne |

## 5. Présenter et laisser choisir

- Les constats confirmés, du plus grave au moins grave, numérotés, via
  `ReportFindings` quand l'outil est disponible (verdict `CONFIRMED` ; gravité
  `important` pour un bloquant ou un majeur introduit par la branche,
  `pre_existing` pour un défaut antérieur, `nit` pour un mineur), sinon en tableau.
  Chacun dit ce qui a été exécuté, ce qui a été observé, le chemin absolu de la
  capture s'il y en a une, et la piste de correction.
- Puis, à part et en texte : les non reproduits (ce ne sont pas des retours), les
  écartés avec leur raison, et les zones que le sous-agent n'a pas pu vérifier.

Demander lesquels corriger, par leurs numéros. L'utilisateur peut aussi retenir un
point non reproduit. Rien n'est corrigé sans ce choix ; aucun point retenu :
passer à l'étape 8.

## 6. Corriger dans le worktree de la branche

- Un worktree porte déjà la branche (`git worktree list`) : y travailler, après
  avoir vérifié qu'il est propre. Sinon, en créer un à côté du clone principal :
  `git worktree add <clone-principal>.worktrees/<slug> <branche>`. Jamais de
  correction dans le clone principal ni dans le worktree de revue.
- Y basculer avec `EnterWorktree` (`path`).
- Corriger chaque point retenu en suivant le `CLAUDE.md` du dépôt et les guidelines
  de l'utilisateur. Un test qui démontrait un constat et qui vaut d'être gardé est
  reporté ici, avec la correction.
- Un commit par sujet, message sur le *pourquoi*, au format des commits du dépôt.

## 7. Vérifier sous verrou

Depuis le worktree de la branche, même séquence qu'à l'étape 4 : `gxlock acquire`,
`gxlock switch`, puis :

- rejouer la reproduction de chaque point corrigé : elle ne doit plus montrer le
  résultat faux (même parcours navigateur, même test) ;
- lancer les tests et le lint indiqués par le `CLAUDE.md` sur ce qui a changé ;
- après un build, `gxlock bring`, puis relire et commiter les fichiers générés.

Un échec dû aux corrections : `gxlock release`, corriger dans le worktree,
commiter, recommencer. Restaurer les données, puis `gxlock release`.

## 8. Compte-rendu et nettoyage

- Points corrigés : `fichier:ligne`, commit, et ce que la vérification a montré.
- Points non retenus, non reproduits et écartés, en une ligne chacun.
- Résultat des tests et du lint.
- `gxlock status` : le verrou doit être libéré.

Retirer le worktree de revue : `ExitWorktree` (`keep`) si on y est, puis
`git worktree remove <chemin>`, sans `--force`. Ses commits jetables partent avec
lui.

Ne pas pousser : proposer le push en une ligne. Ne pas conclure que la branche est
prête pour la review : c'est l'utilisateur qui en juge.
