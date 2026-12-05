# BuckMe – Diagramma del flusso di navigazione

Linee continue: flussi visibili negli asset o confermati. Nodi verdi: aggiunti su indicazione (27/11/2026). Nodi grigi: in attesa di materiale.

```mermaid
flowchart TD
    Splash["Splash<br/>(7637, sfondo fornito)"] -->|1,6 s · dissolvenza| Home

    subgraph Home["Home (7646 → 7696)"]
        H0["Avatar nell'header"]
        H1["Card Conto corrente<br/>14.476$"]
        H2["Card Conto per famiglie<br/>+ mascotte (intro + loop)"]
        H3["Trova sportello"]
        H4["Domande frequenti ×4"]
    end

    H0 --> GOAL["Modifica obiettivo<br/>(bottom sheet)"]:::added
    H1 --> CC["Conto corrente<br/>(7735)"]
    H2 --> CF["Conto per famiglie<br/>(7790, 7838)"]
    H3 -->|Imposta la destinazione| MAPS["Google Maps<br/>(app esterna)"]:::added
    H4 -->|FAQ 1-3| FAQ["Pagina FAQ + OK<br/>(7940, 7959, 7983)"]
    H4 -->|FAQ 4| VID["Video<br/>(8003)"]:::pending
    FAQ -->|OK| Home

    CC -->|Paga qualcuno| PAY["Paga qualcuno<br/>(suggeriti + contatti)"]:::added
    PAY --> PAYA["Importo + Paga"]:::added
    PAYA --> OK1["Pagamento inviato"]:::added
    OK1 -->|OK| CC
    CC -->|Buckati 'sti soldi| Q
    CC -->|Vedi transazioni| TX

    CF -->|Buckati 'sti soldi| Q["Quantità<br/>(7848)"]
    CF -->|Vedi transazioni| TX["Transazioni<br/>(7814)"]

    Q -->|Annulla| CF
    Q -->|"Buckati 'sti soldi<br/>(🔒 se obiettivo raggiunto)"| OK2["Soldi buckati!"]:::added
    OK2 -->|OK| CF
    GOAL -.->|obiettivo > saldo: sblocca| Q

    classDef added fill:#e6f7ea,stroke:#2e8b57,color:#174d2e;
    classDef pending fill:#eeeeee,stroke:#999,color:#555;
```

## Sequenza temporale osservata (EXIF)

| Ora | Schermata | Azione dedotta |
|---|---|---|
| 44:49 | Splash | avvio |
| 44:50–52 | Home | animazione mascotte |
| 44:53–55 | Home (scroll) | scroll fino alle FAQ |
| 44:58 | Home (in cima) | scroll su |
| 44:59 | Conto corrente | tap card saldo |
| 45:02 | Home | indietro → **la mascotte riparte** |
| 45:05 | Conto per famiglie | tap card famiglie |
| 45:07 | Transazioni | "Vedi transazioni" |
| 45:10 | Conto per famiglie | indietro |
| 45:11 | Quantità | "Buckati 'sti soldi" |
| 45:15–17 | Home (scroll) | indietro ×2, scroll |
| 45:20 / 22 / 24 | FAQ 1 / 2 / 3 | tap FAQ, OK |
| 45:26 | Video | tap "Video del conto…" |

## Rotte implementate

| Rotta | Schermata | File |
|---|---|---|
| `/` | Splash | `lib/presentation/splash/splash_screen.dart` |
| `/home` | Home | `lib/presentation/home/home_screen.dart` |
| `/current-account` | Conto corrente | `lib/presentation/current_account/current_account_screen.dart` |
| `/family-account` | Conto per famiglie | `lib/presentation/family_account/family_account_screen.dart` |
| `/transactions` | Transazioni | `lib/presentation/transactions/transactions_screen.dart` |
| `/transfer` | Quantità | `lib/presentation/transfer/transfer_amount_screen.dart` |
| `/faq` (arg `FaqItem`) | FAQ | `lib/presentation/faq/faq_screen.dart` |
| `/video` | Video | `lib/presentation/video/video_screen.dart` |
| `/pay` | Paga qualcuno | `lib/presentation/pay/pay_screen.dart` |
| `/pay/amount` (arg `Contact`) | Importo pagamento | `lib/presentation/pay/pay_amount_screen.dart` |
| bottom sheet | Modifica obiettivo | `lib/presentation/goal/goal_editor_sheet.dart` |

Le azioni ancora senza destinazione (tap su transazione, chevron tra i conti in Quantità) chiamano `UndefinedFlow.notify(...)`: in **debug** mostrano un avviso, in **profile/release** non fanno nulla oltre al feedback di pressione.
