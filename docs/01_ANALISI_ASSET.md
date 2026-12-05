# BuckMe – Analisi degli asset (Fase 1)

## 0. Natura degli asset

- 33 file JPEG in `assets/`, 4032×3024 con orientamento EXIF 6 (cioè verticali 3024×4032).
- **Non sono screenshot**: sono **fotografie di un telefono** (Android con tasto home fisico, schermo ~16:9 senza notch) che esegue un prototipo di BuckMe.
- Conseguenze sulla fedeltà:
  - forte dominante calda (il bianco dell'header risulta `#DCD9B6`) → i colori sono stati **corretti a stima** (scala R×1.15, G×1.17, B×1.40 sul bianco di riferimento);
  - prospettiva, moiré e riflessi → misure in dp ricavate per proporzione, non misurabili al pixel;
  - la status bar non compare: il prototipo gira a schermo intero.
- Gli scatti hanno timestamp EXIF progressivi (10:44:49 → 10:45:26) e numerazione a raffica (~10 scatti/s). La numerazione è stata usata come **asse temporale** per ricostruire flusso e animazione.

## 1. Inventario e classificazione

| File | Ora | Tipo | Contenuto |
|---|---|---|---|
| 7637 | 44:49 | Schermata | **Splash**: fondo viola con pattern di "b", logo "b" bianco + wordmark `buckme` |
| 7646 | 44:50 | Schermata + frame 0 | **Home** (in cima): header, card Conto corrente 14.476$, card Conto per famiglie (riquadro grigio vuoto) |
| 7647–7664 | 44:50–52 | **Frame animazione** | Mascotte "b" che cade nel riquadro grigio, moneta che le rimbalza in testa (13 frame) |
| 7673 | 44:53 | Stato scroll | Home scrollata: famiglie + Trova sportello + inizio FAQ |
| 7676 | 44:53 | Stato focus | Come 7673, contorno scuro su "Come funzionano i limiti?" |
| 7688, 7696 | 44:55 | Stato scroll | Home in fondo: 4 FAQ, contorno su "Video del conto…" |
| 7725 | 44:58 | Stato | Home di nuovo in cima (mascotte a riposo) |
| 7735 | 44:59 | Schermata | **Conto corrente** (dettaglio) |
| 7767, 7777 | 45:02–03 | Frame animazione | Ritorno in Home: l'animazione **riparte** (mascotte in caduta, poi moneta sull'occhio) |
| 7790 | 45:05 | Schermata | **Conto per famiglie** (dettaglio) – moneta sulla fronte |
| 7814 | 45:07 | Schermata | **Transazioni** |
| 7838 | 45:10 | Schermata | **Conto per famiglie** – moneta a terra (fine animazione) |
| 7848 | 45:11 | Schermata | **Quantità** (trasferimento 100$) |
| 7894, 7914 | 45:15–17 | Stato scroll | Home scrollata (ritorno da Quantità) |
| 7940 | 45:20 | Schermata | **FAQ** "Come funzionano i limiti?" |
| 7959 | 45:22 | Schermata | **FAQ** "Ogni quanto sarà possibile fare un upgrade al mio conto?" |
| 7983 | 45:24 | Schermata | **FAQ** "Come funziona il conto di risparmio per famiglie?" |
| 8003 | 45:26 | Schermata | **Video** del conto di risparmio (primo fotogramma + barra di avanzamento) |

**Schermate effettive: 10** — Splash, Home, Conto corrente, Conto per famiglie, Transazioni, Quantità, FAQ ×3 (stesso layout), Video.
**Frame di animazione: 15** (7646–7664, 7767, 7777). **Stati intermedi (scroll/focus): 8.**

## 2. Sequenza di navigazione ricostruita

```
Splash ──► Home
           ├─ tap card "Conto corrente" ─► Conto corrente
           │      ├─ "Paga qualcuno"       ─► ❓ mancante
           │      ├─ "Buckati 'sti soldi"  ─► ❓ (presumibilmente Quantità)
           │      └─ "Vedi transazioni"    ─► Transazioni (dedotto)
           ├─ tap card "Conto per famiglie" ─► Conto per famiglie
           │      ├─ "Buckati 'sti soldi"  ─► Quantità        (7838 → 7848, 1 s)
           │      └─ "Vedi transazioni"    ─► Transazioni     (7790 → 7814, 2 s)
           │                                   Quantità: "Annulla" ─► indietro
           ├─ "Imposta la destinazione" (Trova sportello) ─► ❓ mancante
           ├─ FAQ 1/2/3 ─► pagina FAQ a tutto schermo ─ "OK" ─► Home
           └─ FAQ 4 "Video del conto…" ─► Video
```

Il ritorno in Home (7767) fa **ripartire** l'animazione della mascotte; anche il dettaglio Conto per famiglie mostra la mascotte animata (7790 moneta in testa → 7838 moneta a terra).

## 3. Animazione della "b" con la moneta (frame per frame, Δ≈100 ms)

