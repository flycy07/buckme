import '../models/models.dart';

/// Demo data used by the in-memory data source.
abstract final class MockData {
  static const jason = FamilyMember(
    id: 'jason',
    name: 'Jason',
    avatarAsset: 'assets/images/avatars/jason.png',
  );
  static const lucia = FamilyMember(
    id: 'lucia',
    name: 'Lucia',
    avatarAsset: 'assets/images/avatars/lucia.png',
  );

  /// People the prototype can pay to (contact flows).
  static const members = [jason, lucia];

  static const contacts = [
    Contact(id: 'lucia', name: 'Lucia', handle: '@lucia', member: lucia),
    Contact(id: 'jason', name: 'Jason', handle: '@jason', member: jason),
    Contact(id: 'marco', name: 'Marco', handle: '@marco.v'),
    Contact(id: 'giulia', name: 'Giulia', handle: '@giuly'),
    Contact(id: 'sofia', name: 'Sofia', handle: '@sofia_r'),
    Contact(id: 'luca', name: 'Luca', handle: '@luca88'),
    Contact(id: 'elena', name: 'Elena', handle: '@elena.b'),
  ];

  static const suggestedContactIds = ['lucia', 'jason', 'marco', 'giulia'];

  static const currentAccount = CurrentAccount(id: 'cc-001', balance: 14476, limit: 15000);

  /// A brand new savings account: nothing saved yet, first goal to reach.
  static const savingsAccount = SavingsAccount(
    id: 'sav-001',
    balance: 0,
    goal: 1000,
    levels: [
      SavingsLevel(name: 'Bucko di un quattrino', threshold: 2000, unlocked: false),
      SavingsLevel(name: '', threshold: 0, unlocked: false),
      SavingsLevel(name: '', threshold: 0, unlocked: false),
      SavingsLevel(name: '', threshold: 0, unlocked: false),
    ],
  );

  /// Ledger, newest first: empty on a fresh account.
  static List<SavingsMove> get savingsMoves => [];

  /// Loans: empty on a fresh account.
  static List<Loan> get loans => [];

  static const faqs = [
    FaqItem(
      id: 'save',
      question: 'Come segno quello che metto da parte?',
      answer: [
        "Apri il tuo risparmio e tocca \"Buckati 'sti soldi\": scrivi la somma che hai "
            'messo da parte e il saldo si aggiorna subito.',
        'Se invece li spendi, usa "Preleva": il saldo scende e la spesa resta nello '
            'storico dei movimenti.',
      ],
    ),
    FaqItem(
      id: 'loans',
      question: 'Come funzionano i prestiti?',
      answer: [
        'Con "Presta a qualcuno" scrivi a chi hai prestato i soldi e quanto: la somma '
            'esce dal risparmio e resta segnata tra i prestiti in attesa.',
        'Quando te li restituiscono tocca "Restituito": la somma rientra nel saldo e '
            'il prestito passa tra quelli chiusi.',
      ],
    ),
    FaqItem(
      id: 'share',
      question: "L'altra persona può vedere il prestito?",
      answer: [
        'Sì: nella lista dei prestiti tocca "Condividi" e manda il link. Chi lo apre '
            'vede la tua foto del prestito con nome, importo e data.',
        'Il link è solo una lettura: non serve che quella persona abbia un account e '
            'non può modificare nulla del tuo risparmio.',
      ],
    ),
    FaqItem(
      id: 'family-video',
      question: 'Video del conto di risparmio per famiglie',
      kind: FaqKind.video,
    ),
  ];
}
