# BuckMe – Schermate, stati e asset mancanti

Stato aggiornato con le decisioni ricevute (27/11/2026). ✅ = risolto · 🟡 = soluzione provvisoria · ⏳ = in attesa.

## A. Schermate

| # | Punto del flusso | Decisione | Stato | Implementazione |
|---|---|---|---|---|
| A1 | Conto corrente → **Paga qualcuno** | Riferimento `assets/paga qualcuno.jpeg` (solo intestazione "Suggeriti"), da completare liberamente | ✅ | `presentation/pay/`: suggeriti, ricerca, tutti i contatti → importo → "Paga X$" → conferma → ritorno a Conto corrente con saldo aggiornato |
| A2 | Conto corrente → **Buckati 'sti soldi** | Va bene Quantità | ✅ | rotta `/transfer` |
| A3 | Trova sportello → **Imposta la destinazione** | Apre Google Maps su un luogo qualsiasi | ✅ | `services/maps_service.dart` (ricerca "sportello bancomat", app Maps se installata, altrimenti browser) |
| A4 | Quantità → **inserimento importo** | Tastiera numerica di sistema | ✅ | `shared/widgets/amount_field.dart` (la prima cifra sostituisce il valore) |
| A5 | Quantità → **conferma** | Obiettivo modificabile toccando gli avatar in Home; se non è raggiunto il tasto si sblocca | ✅ | `presentation/goal/goal_editor_sheet.dart` + sblocco/trasferimento in Quantità |
| A6 | Transazioni → tap riga | Va bene così | ✅ | solo feedback di pressione |
| A7 | Header → avatar | Gestito da A5 | ✅ | apre l'editor dell'obiettivo |
| A8 | Conto per famiglie → livelli | Va bene così per ora | 🟡 | nessuna azione |
| A9 | Video | Verrà fornito in seguito | ⏳ | scena statica del primo fotogramma + barra simulata |

## B. Stati intermedi

| # | Dove | Stato | Note |
|---|---|---|---|
| B1 | Splash → Home | 🟡 | dissolvenza 550 ms dopo 1,6 s (non specificato) |
| B2 | Transizioni tra schermate | 🟡 | slide orizzontale con swipe-back |
| B3 | Contorno scuro su tap | 🟡 | trattato come stato *pressed* |
| B4 | "Buckati 'sti soldi" sbloccato | ✅ | bottone primario viola quando l'obiettivo non è raggiunto |
| B5 | Loop della mascotte | ✅ | dopo l'intro: battito di ciglia, piccola inclinazione verso la moneta, la moneta luccica (riflesso + stellina). Ciclo di 3,6 s |
| B6 | Obiettivo non raggiunto | ✅ | progress bar parziale, "Mancano X$ all'obiettivo", spunta vuota in Quantità |
| B7 | Caricamenti | ✅ | spinner nei bottoni durante trasferimento/pagamento |

## C. Asset grafici

| # | Asset | Stato | Note |
|---|---|---|---|
| C1 | Logo "b" + wordmark | ✅ | `assets/buckme logo.png` → ripulito (rumore nel canale alfa) e diviso in `assets/images/logo_mark.png` e `logo_wordmark.png` |
| C2 | Pattern di sfondo | ✅ | sfondo splash fornito (`splash_screen_bg.png`); tile del pattern per le altre schermate generata dal logo ufficiale |
| — | Icona app | ✅ | dal logo, come nella foto di riferimento (disco viola, "b" crema, anello crema). Android legacy/round/adaptive (+ monocromatica), iOS tutte le misure |
| C3 | Mascotte 3D | 🟡 | disegnata in codice |
| C4 | Moneta | 🟡 | disegnata in codice |
| C5 | Avatar memoji Jason / Lucia | ⏳ | segnaposto; basta aggiungere `assets/images/avatars/jason.png` e `lucia.png` |
| C6 | Icone (carta, salvadanaio, sportello, banconota) | 🟡 | disegnate in codice |
| C7 | Font | 🟡 | Inter (Google Fonts) |
| C8 | Video | ⏳ | vedi A9 |
| C9 | Palette ufficiale | 🟡 | stimata; viola splash/icona presi dagli asset forniti |

Per rigenerare logo, pattern e icone dopo aver sostituito i file sorgente:

```powershell
python tool/build_brand_assets.py
```