| t | Frame | Mascotte | Moneta |
|---|---|---|---|
| 0.0 s | 7646 | assente | — |
| 0.1 s | 7647 | spunta dal bordo superiore del riquadro (clippata) | — |
| 0.2 s | 7648 | in caduta, occhi aperti tristi; ombra piccola e tenue a terra | — |
| 0.3 s | 7649 | quasi a terra, **allungata in verticale** (stretch); ombra più grande | — |
| 0.4 s | 7650 | **atterra schiacciata** (squash), occhi chiusi | appare in alto a destra, piccola, in rotazione |
| 0.5 s | 7651 | torna alla forma, occhi chiusi | **colpisce la testa** (lato destro della pancia) |
| 0.6 s | 7652 | occhi si aprono, palpebre pesanti, broncio | rimbalza verso il basso a destra |
| 0.7–1.1 s | 7653–7657 | espressione seccata stabile | resta appoggiata sulla "fronte", oscilla/ruota |
| 1.2 s | 7658 | — | scivola **sopra l'occhio destro** |
| 1.5 s | 7661 | — | scende in basso a destra |
| 1.8 s | 7664 | stato finale | **a terra** accanto alla mascotte |
| (rip.) | 7777 | palpebre semichiuse (battito) | sull'occhio |

Implementazione: animazione **nativa Flutter** (`AnimationController` 60/120 FPS + `CustomPainter`), timeline unica di 2,2 s con curve `easeIn` (caduta), squash & stretch, `elasticOut`/`bounceOut` (rimbalzi), rotazione 3D della moneta (scala X = cos θ). Lottie/Rive richiederebbero un file sorgente che non esiste: quando arriverà l'asset originale si potrà sostituire il painter senza toccare le schermate.

## 4. Design system ricavato

| Token | Valore stimato | Dove |
|---|---|---|
| `primary` | `#5B2BD9` | bottoni pieni, importi, titoli nav, progress bar |
| `splashTop/Bottom` | `#7B2FF2 → #8A38EE` | splash |
| `cardGradient` | `#6A2EE6 → #B33FE6` (+ "b" rosa `#E25BEA` in trasparenza) | card saldo |
| `background` | `#F1ECF6` + pattern "b" | Home, Transazioni, Quantità |
| `surface` | `#FFFFFF` (≈88 % opacità) | card |
| `illustrationGray` | `#D9D9D9` | riquadro mascotte |
| `familyBackground` | `#E3E3E3 → #EDEDED` | dettaglio famiglie |
| `textPrimary` | `#2A2733` | testi |
| `outline` | `#77737F` | pill outline |
| `focusOutline` | `#2B2540` 1,5 dp | stato "selezionato/premuto" |
| Mascotte | fronte `#CDACE1`, fianco `#7F5CC6`, ombra fianco `#5B3BB0` | |
| Moneta | `#F5B81C` / bordo `#D98A00` | |
| Video | cielo `#E6B5EC → #EAD6E8`, sole `#9F6BE6`, nuvole `#FFF4EC` | |

Tipografia: sans geometrica tipo **Inter** (titoli 600–800, corpo 400); wordmark arrotondato tipo **Quicksand Bold**. Raggi: card 16 dp, bottoni 8 dp, pill 999. Nessuna ombra evidente; separatori 1 dp.

Componenti ricorrenti: header (logo + avatar sovrapposti), nav bar (chevron + titolo viola centrato), card bianca arrotondata, pill outline con icona, progress bar, action sheet inferiore (maniglia + bottone primario + secondari), voce FAQ con chevron, card transazione, logo "b", pattern di "b", mascotte, moneta.

## 5. Dubbi sul comportamento

1. **Contorno scuro** che compare su card/voci/bottoni (7646, 7658–7664, 7676, 7696, 7735, 7777, 7814, 7848): è uno stato *pressed*, un focus persistente o un "elemento selezionato"? → implementato come **stato premuto** che resta visibile fino alla navigazione.
2. **"Buckati 'sti soldi" in Quantità** ha un lucchetto ed è grigio: è disabilitato perché l'obiettivo è già raggiunto? Quando si sblocca?
3. **Quantità**: come si inserisce l'importo (tastierino, tastiera di sistema, slider)? Cosa fa il pulsante circolare con chevron tra i due conti (inverte origine/destinazione)?
4. I valori in Quantità (14.376$ / 5.100$) sono **anteprima post-trasferimento**: confermato?
5. **Splash → Home**: dissolvenza, zoom del logo o taglio netto? Durata della splash?
6. L'animazione della mascotte va **rigiocata a ogni ritorno in Home** (come in 7767) e anche nel dettaglio famiglie?
7. Gli avatar nell'header sono toccabili? (profilo / cambio membro famiglia)
8. Il video: contenuto, durata, controlli (play/pausa, chiusura, fine video)?
9. I 4 livelli ("Bucko di un quattrino" + 3 lucchetti): nomi e soglie degli altri livelli.

## 6. Schermate e stati mancanti – cosa fornire

Vedi [`02_SCHERMATE_MANCANTI.md`](02_SCHERMATE_MANCANTI.md).
