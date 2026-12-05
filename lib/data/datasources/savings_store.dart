import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Everything that belongs to one savings account, ready to be stored.
class SavingsSnapshot {
  const SavingsSnapshot({
    required this.savings,
    required this.moves,
    required this.loans,
    this.debts = const [],
  });

  final SavingsAccount savings;
  final List<SavingsMove> moves;
  final List<Loan> loans;

  /// Money this person has to give back (arrived through a shared link).
  final List<Debt> debts;
}

/// Saves the (fake) money on the device, one key per profile: reopening the
/// app with the same profile shows the same balance, loans and moves.
class SavingsStore {
  static String _key(String profileId) => 'buckme.savings.$profileId';

  Future<SavingsSnapshot?> load(String profileId) async {
    if (profileId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(profileId));
      if (raw == null || raw.isEmpty) return null;
      final data = jsonDecode(raw);
      if (data is! Map) return null;

      final levels = <SavingsLevel>[];
      for (final raw in (data['levels'] as List? ?? const [])) {
        if (raw is! Map) continue;
        levels.add(SavingsLevel(
          name: raw['name'] as String? ?? '',
          threshold: (raw['threshold'] as num?)?.toInt() ?? 0,
          unlocked: raw['unlocked'] as bool? ?? false,
        ));
      }

      final moves = <SavingsMove>[];
      for (final raw in (data['moves'] as List? ?? const [])) {
        if (raw is! Map) continue;
        final kind = SavingsMoveKind.values.firstWhere(
          (k) => k.name == raw['kind'],
          orElse: () => SavingsMoveKind.deposit,
        );
        moves.add(SavingsMove(
          id: raw['id'] as String? ?? '',
          kind: kind,
          amount: (raw['amount'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse(raw['date'] as String? ?? '') ?? DateTime.now(),
          label: raw['label'] as String? ?? '',
        ));
      }

      final loans = <Loan>[];
      for (final raw in (data['loans'] as List? ?? const [])) {
        if (raw is! Map) continue;
        loans.add(Loan(
          id: raw['id'] as String? ?? '',
          person: raw['person'] as String? ?? '',
          amount: (raw['amount'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse(raw['date'] as String? ?? '') ?? DateTime.now(),
          note: raw['note'] as String? ?? '',
          returned: raw['returned'] as bool? ?? false,
        ));
      }

      final debts = <Debt>[];
      for (final raw in (data['debts'] as List? ?? const [])) {
        if (raw is! Map) continue;
        debts.add(Debt(
          id: raw['id'] as String? ?? '',
          person: raw['person'] as String? ?? '',
          amount: (raw['amount'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse(raw['date'] as String? ?? '') ?? DateTime.now(),
          note: raw['note'] as String? ?? '',
          settled: raw['settled'] as bool? ?? false,
        ));
      }

      return SavingsSnapshot(
        savings: SavingsAccount(
          id: data['id'] as String? ?? 'sav-001',
          balance: (data['balance'] as num?)?.toInt() ?? 0,
          goal: (data['goal'] as num?)?.toInt() ?? 1000,
          levels: levels.isEmpty
              ? const [SavingsLevel(name: 'Bucko di un quattrino', threshold: 2000, unlocked: false)]
              : levels,
        ),
        moves: moves,
        loans: loans,
        debts: debts,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String profileId, SavingsSnapshot snapshot) async {
    if (profileId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(profileId),
      jsonEncode({
        'id': snapshot.savings.id,
        'balance': snapshot.savings.balance,
        'goal': snapshot.savings.goal,
        'levels': [
          for (final level in snapshot.savings.levels)
            {'name': level.name, 'threshold': level.threshold, 'unlocked': level.unlocked},
        ],
        'moves': [
          for (final move in snapshot.moves)
            {
              'id': move.id,
              'kind': move.kind.name,
              'amount': move.amount,
              'date': move.date.toIso8601String(),
              'label': move.label,
            },
        ],
        'loans': [
          for (final loan in snapshot.loans)
            {
              'id': loan.id,
              'person': loan.person,
              'amount': loan.amount,
              'date': loan.date.toIso8601String(),
              'note': loan.note,
              'returned': loan.returned,
            },
        ],
        'debts': [
          for (final debt in snapshot.debts)
            {
              'id': debt.id,
              'person': debt.person,
              'amount': debt.amount,
              'date': debt.date.toIso8601String(),
              'note': debt.note,
              'settled': debt.settled,
            },
        ],
      }),
    );
  }
}
