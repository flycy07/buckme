/// Plain immutable data models. Amounts are integer dollars, as shown in the
/// UI (no decimals anywhere in the reference screens).
library;

import 'dart:typed_data';

/// Who is using the app: name and optional photo from the onboarding.
class Profile {
  const Profile({required this.id, required this.name, this.photoBytes});

  /// Stable id: the savings are stored under it, so changing the name keeps
  /// the money and a new profile starts from zero.
  final String id;

  final String name;
  final Uint8List? photoBytes;

  bool get hasPhoto => photoBytes != null && photoBytes!.isNotEmpty;

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }
}

class FamilyMember {
  const FamilyMember({required this.id, required this.name, this.avatarAsset});

  final String id;
  final String name;

  /// Optional image path (e.g. `assets/images/avatars/jason.png`).
  final String? avatarAsset;
}

class CurrentAccount {
  const CurrentAccount({required this.id, required this.balance, required this.limit});

  final String id;
  final int balance;
  final int limit;

  CurrentAccount copyWith({int? balance}) =>
      CurrentAccount(id: id, balance: balance ?? this.balance, limit: limit);
}

class SavingsLevel {
  const SavingsLevel({required this.name, required this.threshold, required this.unlocked});

  final String name;
  final int threshold;
  final bool unlocked;
}

/// The user's own savings account: money put aside, spent back or lent out.
class SavingsAccount {
  const SavingsAccount({
    required this.id,
    required this.balance,
    required this.goal,
    required this.levels,
  });

  final String id;
  final int balance;
  final int goal;
  final List<SavingsLevel> levels;

  double get progress => goal == 0 ? 0 : (balance / goal).clamp(0, 1).toDouble();
  bool get goalReached => balance >= goal;

  /// The last unlocked level (shown in the pill, e.g. "Bucko di un quattrino").
  SavingsLevel get currentLevel =>
      levels.lastWhere((l) => l.unlocked, orElse: () => levels.first);

  int get missingToGoal => goalReached ? 0 : goal - balance;

  SavingsAccount copyWith({int? balance, int? goal}) => SavingsAccount(
        id: id,
        balance: balance ?? this.balance,
        goal: goal ?? this.goal,
        levels: levels,
      );
}

/// What happened to the savings balance.
enum SavingsMoveKind { deposit, withdrawal, loan }

/// One row of the savings ledger.
class SavingsMove {
  const SavingsMove({
    required this.id,
    required this.kind,
    required this.amount,
    required this.date,
    required this.label,
  });

  final String id;
  final SavingsMoveKind kind;

  /// Always positive: the sign comes from [kind].
  final int amount;
  final DateTime date;

  /// Short description, e.g. "Prestito a Marco".
  final String label;

  bool get isIncoming => kind == SavingsMoveKind.deposit;

  /// Positive when the money came back in, negative when it went out.
  int get signedAmount => isIncoming ? amount : -amount;
}

/// Money lent to someone. It leaves the savings balance until it comes back.
class Loan {
  const Loan({
    required this.id,
    required this.person,
    required this.amount,
    required this.date,
    this.note = '',
    this.returned = false,
  });

  final String id;
  final String person;
  final int amount;
  final DateTime date;
  final String note;
  final bool returned;

  Loan copyWith({bool? returned}) => Loan(
        id: id,
        person: person,
        amount: amount,
        date: date,
        note: note,
        returned: returned ?? this.returned,
      );
}

/// Someone the user has already lent money to: the "Contatti" list of the
/// Prestiti screen. Built from the loans themselves, so it needs no storage
/// of its own and it also survives reinstalling the app from the same data.
class LoanContact {
  const LoanContact({
    required this.name,
    required this.loansCount,
    required this.lentTotal,
    required this.pendingTotal,
    required this.lastDate,
  });

  /// Name as typed the last time.
  final String name;

  /// How many loans this person received in total.
  final int loansCount;

  /// Everything lent over time, returned or not.
  final int lentTotal;

  /// What is still out with this person.
  final int pendingTotal;

  final DateTime lastDate;

  bool get hasPending => pendingTotal > 0;

  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  LoanContact merge(Loan loan) {
    final newer = loan.date.isAfter(lastDate) ? loan.date : lastDate;
    final name2 = loan.date.isAfter(lastDate) || name.trim().isEmpty ? loan.person : name;
    return LoanContact(
      name: name2,
      loansCount: loansCount + 1,
      lentTotal: lentTotal + loan.amount,
      pendingTotal: pendingTotal + (loan.returned ? 0 : loan.amount),
      lastDate: newer,
    );
  }
}

/// Money the user has to give back, created when a loan link is opened on a
/// device that already has a BuckMe profile.
class Debt {
  const Debt({
    required this.id,
    required this.person,
    required this.amount,
    required this.date,
    this.note = '',
    this.settled = false,
  });

  /// Same id as the lender's loan, so opening the link twice adds it once.
  final String id;

  /// Who lent the money.
  final String person;
  final int amount;
  final DateTime date;
  final String note;
  final bool settled;

  /// Reminder after this many days the money is still to give back.
  static const int reminderDays = 15;

  /// Whole days since the money was lent (0 = today).
  int get daysOld {
    final days = DateTime.now().difference(date).inDays;
    return days < 0 ? 0 : days;
  }

  /// Still to give back and lent at least [reminderDays] days ago.
  bool get overdue => !settled && daysOld >= reminderDays;

  Debt copyWith({bool? settled}) => Debt(
        id: id,
        person: person,
        amount: amount,
        date: date,
        note: note,
        settled: settled ?? this.settled,
      );
}

/// Someone the user can pay (kept for the contact flows of the prototype).
class Contact {
  const Contact({required this.id, required this.name, required this.handle, this.member});

  final String id;
  final String name;
  final String handle;

  /// Set when the contact is a demo person (reuses the memoji avatar).
  final FamilyMember? member;

  FamilyMember get asMember => member ?? FamilyMember(id: id, name: name);
}

enum FaqKind { article, video }

class FaqItem {
  const FaqItem({
    required this.id,
    required this.question,
    this.answer = const [],
    this.kind = FaqKind.article,
  });

  final String id;
  final String question;

  /// Answer paragraphs.
  final List<String> answer;
  final FaqKind kind;
}
