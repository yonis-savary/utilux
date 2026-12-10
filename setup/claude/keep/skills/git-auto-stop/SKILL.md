---
name: git-auto-stop
description: Désactive le mode Git autonome ouvert par `/git-auto` et rétablit les règles Git des guidelines perso — plus de commit ni de push sans demande. Lancé uniquement par l'utilisateur avec `/git-auto-stop`.
disable-model-invocation: true
---

À partir de maintenant, la permission donnée par `/git-auto` est **retirée**. La section **Git** de `~/.claude/guidelines/guidelines.md` s'applique de nouveau telle qu'elle est écrite : ne commiter et ne pousser que sur demande explicite de l'utilisateur.

# En sortant du mode

1. Ne rien commiter ni pousser de plus, y compris ce qui était en cours.
2. Faire un point en quelques lignes :
   - la branche courante ;
   - les commits créés pendant le mode et s'ils sont poussés (`git log --oneline @{u}..` si un upstream existe, sinon les commits absents de toute branche distante) ;
   - les changements non commités (`git status --short`).
3. Confirmer en une phrase que les règles des guidelines sont rétablies. Ne rien proposer de pousser : c'est à l'utilisateur de le demander.
