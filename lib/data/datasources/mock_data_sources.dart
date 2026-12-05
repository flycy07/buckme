import '../mock/mock_data.dart';
import '../models/models.dart';
import 'banking_data_source.dart';
import 'savings_store.dart';

/// In-memory implementation with a small artificial latency so loading
/// states behave like a real network source.
class MockBankingDataSource implements BankingDataSource {
  MockBankingDataSource({
    this.latency = const Duration(milliseconds: 250),
    SavingsStore? store,
  }) : _store = store;

  final Duration latency;

  /// Device storage: the money is fake but it is remembered per profile.
  final SavingsStore? _store;

  CurrentAccount _current = MockData.currentAccount;
  SavingsAccount _savings = MockData.savingsAccount;
  final List<SavingsMove> _moves = [...MockData.savingsMoves];
  final List<Loan> _loans = [...MockData.loans];
  final List<Debt> _debts = [];
  int _nextId = 1;
  String _profileId = '';
  bool _bound = false;

  Future<T> _delay<T>(T value) => Future.delayed(latency, () => value);

  @override
  Future<void> useProfile(String profileId) async {
    if (_bound && _profileId == profileId) return;
    _profileId = profileId;
    _bound = true;
    // Fresh account, then the stored state of this profile (if any).
    _savings = MockData.savingsAccount;
    _moves
      ..clear()
      ..addAll(MockData.savingsMoves);
    _loans
      ..clear()
      ..addAll(MockData.loans);
    _debts.clear();
    if (profileId.isEmpty || _store == null) return;
    final snapshot = await _store.load(profileId);
    if (snapshot == null) return;
    _savings = snapshot.savings;
    _moves
      ..clear()
      ..addAll(snapshot.moves);
    _loans
      ..clear()
      ..addAll(snapshot.loans);
    _debts
      ..clear()
      ..addAll(snapshot.debts);
  }

  Future<void> _persist() async {
    if (_profileId.isEmpty || _store == null) return;
    await _store.save(
      _profileId,
      SavingsSnapshot(
        savings: _savings,
        moves: List.unmodifiable(_moves),
        loans: List.unmodifiable(_loans),
        debts: List.unmodifiable(_debts),
      ),
    );
  }

  String _newId() => 'op-${_nextId++}';

  void _record(SavingsMoveKind kind, int amount, String label) => _moves.insert(
        0,
        SavingsMove(
          id: _newId(),
          kind: kind,
          amount: amount,
          date: DateTime.now(),
          label: label,
        ),
      );

  void _checkWithdrawal(int amount) {
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', 'Importo non valido');
    if (amount > _savings.balance) {
      throw ArgumentError.value(amount, 'amount', 'Saldo insufficiente');
    }
  }

  @override
  Future<CurrentAccount> fetchCurrentAccount() => _delay(_current);

  @override
  Future<SavingsAccount> fetchSavingsAccount() => _delay(_savings);

  @override
  Future<List<FamilyMember>> fetchMembers() => _delay(MockData.members);

  @override
  Future<List<Contact>> fetchContacts() => _delay(MockData.contacts);

  @override
  Future<List<SavingsMove>> fetchSavingsMoves() => _delay(List.unmodifiable(_moves));

  @override
  Future<List<Loan>> fetchLoans() => _delay(List.unmodifiable(_loans));

  @override
  Future<void> payContact(String contactId, int amount) async {
    await Future.delayed(latency * 3); // feels like a real payment
    if (amount <= 0 || amount > _current.balance) {
      throw ArgumentError.value(amount, 'amount', 'Importo non valido');
    }
    _current = _current.copyWith(balance: _current.balance - amount);
  }

  @override
  Future<void> depositToSavings(int amount) async {
    await Future.delayed(latency * 2);
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', 'Importo non valido');
    _savings = _savings.copyWith(balance: _savings.balance + amount);
    _record(SavingsMoveKind.deposit, amount, 'Risparmio messo da parte');
    await _persist();
  }

  @override
  Future<void> withdrawFromSavings(int amount) async {
    await Future.delayed(latency * 2);
    _checkWithdrawal(amount);
    _savings = _savings.copyWith(balance: _savings.balance - amount);
    _record(SavingsMoveKind.withdrawal, amount, 'Spesa');
    await _persist();
  }

  @override
  Future<void> lendTo({required String person, required int amount, required String note}) async {
    await Future.delayed(latency * 2);
    final name = person.trim();
    if (name.isEmpty) throw ArgumentError.value(person, 'person', 'Nome mancante');
    _checkWithdrawal(amount);
    _savings = _savings.copyWith(balance: _savings.balance - amount);
    _loans.insert(
      0,
      Loan(
        id: _newId(),
        person: name,
        amount: amount,
        date: DateTime.now(),
        note: note.trim(),
      ),
    );
    _record(SavingsMoveKind.loan, amount, 'Prestito a $name');
    await _persist();
  }

  @override
  Future<void> returnLoan(String loanId) async {
    await Future.delayed(latency * 2);
    final index = _loans.indexWhere((l) => l.id == loanId);
    if (index == -1) {
      throw ArgumentError.value(loanId, 'loanId', 'Prestito non trovato');
    }
    final loan = _loans[index];
    if (loan.returned) return;
    _loans[index] = loan.copyWith(returned: true);
    _savings = _savings.copyWith(balance: _savings.balance + loan.amount);
    _record(SavingsMoveKind.deposit, loan.amount, 'Restituito da ${loan.person}');
    await _persist();
  }

  @override
  Future<List<Debt>> fetchDebts() => _delay(List.unmodifiable(_debts));

  @override
  Future<void> receiveDebt({
    required String id,
    required String person,
    required int amount,
    required DateTime date,
    required String note,
  }) async {
    await Future.delayed(latency);
    if (id.isEmpty || person.trim().isEmpty || amount <= 0) return;
    final exists = _debts.any((d) => d.id == id);
    if (!exists) {
      _debts.insert(
        0,
        Debt(id: id, person: person.trim(), amount: amount, date: date, note: note.trim()),
      );
    }
    await _persist();
  }

  @override
  Future<void> settleDebt(String debtId) async {
    await Future.delayed(latency * 2);
    final index = _debts.indexWhere((d) => d.id == debtId);
    if (index == -1) {
      throw ArgumentError.value(debtId, 'debtId', 'Debito non trovato');
    }
    final debt = _debts[index];
    if (debt.settled) return;
    _checkWithdrawal(debt.amount);
    _debts[index] = debt.copyWith(settled: true);
    _savings = _savings.copyWith(balance: _savings.balance - debt.amount);
    _record(SavingsMoveKind.withdrawal, debt.amount, 'Restituito a ${debt.person}');
    await _persist();
  }

  @override
  Future<void> updateGoal(int goal) async {
    await Future.delayed(latency);
    if (goal <= 0) throw ArgumentError.value(goal, 'goal', 'Obiettivo non valido');
    _savings = _savings.copyWith(goal: goal);
    await _persist();
  }

  @override
  Future<void> transferToFamily(int amount) async {
    await Future.delayed(latency * 3);
    if (amount <= 0 || amount > _current.balance) {
      throw ArgumentError.value(amount, 'amount', 'Importo non valido');
    }
    _current = _current.copyWith(balance: _current.balance - amount);
    _savings = _savings.copyWith(balance: _savings.balance + amount);
    await _persist();
  }
}

class MockContentDataSource implements ContentDataSource {
  @override
  Future<List<FaqItem>> fetchFaqs() async => MockData.faqs;
}
