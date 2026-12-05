# BuckMe

Versione web (installabile su iPhone come PWA) di BuckMe: il conto di risparmio
personale con soldi finti, ricostruito in Flutter a partire dalla repo
[Nicovic17/buckme](https://github.com/Nicovic17/buckme).

Non è un conto vero e non gestisce denaro reale: tutti gli importi sono in euro
e restano sul telefono.

## Cosa c'è dentro

- **Profili**: ogni persona ha il suo risparmio, salvato separatamente.
- **Risparmio** con obiettivo, livelli, movimenti e animazione del salvadanaio
  quando si mettono da parte i soldi.
- **Prestiti**: si presta una somma a qualcuno, esce dal risparmio e resta in
  corso finché non torna. Ogni prestito genera un link da mandare al debitore,
  con la condivisione del telefono o con una ricevuta via email.
- **Debiti ricevuti**: chi apre un link su un telefono con BuckMe trova la somma
  in "Da restituire", con promemoria dopo 15 giorni.
- **Contatti**: chi ha già ricevuto soldi da te resta in elenco, e con un tocco
  presti di nuovo senza riscrivere il nome.
- **Account**: si entra con un codice di 6 cifre inviato via email, così non
  c'è nessuna password da ricordare; chi preferisce può comunque usare una
  password (con codice di recupero per cambiarla). I dati si salvano sul server
  e si ritrovano su un altro telefono, anche partendo da zero ("Ho già un
  account" nella prima schermata). Senza account restano sul dispositivo.
- **Tessera Wallet**: `BuckMe.pkpass`, servita dal sito.

## Come è fatta

- Flutter (Dart), compilata in web statico (`build/web`).
- Nessun backend: i dati stanno nel `localStorage` del browser, una chiave per
  profilo (`flutter.buckme.*`).
- Un link di prestito è `#/prestito?d=<token base64url>`: contiene importo,
  nome e nota, quindi funziona anche senza server.
- Il sito è servito da un Cloudflare Worker (`site/worker.js`) che gestisce
  l'accesso, l'API `/api/state`, gli asset e la tessera `.pkpass` con il MIME
  corretto. Il sorgente sta in `server/worker.js` ed è impacchettato con
  esbuild (`cd server && npm install && node build.mjs`).
- Con l'accesso attivo i dati di questo telefono (profilo, risparmio, prestiti,
  debiti, contatti) vengono salvati in D1 sotto l'utente della sessione; al
  primo avvio su un altro telefono vengono scaricati. Le modifiche fatte offline
  restano segnate e vengono inviate appena si torna online.
- Le password sono salvate solo come hash (PBKDF2-SHA256, sale diverso per
  ognuno); la sessione è un token casuale in un cookie HttpOnly che dura 180
  giorni. Le scritture sono accettate solo dall'origine del sito.
- Le email (codice di accesso e ricevute dei prestiti) partono con Brevo: al
  Worker servono `BREVO_API_KEY` e `MAIL_FROM` (l'indirizzo mittente verificato
  su Brevo). Senza queste due variabili il codice via email non parte e l'app
  lo dice, lasciando disponibili la password e la condivisione del link.

## Sviluppo

```bash
flutter pub get
flutter run -d chrome
```

Build statica:

```bash
flutter build web --release --no-web-resources-cdn
```

Il risultato in `build/web` va copiato in `site/web` per la pubblicazione (quella
cartella è un artefatto di build e non sta nel repo).

## Struttura

| Percorso | Contenuto |
|---|---|
| `lib/presentation/` | schermate (home, risparmio, prestiti, movimenti, profilo) |
| `lib/state/` | controller che tengono i dati condivisi |
| `lib/data/` | modelli, repository e le sorgenti locali |
| `lib/shared/` | widget riusabili (card, bottoni, pannelli, campo importo) |
| `web/` | icone, manifest PWA e pagina di avvio |
| `assets/images/`, `assets/video/` | immagini e video usati dall'app |
| `server/` | Worker: accesso, API dei dati (`/api/state`), build con esbuild |
| `docs/` | analisi, flusso di navigazione, architettura |

## Note

- La tessera Wallet è firmata da un servizio esterno (WalletWallet) perché
  firmare un pass con un certificato proprio richiede l'account Apple Developer
  a pagamento. Il file `.pkpass` è generato e poi servito dal sito.
- La tessera non apre l'app: Apple permette i link dal pass solo con le
  "featured actions", che sono a pagamento.
- Il progetto segue il design dell'app originale (parole comprese: "Buckati
  'sti soldi", "Soldi buckati!").
