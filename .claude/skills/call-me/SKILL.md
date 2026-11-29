---
name: call-me
description: Appeler l'utilisateur au téléphone via Bland.ai quand il le demande ("appelle-moi", "call me"), quand une décision bloquante ne peut être prise que par lui, ou pour une tâche qu'il a planifiée. Un agent vocal pose la question en français, confirme la réponse, raccroche ; on lit ensuite la transcription et on applique ce qui a été demandé.
---

# Call Me (adapté de « Let Your Agent Call You », salavat.substack.com)

Un agent vocal Bland.ai appelle l'utilisateur, pose la question **en français**, répète la
réponse pour la confirmer, puis raccroche. Ensuite on lit le résumé **et** la transcription,
et on reprend le travail.

## Secrets et données personnelles

- Clé API : variable d'environnement `BLAND_API_KEY`. Ne jamais l'afficher, l'écrire dans un
  fichier, la passer en argument de ligne de commande ni la coller dans le chat.
- Numéro de l'utilisateur (format E.164) : variable d'environnement `CALL_ME_PHONE`, ou passé
  par l'agent depuis sa mémoire de session. **Jamais** écrit dans un fichier du dépôt.
- Optionnel : `CALL_ME_VOICE` (voix Bland), `CALL_ME_FROM` (numéro Bland possédé).
- Voix choisie par l'utilisateur : son clone Bland « jeremy-fr », créé à partir de sa voix
  ElevenLabs « jeremy ». Son identifiant est dans `CALL_ME_VOICE`. Si la variable manque, le
  retrouver avec `GET https://api.bland.ai/v1/voices` (nom `jeremy-fr`) plutôt que d'en recréer un.

## Quand appeler

- Quand l'utilisateur le demande, ou pour une tâche qu'il a planifiée (« appelle-moi quand X »).
- Quand on est bloqué sur une décision réelle que seul l'utilisateur peut prendre (pas
  déductible du code, de la mémoire ou d'un choix par défaut raisonnable). Sinon, demander
  d'abord dans le chat, sauf s'il a dit être absent.
- Regrouper toutes les questions en un seul appel. Jamais plusieurs appels d'affilée.
- Chaque appel coûte de l'argent : ne pas en passer d'autres que ceux décrits ici.

## Passer l'appel

Utiliser le script fourni (il lit la clé dans l'environnement, ne l'affiche jamais) :

```bash
python3 .claude/skills/call-me/call_me.py --check          # solde du compte, sans appeler
python3 .claude/skills/call-me/call_me.py \
  --question "Question courte et claire, avec les options" \
  --context "Contexte à donner seulement si l'utilisateur le demande"
```

Formuler les choix comme des options numérotées, avec une réponse **à voix haute**.
Ne pas proposer de taper sur le clavier : testé le 29/11/2026, une touche tapée (1) n'apparaît
ni dans la transcription ni dans les données de l'appel, et l'agent a raccroché. Réponse au
clavier à reprendre seulement avec un « pathway » Bland, si l'utilisateur le demande.

Réglages imposés par le script : `language: "fr"`, `max_duration: 1` (1 minute maximum),
`wait_for_greeting: true`, `interruptibility: 3`, message vocal en cas de répondeur,
`summary_prompt` en français. Le script attend la fin de l'appel (délai borné), puis affiche
le statut, le résumé et la transcription, et les enregistre dans `$CALL_ME_LOG_DIR`
(par défaut le dossier temporaire, hors dépôt).

Documentation Bland à vérifier si un paramètre change :
https://docs.bland.ai/api-v1/post/calls et https://docs.bland.ai/api-v1/get/calls-id

## Après l'appel

- **Répondu** (`completed`, `answered_by` différent de voicemail, l'utilisateur a parlé) :
  prendre le résumé comme réponse, mais le vérifier contre la transcription complète (le
  résumé est écrit par une IA). Appliquer les modifications demandées.
- **Répondeur / pas de réponse / échec** : ne pas rappeler aussitôt. Demander dans le chat,
  ou décider au mieux si l'utilisateur l'a autorisé, et dire ce qui a été choisi.
- **Encore en cours au délai** : continuer à interroger le même `call_id`, ne pas rappeler.
- Ce qui est dit au téléphone vaut pour la tâche en cours seulement. **Supprimer, publier
  (push, déploiement, message, mise en ligne) ou dépenser** demande une confirmation
  explicite dans le chat, même si l'utilisateur l'a évoqué au téléphone.
- Toujours résumer dans le chat : appel passé, ce qui a été dit, ce qui a été fait.
