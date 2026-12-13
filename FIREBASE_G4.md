# Firebase G4 — accesso approvato e regole

Progetto Firebase separato: `g4-grotte` (G4-Grotte), Realtime Database
europe-west1. Tutti i dati G4 stanno sotto il nodo `g4/`.

**Regole applicate da Peppe il 12 dicembre 2026** nel progetto
separato g4-grotte. Authentication email/password attivo,
Realtime Database europe-west1, app Android registrata e
configurazione inserita in lib/firebase_options.dart.

## Regola di accesso

- Registrazione = richiesta di accesso, stato `pending`.
- Chi è in attesa o rifiutato vede solo presentazione minima e
  schermata di accesso. Niente ospite libero dentro l'app.
- Amministratore iniziale: `peppevolpe@outlook.com`, più
  `g4.grotte@gmail.com` come mail del locale.
- Manuel, B e Alessandro fanno richiesta come tutti. Peppe li
  approva come **soci approvatori** dal Profilo >
  Richieste da approvare > «Approva approvatore». Da quel momento
  anche loro possono approvare nuove richieste.
- Ruoli: `pending` in attesa, `member` socio approvato,
  `approver` socio approvatore, `admin` amministratore.

## Passaggi per Peppe

1. Repo GitHub `G4-app` creato da Peppe, ancora vuoto.
2. Firebase Console > progetto `g4-grotte`: app Android registrata
   con package `com.peppemvolpe.g4`, appId
   `1:115914980778:android:556e129bdd683983e1bfd3`, già inserito
   in `lib/firebase_options.dart`, apiKey Android inserita.
3. Authentication > Sign-in method: Email/password attivo.
4. Realtime Database > Regole: nel progetto separato G4-Grotte
   incolla le regole complete qui sotto come regole del database.
5. Apri l'app e accedi con `peppevolpe@outlook.com`: sei già
   amministratore. Quando Manuel, B e Alessandro inviano la
   richiesta, approvalli come approvatori.
6. Prima di distribuire l'APK in pubblico, crea una chiave di
   firma stabile e mettila nei Secrets del repo G4-App
   (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`,
   `KEY_PASSWORD`). Senza chiave stabile la firma debug cambia
   tra build e l'aggiornamento sopra l'app installata fallisce.

## Dati sotto g4/

- `g4/users/{uid}` — email, nickname, status
  (`pending`/`approved`/`rejected`), role
  (`member`/`approver`/`admin`), reason, requestedAt,
  approvedBy, approvedAt
- `g4/ideas/{id}` — title, author, authorUid, votes, createdAt
- `g4/votes/{ideaId}/{uid}` — true, un voto per socio
- `g4/fund/{id}` — amount, name, authorUid, createdAt
- `g4/membershipRequests/{id}` — name, contact, level, uid,
  email, status, createdAt. Contiene contatti personali:
  la leggono solo amministratore e soci approvatori.
- `g4/news`, `g4/events` — riservati a novità ed eventi
  modificabili dai soci approvatori.

## Regole da incollare

Regole complete per il progetto separato G4-Grotte. Incolla tutto
questo JSON nella scheda Regole e pubblica:

```json
{
  "rules": {
    "g4": {
  "users": {
    ".indexOn": ["status"],
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin')))",
    "$uid": {
      ".read": "auth != null && (auth.uid == $uid || auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin')))",
      ".write": "auth != null && ((auth.uid == $uid && !data.exists() && newData.child('email').val() == auth.token.email && ((auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com') ? (newData.child('status').val() == 'approved' && newData.child('role').val() == 'admin') : (newData.child('status').val() == 'pending' && newData.child('role').val() == 'member'))) || (auth.uid == $uid && data.exists() && newData.child('status').val() == data.child('status').val() && newData.child('role').val() == data.child('role').val()) || ((auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin'))) && auth.uid != $uid))"
    }
  },
  "ideas": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')",
    "$idea": {
      ".write": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved') && (!data.exists() ? newData.child('authorUid').val() == auth.uid : (data.child('authorUid').val() == auth.uid || newData.child('title').val() == data.child('title').val()))"
    }
  },
  "votes": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')",
    "$idea": {
      "$uid": {
        ".write": "auth != null && auth.uid == $uid && !data.exists() && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')"
      }
    }
  },
  "fund": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')",
    "$entry": {
      ".write": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (!data.exists() && root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && newData.child('authorUid').val() == auth.uid))"
    }
  },
  "membershipRequests": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin')))",
    "$request": {
      ".write": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (!data.exists() && root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && newData.child('uid').val() == auth.uid))"
    }
  },
  "news": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')",
    ".write": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin')))"
  },
  "events": {
    ".read": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || root.child('g4/users/' + auth.uid + '/status').val() == 'approved')",
    ".write": "auth != null && (auth.token.email == 'peppevolpe@outlook.com' || auth.token.email == 'g4.grotte@gmail.com' || (root.child('g4/users/' + auth.uid + '/status').val() == 'approved' && (root.child('g4/users/' + auth.uid + '/role').val() == 'approver' || root.child('g4/users/' + auth.uid + '/role').val() == 'admin')))"
  }
    }
  }
}
```

In parole semplici: contenuti condivisi leggibili e scrivibili
solo da soci approvati, mai pubblici e mai da chi è in attesa.
Ogni utente legge e crea solo il proprio profilo in attesa e non
può approvarsi da solo. Elenco richieste e cambi di stato solo
per amministratore e soci approvatori. Richieste tessera con
contatti personali mai pubbliche.
