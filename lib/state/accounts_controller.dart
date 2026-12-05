import 'package:flutter/foundation.dart';

import '../data/models/models.dart';
import '../data/repositories/repositories.dart';

enum LoadStatus { idle, loading, ready, error }

/// Holds the state shared by Home, Il mio risparmio, Prestiti and Movimenti.
class AccountsController extends ChangeNotifier {
  AccountsController(this._repository);

  final AccountRepository _repository;

  LoadStatus status = LoadStatus.idle;
  CurrentAccount? current;
  SavingsAccount? savings;
  List<FamilyMember> members = const [];
  List<Contact> contacts = const [];
  List<SavingsMove> moves = const [];
  List<Loan> loans = const [];

  /// Money this profile has to give back (received through shared links).
  List<Debt> debts = const [];
  Object? error;

  bool get isReady => status == LoadStatus.ready;

  int get balance => savings?.balance ?? 0;

  List<Loan> get activeLoans => loans.where((l) => !l.returned).toList();

  List<Loan> get returnedLoans => loans.where((l) => l.returned).toList();

  int get lentTotal => activeLoans.fold(0, (sum, loan) => sum + loan.amount);

  List<Debt> get pendingDebts => debts.where((d) => !d.settled).toList();

  List<Debt> get settledDebts => debts.where((d) => d.settled).toList();

  int get oweTotal => pendingDebts.fold(0, (sum, debt) => sum + debt.amount);

  /// Everyone already lent to, one entry per person, most recent first:
  /// tapping a name lends to that person again without typing it.
  List<LoanContact> get loanContacts {
    final byName = <String, LoanContact>{};
    for (final loan in loans) {
      final name = loan.person.trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      final seen = byName[key];
      byName[key] = seen == null
          ? LoanContact(
              name: name,
              loansCount: 1,
              lentTotal: loan.amount,
              pendingTotal: loan.returned ? 0 : loan.amount,
              lastDate: loan.date,
            )
          : seen.merge(loan);
    }
    return byName.values.toList()..sort((a, b) => b.lastDate.compareTo(a.lastDate));
  }

  /// Loads the savings of [profileId]: every profile has its own money.
  Future<void> load({String profileId = ''}) async {
    if (status == LoadStatus.loading) return;
    status = LoadStatus.loading;
    notifyListeners();
    try {
      await _repository.bindProfile(profileId);
      current = await _repository.getCurrentAccount();
      savings = await _repository.getSavingsAccount();
      members = await _repository.getMembers();
      contacts = await _repository.getContacts();
      moves = await _repository.getSavingsMoves();
      loans = await _repository.getLoans();
      debts = await _repository.getDebts();
      status = LoadStatus.ready;
    } catch (e) {
      error = e;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> addSavings(int amount) async {
    await _repository.depositToSavings(amount);
    await _refresh();
  }

  Future<void> withdrawSavings(int amount) async {
    await _repository.withdrawFromSavings(amount);
    await _refresh();
  }

  Future<void> lend(String person, int amount, {String note = ''}) async {
    await _repository.lendTo(person: person, amount: amount, note: note);
    await _refresh();
  }

  Future<void> markLoanReturned(Loan loan) async {
    await _repository.returnLoan(loan.id);
    await _refresh();
  }

  /// Adds a debt that arrived through a shared loan link.
  Future<void> receiveSharedDebt({
    required String id,
    required String person,
    required int amount,
    required DateTime date,
    required String note,
  }) async {
    await _repository.receiveDebt(
      id: id,
      person: person,
      amount: amount,
      date: date,
      note: note,
    );
    await _refresh();
  }

  /// Gives the money back: it leaves the savings and the debt closes.
  Future<void> settleDebt(Debt debt) async {
    await _repository.settleDebt(debt.id);
    await _refresh();
  }

  Future<void> updateGoal(int goal) async {
    await _repository.updateGoal(goal);
    await _refresh();
  }

  Future<void> transferToFamily(int amount) async {
    await _repository.transferToFamily(amount);
    await _refresh();
  }

  Future<void> payContact(Contact contact, int amount) async {
    await _repository.payContact(contact.id, amount);
    current = await _repository.getCurrentAccount();
    notifyListeners();
  }

  Future<void> _refresh() async {
    savings = await _repository.getSavingsAccount();
    moves = await _repository.getSavingsMoves();
    loans = await _repository.getLoans();
    debts = await _repository.getDebts();
    notifyListeners();
  }
}

class ContentController extends ChangeNotifier {
  ContentController(this._repository);

  final ContentRepository _repository;

  List<FaqItem> faqs = const [];

  Future<void> load() async {
    faqs = await _repository.getFaqs();
    notifyListeners();
  }
}
