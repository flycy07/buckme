# BuckMe

Versione web (installabile su iPhone come PWA) di BuckMe: il conto di risparmio
personale con soldi finti, ricostruito in Flutter a partire dalla repo
[Nicovic17/buckme](https://github.com/Nicovic17/buckme) e dai mockup in `docs/`.

Non è un conto vero e non gestisce denaro reale: tutti gli importi sono in euro
e restano sul telefono.

## Cosa c'è dentro

- **Profili**: ogni persona ha il suo risparmio, salvato separatamente.
- **Risparmio** con obiettivo, livelli, movimenti e animazione del salvadanaio
  quando si mettono da parte i soldi.
- **Prestiti**: si presta una somma a qualcuno, esce dal risparmio e resta in
  corso finché non torna. Ogni prestito genera un link da mandare al debitore.
- **Debiti ricevuti**: chi apre un link su un telefono con BuckMe trova la somma
  in "Da restituire", con promemoria dopo 15 giorni.
- **Contatti**: chi ha già ricevuto soldi da te resta in elenco, e con un tocco
  presti di nuovo senza riscrivere il nome.
- **Tessera Wallet**: `BuckMe.pkpass`, servita dal sito.

## Come è fatta

- Flutter (Dart), compilata in web statico (`build/web`).
- Nessun backend: i dati stanno nel `localStorage` del browser, una chiave per
  profilo (`flutter.buckme.*`).
- Un link di prestito è `#/prestito?d=<token base64url>`: contiene importo,
  nome e nota, quindi funziona anche senza server.
- Il sito è servito da un Cloudflare Worker minimale (`site/worker.js`) che
  restituisce gli asset e la tessera `.pkpass` con il MIME corretto.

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
| `docs/` | analisi, flusso di navigazione, architettura, mockup |

## Note

- La tessera Wallet è firmata da un servizio esterno (WalletWallet) perché
  firmare un pass con un certificato proprio richiede l'account Apple Developer
  a pagamento. Il file `.pkpass` è generato e poi servito dal sito.
- La tessera non apre l'app: Apple permette i link dal pass solo con le
  "featured actions", che sono a pagamento.
- Il progetto segue il design dell'app originale (parole comprese: "Buckati
  'sti soldi", "Soldi buckati!").
