---
name: revue-a-froid
description: >-
  Lance une revue de code à froid de la branche courante dans un sous-agent neuf,
  sans le contexte de la conversation, en effort xhigh. Il cherche les bugs, les
  problèmes de performance, les rabbit-holes et les états applicatifs bloquants ou
  incohérents. Le sous-agent ne reçoit que la cible (le diff de la branche) et les
  axes de revue ; chaque constat est reproduit (test, commande, mutation
  temporaire) avant d'être présenté.
  Use when the user invokes `/revue-a-froid`, asks "lance une revue sans
  contexte", "code review à froid", "review en sous-agent", "un second regard sur
  la branche", "relecture indépendante avant merge". Triggers on: revue à froid,
  review sans contexte, sous-agent review, second avis, relecture indépendante.
---

# Revue à froid

Celui qui a construit la branche la relit avec ses propres hypothèses, et ne voit
donc pas ce qu'elles cachent. La revue à froid confie la lecture à un sous-agent
qui découvre la branche comme un relecteur extérieur : il n'a que le code.

Ce skill n'est lancé que sur demande explicite. En effort xhigh, une revue coûte cher.

## 1. Fixer la cible

- **Branche** : `git branch --show-current`.
- **Base** : la branche de destination de la PR quand elle est connue
  (`evoliz-bitbucket pr-for <branche>` puis l'API, ou la PR dans Tower). Sinon,
  prendre parmi `origin/master`, `origin/develop` et les branches `origin/feature/*`
  celle qui donne le moins de commits d'écart :
  `git rev-list --count $(git merge-base origin/<candidat> HEAD)..HEAD`.
- **Working tree** : s'il n'est pas propre, demander si les modifications non
  commitées font partie de la revue. Si oui, la commande de diff du brief devient
  `git diff origin/<base>`, sans les trois points.

Annoncer la base retenue et le nombre de commits, puis lancer.

## 2. Lancer le sous-agent

- Outil `Agent`, `subagent_type: general-purpose`. **Jamais `fork`** : un fork hérite
  de toute la conversation, ce qui annule l'intérêt de la revue.
- `effort: xhigh` par défaut, et jamais `max` : une revue en `max` dépasse 25 minutes. `high` si l'utilisateur demande une revue plus légère.
  L'appel de ce skill vaut demande explicite du niveau d'effort.
- **Le brief ne contient que la cible, les axes, les contraintes et le format de
  rendu.** Ni les conclusions de la session, ni les hypothèses, ni les retours de
  review déjà traités, ni ce qu'on soupçonne d'être fragile, ni le ticket. Les
  messages de commit et la documentation présents dans le diff font partie du code :
  le sous-agent les lit lui-même.

Brief, à recopier en remplaçant les `<…>` :

```markdown
Tu fais une revue de code à froid. Tu n'as aucun contexte sur ce travail, et c'est voulu : forme ton jugement uniquement à partir du code.

## Cible

- Dépôt : <chemin absolu du dépôt> (<la stack en une ligne, par exemple pour evoliz : du PHP legacy sous `public/` et du Laravel 12, cohabitant dans le même dépôt>).
- Branche : `<branche>`, déjà checkoutée. Le diff à relire est `git diff origin/<base>...HEAD` (trois points). `git log origin/<base>..HEAD` donne les messages de commit.
- Lis chaque fichier touché en entier quand le diff ne suffit pas. Suis aussi les appelants et les appelés hors du diff, dès qu'un comportement en dépend.

## Ce que tu cherches

1. **Bugs** : comportement faux, cas limites, données mal écrites ou mal datées, conditions de course entre onglets, requêtes ou pods, régressions sur l'existant, fuite entre sociétés ou utilisateurs, problème de sécurité.
2. **Performance** : coût ajouté à chaque requête (SQL, Redis, sérialisation), requêtes non indexées ou en N+1, commandes ou tâches planifiées qui ne tiennent pas à l'échelle de la production. Dis quelle échelle tu supposes.
3. **Rabbit-holes, états applicatifs bloquants ou incohérents** : un utilisateur bloqué ou déconnecté à tort, une boucle de redirection, une donnée qui ne se met jamais à jour ou se met à jour deux fois, une divergence entre la base, Redis, la session PHP native et la session Laravel, un comportement différent entre les contextes legacy et Laravel. Couvre aussi les pannes de Redis ou de la base, les déploiements progressifs, et un code qui marche en test mais pas en prod.

Ignore le style, le nommage et le formatage, sauf s'ils cachent un bug.

## Contraintes

- Lecture seule sur le dépôt : n'édite aucun fichier, ne change pas de branche, ne fais ni stash, ni commit, ni push.
- Tu peux lancer des commandes en lecture : grep, git log ou show, lecture de la base de dev locale. Tu peux aussi lancer les tests dans le pod, comme l'indiquent les instructions du dépôt, pour confirmer ou infirmer un point.
- N'utilise aucun outil qui touche la production (Grafana prod et autres).
- Un point non vérifié n'est pas un constat. Dis ce que tu as lu ou exécuté pour l'établir, et indique ton niveau de confiance.

## Rendu

En français, sous forme de liste classée du plus grave au moins grave. Chaque point donne :
- `fichier:ligne` ;
- la catégorie (bug, performance, état bloquant, incohérence) ;
- la gravité (bloquant, majeur, mineur) ;
- le scénario concret : quel état ou quelle entrée produit quel résultat faux ;
- comment tu l'as établi (lecture, test lancé, requête) et ta confiance (élevée, moyenne, faible) ;
- comment le reproduire sur l'environnement de dev local : la commande, le test ou la suite d'entrées qui fait apparaître le résultat faux, et ce qu'on doit alors observer. Si tu ne vois pas comment le reproduire en local, dis-le et pourquoi ;
- la piste de correction, en une ou deux lignes.

Termine par les zones que tu n'as pas pu vérifier, et pourquoi. Ne fais pas de résumé de ce que fait la branche.
```

## 3. Pendant la revue

Le sous-agent tourne en arrière-plan et sa fin est notifiée. Pendant ce temps :

- ne pas refaire la revue soi-même, ni relire les mêmes fichiers dans le même but ;
- ne pas lire son fichier de sortie : c'est sa transcription complète ;
- si l'utilisateur demande où elle en est, répondre qu'elle tourne encore. Ne jamais
  annoncer ni deviner ses résultats avant la notification.

## 4. Reproduire chaque constat

Un sous-agent présente ses erreurs avec la même assurance que ses vrais constats, et
un raisonnement qui tient n'est pas une preuve. Aucun constat n'est présenté comme un
retour tant qu'il n'a pas été reproduit.

Pour chaque constat :

1. **Lire** : ouvrir `fichier:ligne` et suivre le scénario jusqu'au résultat annoncé.
   Si la lecture le contredit, le constat est écarté sans aller plus loin.
2. **Reproduire** : exécuter quelque chose qui fait apparaître le résultat faux, en
   partant de la recette du sous-agent et en la corrigeant si elle ne tient pas. Du
   plus direct au plus lourd :
   - un test existant ou une commande, lancés dans le pod ;
   - une requête en lecture sur la base de dev locale ;
   - un test temporaire écrit dans le dépôt, qui échoue sur le scénario décrit ;
   - une mutation temporaire du code ou des données de dev qui force l'état décrit
     (clé Redis supprimée, ligne modifiée, appel doublé pour simuler une course).

   Relire le code ne compte pas comme une reproduction.
3. **Remettre en état** : relever `git status` avant la première écriture, retirer
   les fichiers temporaires et annuler les mutations (code et données de dev) après
   chaque constat, puis vérifier avant de rendre que `git status` est identique au
   relevé. Garder une copie de tout fichier modifié pour le restaurer à la main :
   jamais `git checkout`, `git restore` ni `git stash`, qui écraseraient les
   modifications de l'utilisateur.
4. **Trancher** :
   - **confirmé** : reproduit, avec ce qui a été exécuté et le résultat observé ;
   - **non reproduit** : tenté sans effet, ou hors de portée en local (échelle de la
     production, course entre pods). Dire ce qui a été tenté et ce qui permettrait
     de trancher ;
   - **écarté** : faux, avec la raison en une ligne.

Un point non reproduit ou écarté n'est pas caché : il apparaît dans le rendu, pour
que l'utilisateur puisse contester le tri.

## 5. Rendre

- Les constats confirmés seuls, du plus grave au moins grave, via `ReportFindings`
  quand l'outil est disponible (verdict `CONFIRMED` ; gravité `important` pour un
  bloquant ou un majeur introduit par la branche, `pre_existing` pour un défaut
  antérieur, `nit` pour un mineur). Sinon, un tableau. Chaque constat dit ce qui a
  été exécuté pour le reproduire et ce qui a été observé.
- Puis, en texte et à part, les points non reproduits : ce ne sont pas des retours,
  ne pas les présenter comme des bugs. Pour chacun, la tentative et ce qui
  permettrait de trancher.
- Puis les points écartés avec leur raison, et les zones que le sous-agent n'a pas
  pu vérifier.
- Un test temporaire qui démontre un constat confirmé peut être proposé pour être
  gardé, mais il a été retiré du dépôt avant le rendu.
- Ne rien corriger sans accord. Proposer les corrections une question à la fois,
  en commençant par le plus grave.
