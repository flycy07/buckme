# BuckMe – Architettura

## Scelta tecnologica: Flutter

| Criterio | Flutter | React Native |
|---|---|---|
| Fedeltà grafica | Motore di rendering proprio (Impeller): pixel identici su Android e iOS | Componenti nativi diversi per piattaforma |
| Animazioni custom (mascotte, squash & stretch, moneta 3D) | `CustomPainter` + `AnimationController` a 60/120 FPS sul thread UI/raster | Richiede Reanimated + Skia come librerie esterne |
| Codebase unica | Sì (Dart) | Sì (JS/TS) |
| Integrazione backend futura | Pacchetti ufficiali Firebase/Supabase/HTTP | Equivalente |

Non ci sono motivazioni tecniche concrete per preferire React Native: la priorità è la fedeltà visiva e un'animazione disegnata a mano, ambito in cui Flutter è più diretto.
**Animazione**: nativa (nessun Rive/Lottie) perché non esiste un file sorgente da importare; la timeline è ricostruita dai fotogrammi in codice puro e testabile (`mascot_timeline.dart`).

## Struttura

```
lib/
├── main.dart                     bootstrap, system UI, avvio caricamento dati
├── app/
│   ├── app_scope.dart            composition root (DI) + InheritedWidget
│   └── buckme_app.dart           MaterialApp, tema, router
├── core/
│   ├── routing/app_router.dart   rotte, transizioni, RouteObserver, UndefinedFlow
│   ├── theme/                    colori, tipografia, dimensioni, ThemeData
│   └── utils/money_format.dart   formattazione "14.476$"
├── data/                         ── Data layer ──
│   ├── models/models.dart        modelli immutabili
│   ├── datasources/              contratti (BankingDataSource…) + implementazioni mock
│   ├── mock/mock_data.dart       dati dimostrativi trascritti dagli screenshot
│   └── repositories/             contratti AccountRepository/ContentRepository + impl.
├── state/                        ── State management ──
│   └── accounts_controller.dart  ChangeNotifier condivisi tra le schermate
├── services/                     ── Servizi ──
│   └── maps_service.dart         apertura di Google Maps (url_launcher)
├── animations/mascot/            ── Animazioni ──
│   ├── mascot_timeline.dart      timeline pura: intro (0–2 s) + loop di 3,6 s
│   ├── mascot_painter.dart       disegno vettoriale di mascotte e moneta
│   └── mascot_scene.dart         intro + loop, riproducibile (playToken, reduce motion)
├── shared/                       ── Componenti condivisi ──
│   ├── painters/                 icone lineari
│   └── widgets/                  logo/pattern (immagini), card, pill, bottoni, campo importo,
│                                 action sheet, bottom sheet di conferma, header, nav bar…
└── presentation/                 ── Presentation layer: una cartella per schermata ──
```

### Flusso dei dati

```
Widget ──legge──► Controller (ChangeNotifier) ──► Repository (interfaccia) ──► DataSource (interfaccia)
                                                                              └─ oggi: Mock*DataSource
```

- I widget non conoscono repository o data source: leggono i controller da `AppScope.of(context)` e si ricostruiscono con `ListenableBuilder` solo dove serve.
- **Nessuna dipendenza di state management** (Provider/Riverpod/Bloc): `ChangeNotifier` + `InheritedWidget` bastano per questa dimensione; il passaggio a Riverpod/Bloc tocca solo `app/` e `state/`.
- Dipendenze esterne: `google_fonts` (Inter) e `url_launcher` (Google Maps).

## Asset di brand

`tool/build_brand_assets.py` (Python + Pillow + SciPy) genera dagli originali in `assets/`:
- `assets/images/logo_mark.png`, `logo_wordmark.png`, `logo_full.png`: logo ripulito dal rumore del canale alfa, bianco, colorato a runtime;
- `assets/images/pattern_tile.png`: tile ripetibile del pattern di "b";
- `assets/images/splash_bg.jpg`: sfondo splash;
- icone launcher Android (legacy, round, adaptive + monocromatica) e iOS (tutte le misure, senza alfa).

Le foto JPEG di riferimento in `assets/` non sono incluse nel bundle (in `pubspec.yaml` è dichiarata solo `assets/images/`).

## Come collegare un backend reale

1. Implementare `BankingDataSource` (es. `RestBankingDataSource`, `FirebaseBankingDataSource`, `SupabaseBankingDataSource`) in `lib/data/datasources/`.
2. Passarlo in `main.dart`: `AppDependencies(banking: RestBankingDataSource(client))`.
3. Nessuna modifica a schermate, controller o repository.

Punti di estensione previsti (non implementati, come richiesto):

| Servizio | Dove si innesta |
|---|---|
| Autenticazione | nuovo `AuthRepository` in `data/repositories`, `AuthController` in `state/`, rotta di login prima di `/home` in `app_router.dart` |
| Firebase / Supabase | nuovi data source; init in `main.dart` prima di `AppDependencies` |
| API REST | data source con client HTTP; mapping JSON → modelli in `data/models` |
| Database locale / persistenza | data source locale (es. Drift/Hive) dietro la stessa interfaccia, o cache nel repository |
| Notifiche push | `lib/services/` (da creare) + deep link verso le rotte esistenti |

## Prestazioni e qualità

- Animazione: due `AnimationController` (intro + loop), painter con `repaint:` (nessun rebuild dei widget a ogni frame), `RepaintBoundary` attorno a mascotte, pattern e scena video.
- Pattern di "b": path del logo calcolato una sola volta e messo in cache.
- `MediaQuery.disableAnimations` (riduci movimento) → la mascotte appare direttamente nella posa finale.
- Safe area: header e nav bar si estendono sotto la status bar; action sheet rispettano l'inset inferiore.
- Testo: `textScaler` limitato a 1.2× per mantenere le proporzioni delle card.
- Orientamento bloccato in verticale; launch screen nativa viola (Android 12+ incluso) per evitare il flash bianco.

## Test

- `test/mascot_frames_test.dart`: renderizza la timeline agli stessi istanti delle foto (`test/goldens/mascot_frames.png`, confronto in `docs/mockups/confronto_animazione.jpg`) e il loop (`test/goldens/mascot_idle.png`).
