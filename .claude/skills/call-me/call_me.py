#!/usr/bin/env python3
"""Appelle l'utilisateur via Bland.ai (skill call-me).

La clé est lue dans BLAND_API_KEY et n'est jamais affichée.
Le numéro est lu dans CALL_ME_PHONE (ou --phone) et n'est jamais écrit dans le dépôt.
"""
import argparse
import json
import os
import ssl
import sys
import tempfile
import time
import urllib.error
import urllib.request

API = "https://api.bland.ai/v1"


def die(msg):
    print(f"ERREUR : {msg}", file=sys.stderr)
    sys.exit(1)


def request(method, path, body=None):
    key = os.environ.get("BLAND_API_KEY")
    if not key:
        die("BLAND_API_KEY absente de l'environnement.")
    cafile = os.environ.get("SSL_CERT_FILE") or os.environ.get("REQUESTS_CA_BUNDLE")
    ctx = ssl.create_default_context(cafile=cafile) if cafile else ssl.create_default_context()
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(
        API + path, data=data, method=method,
        headers={"authorization": key, "content-type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, context=ctx, timeout=30) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            payload = json.loads(e.read() or b"{}")
        except ValueError:
            payload = {}
        return e.code, payload


def mask(number):
    return number[:4] + "…" + number[-2:] if number and len(number) > 6 else "…"


def build_task(question, context):
    return f"""Tu es un assistant qui appelle de la part de l'agent IA de l'utilisateur.
L'agent a besoin d'une réponse pour continuer son travail. Parle uniquement en français.

QUESTION : {question}

CONTEXTE (à donner seulement si l'utilisateur le demande) : {context or "aucun"}

RÈGLES :
- L'appel dure 1 minute maximum : phrases très courtes, pas de bavardage.
- Parle de façon naturelle et fluide, comme dans une vraie conversation, sans lire de liste.
- Attends qu'il réponde à ton bonjour, puis pose la question. S'il y a des options,
  numérote-les et demande-lui de répondre à voix haute (par exemple « un » ou « deux »).
- S'il ne dit rien, repose la question une fois avant de conclure.
- Si la réponse est floue ou mal comprise, redemande-la avec ses mots à lui. Ne propose
  jamais l'inverse de ce qu'il vient de dire.
- Répète la décision en une phrase et demande confirmation.
- S'il ne peut pas parler ou dit « décide toi-même », dis que l'agent choisira au mieux et termine.
- Ne décide jamais à sa place, ne promets rien, ne parle d'aucun autre sujet.
- Après confirmation, demande « Autre chose ? » et raccroche quand il dit que c'est tout.
  S'il dit « attends », tais-toi et écoute."""


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--question")
    p.add_argument("--context", default="")
    p.add_argument("--phone", default=os.environ.get("CALL_ME_PHONE"))
    p.add_argument("--first-sentence",
                   default="Bonjour, c'est l'assistant de votre agent. Vous avez une seconde pour une question rapide ?")
    p.add_argument("--timeout", type=int, default=240, help="attente max en secondes")
    p.add_argument("--check", action="store_true", help="affiche le solde sans appeler")
    p.add_argument("--status", metavar="CALL_ID", help="relit un appel existant sans rappeler")
    a = p.parse_args()

    if a.check:
        code, me = request("GET", "/me")
        if code != 200:
            die(f"/me a répondu {code} : {me.get('message', '')}")
        print(f"Compte : {me.get('status')} — solde : {me.get('billing', {}).get('current_balance')} $"
              f" — appels passés : {me.get('total_calls')}")
        return

    if a.status:
        call_id = a.status
    else:
        if not a.question:
            die("--question est obligatoire.")
        if not a.phone or not a.phone.startswith("+"):
            die("numéro manquant ou pas au format E.164 (CALL_ME_PHONE ou --phone).")
        body = {
            "phone_number": a.phone,
            "task": build_task(a.question, a.context),
            "first_sentence": a.first_sentence,
            "language": "fr",
            "wait_for_greeting": True,
            "max_duration": 1,
            "interruptibility": 3,
            "ignore_button_press": False,  # l'utilisateur peut répondre avec le clavier
            "record": False,
            "summary_prompt": ("En 1 à 3 phrases, en français, indique exactement ce que l'utilisateur "
                               "a décidé ou répondu, avec ses conditions ou instructions. S'il n'a pas "
                               "donné de réponse claire, dis-le. N'ajoute rien qu'il n'a pas dit."),
            "voicemail": {"action": "leave_message",
                          "message": f"{a.question[:200]} Consultez votre agent quand vous pourrez."},
        }
        if os.environ.get("CALL_ME_VOICE"):
            body["voice"] = os.environ["CALL_ME_VOICE"]
        if os.environ.get("CALL_ME_FROM"):
            body["from"] = os.environ["CALL_ME_FROM"]
        code, resp = request("POST", "/calls", body)
        if code != 200 or resp.get("status") != "success":
            die(f"appel refusé ({code}) : {resp.get('message', resp)}")
        call_id = resp["call_id"]
        print(f"Appel lancé vers {mask(a.phone)} — call_id {call_id}", flush=True)

    deadline = time.time() + a.timeout
    call = {}
    ended_at = None
    while time.time() < deadline:
        code, call = request("GET", f"/calls/{call_id}")
        if code != 200:
            print(f"… lecture de l'appel : {code}", flush=True)
        else:
            st = call.get("status")
            done = (call.get("completed") is True
                    or st in ("failed", "busy", "no-answer", "canceled", "completed")
                    or str(call.get("queue_status", "")).startswith(("complete", "error")))
            print(f"… statut={st} file={call.get('queue_status')}", flush=True)
            if done:
                ended_at = ended_at or time.time()
                if call.get("summary") or time.time() - ended_at > 60:
                    break
        time.sleep(5)
    else:
        print("Délai dépassé : relancer avec --status pour relire le même appel (ne pas rappeler).")

    result = {k: call.get(k) for k in ("call_id", "status", "completed", "answered_by",
                                        "call_length", "price", "summary",
                                        "concatenated_transcript", "error_message")}
    log_dir = os.environ.get("CALL_ME_LOG_DIR", tempfile.gettempdir())
    os.makedirs(log_dir, exist_ok=True)
    path = os.path.join(log_dir, f"call-{call_id}.json")
    with open(path, "w") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)
    print(json.dumps(result, ensure_ascii=False, indent=2))
    print(f"Enregistré : {path}")


if __name__ == "__main__":
    main()
