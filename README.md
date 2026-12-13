# G4

App Android di G4 — Giochi, amici e idee a Grotte.
Si installa con il file APK, senza Play Store.

L'app è **ad accesso approvato**: chi si registra resta in attesa
finché Peppe o un socio approvatore non approva la richiesta.
Niente accesso libero da ospite.

Sezioni per i soci approvati:

- Casa: presentazione, mappa approssimativa di Grotte in alto, novità
- Aree: Giochi, Cibo, Amici, Lettura, Libri, Manga
- Idee: idee condivise online con voti
- Tessere: Base 15€, Sostenitore 25€, Benefattore 50€ all'anno
- Fondi: raccolta fondi obiettivo 2.000€ ed eventi della settimana
- Profilo: ruolo, richieste da approvare per gli approvatori, contatti

Contatto del locale: g4.grotte@gmail.com

## Dati online

Firebase, progetto separato `g4-grotte`, nodo `g4/` (idee, voti,
fondi, richieste tessera, utenti e approvazioni). Authentication
email/password attivo, Realtime Database europe-west1, app Android
registrata e regole di accesso approvato pubblicate da Peppe il
12 dicembre 2026. Dettagli in `FIREBASE_G4.md`.

## Compilazione APK

Con GitHub Actions: a ogni push su `main` il workflow
`.github/workflows/build-apk.yml` costruisce APK debug e release
come artifact.

Prima della distribuzione pubblica serve una **chiave di firma
stabile** nei Secrets del repo (`KEYSTORE_BASE64`,
`KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`). Senza, la
release usa la firma debug della macchina di build, che cambia
tra una build e l'altra e impedisce di aggiornare l'app sopra
quella già installata.
