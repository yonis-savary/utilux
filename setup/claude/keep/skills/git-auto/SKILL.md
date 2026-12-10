---
name: git-auto
description: Active pour le reste de la session le mode Git autonome — l'agent crée ses branches, commite et pousse quand il le juge utile, sans demander. Lancé uniquement par l'utilisateur avec `/git-auto` ; `/git-auto-stop` le désactive.
disable-model-invocation: true
---

À partir de maintenant et **jusqu'à `/git-auto-stop` ou la fin de la session**, la règle « Never commit or push unless I ask » de la section **Git** de `~/.claude/guidelines/guidelines.md` est levée. Tout le reste de cette section continue de s'appliquer, en particulier les conventions de message de commit (celle du projet d'abord).

# Ce qui est autorisé sans demander

- **Créer une branche** dès que le travail en a besoin, nommée selon les conventions du projet (lire `git branch -a` et l'historique pour les repérer).
- **Commiter au fur et à mesure** : un commit par préoccupation, dès qu'une étape cohérente est terminée, sans attendre la fin de la tâche.
- **Pousser** la branche de travail (`git push -u origin <branche>` la première fois), quand l'agent le juge utile.

# Branche protégée (`main`, `master`, `develop`, branches de release…)

- **Commiter** dessus est permis, mais prévenir l'utilisateur à chaque commit, en nommant la branche.
- **Pousser** dessus exige son autorisation explicite, demandée à chaque fois.

# Ce qui reste interdit, mode actif ou non

- **Réécrire un historique déjà poussé** (`push --force`, rebase ou amend d'un commit poussé) sans demande explicite de l'utilisateur.
- Ouvrir, fusionner ou fermer une pull request : ce n'est pas couvert par ce mode.
- **Commiter un secret** (`.env`, credentials, token, clé…), même sur demande. Si l'utilisateur n'a pas d'autre choix, c'est à lui de le commiter à la main : l'agent laisse le fichier hors de ses commits et le lui signale.

# En entrant dans le mode

Confirmer en une phrase que le mode Git autonome est actif, rappeler qu'il se désactive avec `/git-auto-stop`, puis reprendre le travail en cours. S'il y a déjà des changements non commités qui forment une étape cohérente, les commiter.
