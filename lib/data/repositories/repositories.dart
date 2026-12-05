import '../datasources/banking_data_source.dart';
import '../models/models.dart';

/// Repository contracts used by the state layer. The presentation layer never
/// touches data sources directly, so swapping mock → real backend only means
/// passing a different [BankingDataSource] in `AppDependencies`.
abstract interface class AccountRepository {
  /// Binds the repository to one profile's savings.
  Future<void> bindProfile(String profileId);

  Future<CurrentAccount> getCurrentAccount();
  Future<SavingsAccount> getSavingsAccount();
  Future<List<FamilyMember>> getMembers();
  Future<List<Contact>> getContacts();
  Future<List<SavingsMove>> getSavingsMoves();
  Future<List<Loan>> getLoans();
  Future<List<Debt>> getDebts();
  Future<void> receiveDebt({
    required String id,
    required String person,
    required int amount,
    required DateTime date,
    required String note,
  });
  Future<void> settleDebt(String debtId);
  Future<void> payContact(String contactId, int amount);
  Future<void> transferToFamily(int amount);

  Future<void> depositToSavings(int amount);
  Future<void> withdrawFromSavings(int amount);
  Future<void> lendTo({required String person, required int amount, required String note});
  Future<void> returnLoan(String loanId);

  Future<void> updateGoal(int goal);
}

abstract interface class ContentRepository {
  Future<List<FaqItem>> getFaqs();
}

class DefaultAccountRepository implements AccountRepository {
  DefaultAccountRepository(this._source);

  final BankingDataSource _source;

  @override
  Future<void> bindProfile(String profileId) => _source.useProfile(profileId);

  @override
  Future<CurrentAccount> getCurrentAccount() => _source.fetchCurrentAccount();

  @override
  Future<SavingsAccount> getSavingsAccount() => _source.fetchSavingsAccount();

  @override
  Future<List<FamilyMember>> getMembers() => _source.fetchMembers();

  @override
  Future<List<Contact>> getContacts() => _source.fetchContacts();

  @override
  Future<List<SavingsMove>> getSavingsMoves() => _source.fetchSavingsMoves();

  @override
  Future<List<Loan>> getLoans() => _source.fetchLoans();

  @override
  Future<List<Debt>> getDebts() => _source.fetchDebts();

  @override
  Future<void> receiveDebt({
    required String id,
    required String person,
    required int amount,
    required DateTime date,
    required String note,
  }) =>
      _source.receiveDebt(id: id, person: person, amount: amount, date: date, note: note);

  @override
  Future<void> settleDebt(String debtId) => _source.settleDebt(debtId);

  @override
  Future<void> payContact(String contactId, int amount) => _source.payContact(contactId, amount);

  @override
  Future<void> transferToFamily(int amount) => _source.transferToFamily(amount);

  @override
  Future<void> depositToSavings(int amount) => _source.depositToSavings(amount);

  @override
  Future<void> withdrawFromSavings(int amount) => _source.withdrawFromSavings(amount);

  @override
  Future<void> lendTo({required String person, required int amount, required String note}) =>
      _source.lendTo(person: person, amount: amount, note: note);

  @override
  Future<void> returnLoan(String loanId) => _source.returnLoan(loanId);

  @override
  Future<void> updateGoal(int goal) => _source.updateGoal(goal);
}

class DefaultContentRepository implements ContentRepository {
  DefaultContentRepository(this._source);

  final ContentDataSource _source;

  @override
  Future<List<FaqItem>> getFaqs() => _source.fetchFaqs();
}
